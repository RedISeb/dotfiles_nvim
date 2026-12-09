-- Test-Runner im Stil von JetBrains: ▶-Buttons im Gutter neben jeder Testfunktion/-klasse,
-- per Klick oder Taste ein Menü mit Run / Debug.
--
-- Basis ist LazyVims Extra `test.core` (siehe lua/config/lazy.lua). Die Adapter kommen aus
-- den Extras `lang.python` (neotest-python) und `lang.rust` (rustaceanvim.neotest).
-- Hier werden nur Darstellung, das Laden beim Öffnen von Testdateien und das Menü ergänzt.

local SIGN_GROUP = "neotest-status" -- Sign-Gruppe des Status-Consumers von neotest

-- Hat Zeile `lnum` in `buf` ein neotest-Sign (▶, ✓, ✗ …)?
local function has_test_sign(buf, lnum)
  local placed = vim.fn.sign_getplaced(buf, { group = SIGN_GROUP, lnum = lnum })
  return placed[1] ~= nil and #placed[1].signs > 0
end

-- Name der Funktion/Klasse in der aktuellen Zeile, nur für die Menü-Überschrift
local function name_on_line()
  local line = vim.api.nvim_get_current_line()
  return line:match("def%s+([%w_]+)") -- Python: def / async def
    or line:match("class%s+([%w_]+)") -- Python: Testklasse
    or line:match("fn%s+([%w_]+)") -- Rust: fn
    or line:match("mod%s+([%w_]+)") -- Rust: mod tests
    or "Test"
end

-- Das "Play-Menü": wirkt auf den Test bzw. die Klasse/das Modul unter dem Cursor
local function test_menu()
  local neotest = require("neotest")
  local file = vim.fn.expand("%:p")
  local items = {
    { label = "  Run", action = function() neotest.run.run() end },
    { label = "  Debug", action = function() neotest.run.run({ strategy = "dap" }) end },
    { label = "  Run file", action = function() neotest.run.run(file) end },
    { label = "  Debug file", action = function() neotest.run.run({ file, strategy = "dap" }) end },
    { label = "  Run last", action = function() neotest.run.run_last() end },
    { label = "  Debug last", action = function() neotest.run.run_last({ strategy = "dap" }) end },
    { label = "  Show output", action = function() neotest.output.open({ enter = true, auto_close = true }) end },
    { label = "  Toggle watch (file)", action = function() neotest.watch.toggle(file) end },
  }
  vim.ui.select(items, {
    prompt = name_on_line(),
    format_item = function(item)
      return item.label
    end,
  }, function(item)
    if item then
      item.action()
    end
  end)
end

-- Klick mit der linken Maustaste auf ein ▶ im Gutter öffnet das Menü.
-- Der Klick selbst wird normal ausgeführt (setzt den Cursor auf die Zeile), danach
-- erscheint das Menü. Klicks auf Text oder Gutter-Zeilen ohne Test bleiben unverändert.
local function setup_mouse()
  vim.keymap.set({ "n", "i" }, "<LeftMouse>", function()
    local pos = vim.fn.getmousepos()
    local wininfo = pos.winid ~= 0 and vim.fn.getwininfo(pos.winid)[1]
    if wininfo and pos.line > 0 and pos.wincol <= wininfo.textoff then
      local buf = vim.api.nvim_win_get_buf(pos.winid)
      if has_test_sign(buf, pos.line) then
        vim.schedule(function()
          if vim.api.nvim_get_current_win() == pos.winid then
            vim.cmd("stopinsert")
            test_menu()
          end
        end)
      end
    end
    return "<LeftMouse>"
  end, { expr = true, desc = "Klick (▶ im Gutter: Test-Menü)" })
end

-- ▶ grün einfärben wie bei JetBrains. Läuft auch nach jedem Wechsel des Farbschemas,
-- weil das Farbschema die Highlights sonst zurücksetzt.
local function set_highlights()
  local ok_hl = vim.api.nvim_get_hl(0, { name = "DiagnosticOk", link = false })
  local green = ok_hl.fg or 0x98bb6c
  vim.api.nvim_set_hl(0, "NeotestTest", { fg = green })
  vim.api.nvim_set_hl(0, "NeotestNamespace", { fg = green })
end

-- Python-Interpreter für neotest-python bestimmen.
-- Ersetzt die eingebaute Suche des Adapters. Die liefert in manchen Fällen einen Pfad, den es
-- nicht gibt (veraltetes $VIRTUAL_ENV, venv ohne bin/python, `exepath()` == "" und einen Bug
-- im uv-Zweig). Das endet in "ENOENT" und verhindert auch das Erkennen der Tests.
-- Läuft in einem nio-Task, deshalb nur vim.uv bzw. nio.fn statt vim.fn.
local python_cache = {}
local function python_command(root)
  root = root or vim.uv.cwd()
  if python_cache[root] then
    return python_cache[root]
  end
  local function exe(path)
    local stat = path and vim.uv.fs_stat(path)
    return stat and stat.type == "file" and path or nil
  end
  local function venv_python(dir)
    return exe(vim.fs.joinpath(dir, "bin", "python")) or exe(vim.fs.joinpath(dir, "bin", "python3"))
  end

  local python
  -- 1. aktiviertes venv (nur wenn es auch wirklich existiert)
  if vim.env.VIRTUAL_ENV then
    python = venv_python(vim.env.VIRTUAL_ENV)
  end
  -- 2. venv im Projekt-Root oder im Arbeitsverzeichnis
  if not python then
    for _, base in ipairs({ root, vim.uv.cwd() }) do
      for _, name in ipairs({ ".venv", "venv", "env", ".env" }) do
        python = python or venv_python(vim.fs.joinpath(base, name))
      end
    end
  end
  -- 3. uv-Projekt ohne .venv: `uv run` legt das venv an und liefert den Interpreter
  if not python and vim.uv.fs_stat(vim.fs.joinpath(root, "uv.lock")) then
    local ok, code, out = pcall(require("neotest.lib").process.run, {
      "uv", "run", "--directory", root, "python", "-c", "import sys; print(sys.executable)",
    }, { stdout = true })
    if ok and code == 0 and out and out.stdout then
      python = exe(vim.trim(out.stdout))
    end
  end
  -- 4. System-Python
  if not python then
    local nio = require("nio")
    local p3, p = nio.fn.exepath("python3"), nio.fn.exepath("python")
    python = (p3 ~= "" and p3) or (p ~= "" and p) or "python3"
  end

  python_cache[root] = { python }
  return python_cache[root]
end

-- rustaceanvim.neotest fragt rust-analyzer nach den Tests einer Datei. Lädt neotest, bevor
-- rust-analyzer bereit ist (der Normalfall beim Öffnen einer .rs-Datei), bekommt neotest eine
-- leere Liste und fragt erst nach dem nächsten Speichern wieder nach: keine ▶-Buttons und
-- "Run" macht nichts. Daher die offenen Rust-Buffer neu einlesen, sobald rust-analyzer sich
-- verbindet und sobald es mit Laden/Indizieren fertig ist.
local function setup_rust_rediscovery(client)
  local timer = assert(vim.uv.new_timer())
  local function rediscover()
    -- entprellt: rust-analyzer meldet beim Start viele Fortschritts-Events kurz hintereinander
    timer:stop()
    timer:start(500, 0, vim.schedule_wrap(function()
      local paths = {}
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "rust" then
          local name = vim.api.nvim_buf_get_name(buf)
          if name ~= "" then
            paths[#paths + 1] = name
          end
        end
      end
      if #paths == 0 then
        return
      end
      require("nio").run(function()
        for _, path in ipairs(paths) do
          -- interne neotest-API, die auch der BufWritePost-Handler von neotest nutzt
          client:_update_positions(path)
        end
      end)
    end))
  end

  local group = vim.api.nvim_create_augroup("neotest_rust_rediscover", { clear = true })
  local function is_ra(id)
    local c = id and vim.lsp.get_client_by_id(id)
    return c and c.name == "rust-analyzer"
  end
  vim.api.nvim_create_autocmd("LspAttach", {
    group = group,
    callback = function(ev)
      if is_ra(ev.data and ev.data.client_id) then
        rediscover()
      end
    end,
  })
  vim.api.nvim_create_autocmd("LspProgress", {
    group = group,
    callback = function(ev)
      local value = ev.data and ev.data.params and ev.data.params.value
      if type(value) == "table" and value.kind == "end" and is_ra(ev.data.client_id) then
        rediscover()
      end
    end,
  })
  -- rust-analyzer lief evtl. schon, bevor neotest geladen wurde
  for _, c in ipairs(vim.lsp.get_clients({ name = "rust-analyzer" })) do
    if c.initialized then
      rediscover()
      break
    end
  end
end

return {
  {
    "nvim-neotest/neotest",
    -- Beim Öffnen einer Python- oder Rust-Datei laden, damit die ▶-Buttons sofort da sind
    -- (LazyVim lädt neotest sonst erst beim ersten <leader>t…).
    ft = { "python", "rust" },
    opts = function(_, opts)
      opts.icons = vim.tbl_extend("force", opts.icons or {}, {
        test = "", -- ▶ neben einzelnen Tests (Nerd Font: nf-fa-play)
        namespace = "", -- ⏩ neben Testklassen / `mod tests` (nf-fa-forward)
      })
      -- Nur Gutter-Signs wie bei JetBrains, keine zusätzlichen Icons am Zeilenende
      opts.status = vim.tbl_extend("force", opts.status or {}, { signs = true, virtual_text = false })

      -- Eigene, robuste Interpreter-Suche für Python (siehe python_command oben)
      opts.adapters = opts.adapters or {}
      if opts.adapters["neotest-python"] ~= false then
        opts.adapters["neotest-python"] = vim.tbl_extend("force", opts.adapters["neotest-python"] or {}, {
          python = python_command,
        })
      end

      -- Als eigener neotest-Consumer einhängen statt `config` zu überschreiben, damit die
      -- config-Funktion von LazyVims test.core (Adapter, Trouble, Diagnostics) unverändert bleibt.
      opts.consumers = opts.consumers or {}
      opts.consumers.play_button = function(client)
        set_highlights()
        vim.api.nvim_create_autocmd("ColorScheme", {
          group = vim.api.nvim_create_augroup("neotest_play_hl", { clear = true }),
          callback = set_highlights,
        })
        setup_mouse()
        setup_rust_rediscovery(client)

        -- Der neotest-Client startet erst beim ersten Zugriff. Nach dem Setup sofort starten,
        -- damit die Testdatei, die das Laden ausgelöst hat, direkt ihre ▶-Buttons bekommt.
        vim.schedule(function()
          require("nio").run(function()
            client:get_adapters()
          end)
        end)
        return {}
      end
    end,
    -- stylua: ignore
    keys = {
      { "<leader>tm", test_menu, desc = "Test-Menü (Run/Debug) unter Cursor" },
      { "<leader>tD", function() require("neotest").run.run({ vim.fn.expand("%:p"), strategy = "dap" }) end, desc = "Debug File (Neotest)" },
      { "<leader>tL", function() require("neotest").run.run_last({ strategy = "dap" }) end, desc = "Debug Last (Neotest)" },
      { "]T", function() require("neotest").jump.next({ status = "failed" }) end, desc = "Next Failed Test" },
      { "[T", function() require("neotest").jump.prev({ status = "failed" }) end, desc = "Prev Failed Test" },
    },
  },
}
