-- Große Ordner, in denen keine Env-Dateien liegen. Gilt für Explorer und fzf-Suche, damit
-- nicht das komplette Home-Verzeichnis (Library, node_modules, Caches …) durchsucht wird.
local ENV_EXCLUDE = {
  ".git", ".jj", "node_modules", ".venv", "venv", "__pycache__", "target", ".cache",
  "Library", ".Trash", ".npm", ".cargo", ".rustup", ".nvm", ".sdkman", ".gradle", ".m2",
  ".docker", ".vscode", ".local", ".mypy_cache", ".ruff_cache", ".pytest_cache", ".tox",
  "Pictures", "Movies", "Music",
}

-- Setzt `path` als Env-Datei für Buffer `buf` und merkt sie für andere .http-Buffer.
local function set_env_file(buf, path)
  vim.g.rest_nvim_last_env_file = path
  vim.api.nvim_buf_call(buf, function()
    vim.cmd("Rest env set " .. vim.fn.fnameescape(path))
  end)
end

-- Fuzzy-Suche mit fzf (über fzf-lua) nach Dateien unterhalb von `cwd`.
-- fd liefert die Dateien, fzf filtert. Das bleibt auch bei sehr vielen Einträgen flüssig.
local function fzf_env_file(buf, cwd)
  local fd_opts = { "--color=never", "--type f", "--type l", "--hidden", "--no-ignore" }
  for _, e in ipairs(ENV_EXCLUDE) do
    table.insert(fd_opts, "--exclude " .. vim.fn.shellescape(e))
  end
  require("fzf-lua").files({
    cwd = cwd,
    prompt = "Env-Datei> ",
    fd_opts = table.concat(fd_opts, " "),
    git_icons = false, -- git status über ~ wäre langsam
    actions = {
      ["default"] = function(selected, opts)
        if not selected or not selected[1] then
          return
        end
        local path = require("fzf-lua.path").entry_to_file(selected[1], opts).path
        set_env_file(buf, vim.fn.fnamemodify(path, ":p"))
      end,
    },
  })
end

-- Öffnet einen Snacks Explorer als schwebendes Fenster, um eine Env-Datei irgendwo im
-- Dateisystem auszuwählen. Enter auf einem Ordner klappt ihn auf/zu, Enter auf einer Datei
-- registriert sie per `:Rest env set` für den aktuellen .http-Buffer.
-- `/` öffnet statt der eingebauten (langsamen) Explorer-Suche eine fzf-Suche ab dem
-- aktuellen Explorer-Ordner.
local function pick_env_file()
  local buf = vim.api.nvim_get_current_buf()

  -- Snacks.picker.pick() schließt einen offenen Picker derselben Quelle, statt einen zweiten
  -- zu öffnen. Damit der normale Explorer (`<leader>e`) offen bleibt, nehmen wir die
  -- Explorer-Konfiguration, geben ihr aber einen eigenen Quellnamen.
  local opts = vim.tbl_deep_extend("force", vim.deepcopy(require("snacks.picker.config.sources").explorer), {
    source = "rest_env_explorer",
    title = "Env-Datei wählen",
    cwd = vim.fn.expand("~"),
    hidden = true, -- .env-Dateien sind versteckt
    ignored = true, -- und meist per .gitignore ausgeschlossen
    exclude = ENV_EXCLUDE,
    follow_file = false,
    watch = false,
    auto_close = true,
    layout = { preset = "default", preview = true },
    -- Eigener Aktionsname, weil der Explorer die Aktion "confirm" mit seiner eigenen
    -- überschreibt (die würde die Datei nur öffnen)
    actions = {
      rest_env_set = function(picker, item)
        if not item then
          return
        end
        if item.dir then
          return picker:action("confirm") -- Ordner auf-/zuklappen wie gewohnt
        end
        local path = Snacks.picker.util.path(item)
        picker:close()
        set_env_file(buf, path)
      end,
      rest_env_fzf = function(picker)
        local cwd = picker:cwd()
        picker:close()
        -- erst nach dem Schließen öffnen, sonst kollidieren die schwebenden Fenster
        vim.schedule(function()
          fzf_env_file(buf, cwd)
        end)
      end,
    },
    win = {
      list = { keys = { ["<CR>"] = "rest_env_set", ["l"] = "rest_env_set", ["/"] = "rest_env_fzf" } },
      input = { keys = { ["<CR>"] = { "rest_env_set", mode = { "n", "i" } } } },
    },
  })
  Snacks.picker.pick(opts)
end

-- Ersatz für `:Rest curl yank`. Der eingebaute Befehl parst den Request ohne Context und
-- lädt daher die Env-Datei nicht, sodass {{variablen}} daraus nicht ersetzt werden.
-- Hier wird der Context genauso aufgebaut wie bei `:Rest run`.
local function yank_curl()
  local parser = require("rest-nvim.parser")
  local req_node = parser.get_request_node()
  if not req_node then
    return
  end
  local ctx = require("rest-nvim.context").Context:new()
  if require("rest-nvim.config").env.enable and vim.b._rest_nvim_env_file then
    ctx:load_file(vim.b._rest_nvim_env_file)
  end
  local bufnr = vim.api.nvim_get_current_buf()
  require("nio").run(function()
    local req = parser.parse(req_node, bufnr, ctx)
    if not req then
      vim.notify("Request konnte nicht geparst werden, siehe `:Rest logs`", vim.log.levels.ERROR, { title = "rest.nvim" })
      return
    end
    local cmd = require("rest-nvim.client.curl.cli").builder.build_command(req)
    vim.schedule(function()
      vim.fn.setreg("+", cmd .. "\n")
      vim.notify("curl-Befehl in die Zwischenablage kopiert", vim.log.levels.INFO, { title = "rest.nvim" })
    end)
  end)
end

return {
  {
    "rest-nvim/rest.nvim",
    -- Abhängigkeiten (nvim-nio, mimetypes, xml2lua, fidget.nvim, tree-sitter-http) holt lazy.nvim über die Rockspec via luarocks/hererocks. Gesendet wird über die curl-CLI
    ft = "http",
    cmd = "Rest",
    init = function()
      -- rest.nvim v3 wird über vim.g.rest_nvim konfiguriert, nicht über setup()
      vim.g.rest_nvim = {}

      -- JSON-Antworten mit jq formatieren.
      -- rest.nvim formatiert die Antwort mit `gq` in einem unbenannten Scratch-Buffer
      -- (Dateityp json). Dort greift sonst LazyVims formatexpr, die ohne JSON-Formatter
      -- nichts tut, sodass die Antwort einzeilig bleibt. Ist jq nicht installiert oder
      -- die Antwort kein gültiges JSON, bleibt der Text unverändert.
      function _G.rest_nvim_jq_formatexpr()
        local first, last = vim.v.lnum, vim.v.lnum + vim.v.count - 1
        local lines = vim.api.nvim_buf_get_lines(0, first - 1, last, false)
        local ok, res = pcall(function()
          return vim.system({ "jq", "--indent", "2", "." }, { stdin = table.concat(lines, "\n") }):wait()
        end)
        if ok and res.code == 0 then
          vim.api.nvim_buf_set_lines(0, first - 1, last, false, vim.split(vim.trim(res.stdout), "\n"))
        end
        return 0
      end

      -- rest.nvim merkt sich die Env-Datei pro Buffer. Die zuletzt mit <leader>Rf gewählte
      -- Datei gilt auch für alle anderen .http-Buffer, die (noch) keine eigene Env-Datei haben.
      -- Eine automatisch gefundene `<name>.env` neben der .http-Datei hat Vorrang.
      vim.api.nvim_create_autocmd("BufEnter", {
        pattern = "*.http",
        group = vim.api.nvim_create_augroup("rest_nvim_env_global", { clear = true }),
        callback = function(ev)
          local env = vim.g.rest_nvim_last_env_file
          local b = vim.b[ev.buf]
          -- Nur Buffer ohne Env-Datei oder mit der Datei, die wir hier zuletzt gesetzt haben
          -- (dann auf die neueste Auswahl aktualisieren). Manuell per `:Rest env set`
          -- gesetzte Dateien bleiben unangetastet.
          local current = b._rest_nvim_env_file
          if env and (not current or current == b._rest_nvim_env_global) then
            b._rest_nvim_env_file = env
            b._rest_nvim_env_global = env
          end
        end,
      })

      vim.api.nvim_create_autocmd("FileType", {
        pattern = "json",
        group = vim.api.nvim_create_augroup("rest_nvim_jq", { clear = true }),
        callback = function(ev)
          -- nur unbenannte Scratch-Buffer, normale JSON-Dateien bleiben unberührt
          if vim.bo[ev.buf].buftype == "nofile" and vim.api.nvim_buf_get_name(ev.buf) == "" then
            vim.bo[ev.buf].formatexpr = "v:lua.rest_nvim_jq_formatexpr()"
          end
        end,
      })
    end,
    config = function()
      -- rest.nvim teilt curls stderr per vim.split(..., "\n"). Die abschließende Leerzeile
      -- passt nicht auf das Muster in parse_verbose_line und erzeugt bei jedem Request
      -- "Error while parsing verbose curl output:" im Log. Leerzeilen still überspringen
      -- (das Ergebnis ist identisch, nil wird ohnehin verworfen).
      local parser = require("rest-nvim.client.curl.cli").parser
      local parse_verbose_line = parser.parse_verbose_line
      parser.parse_verbose_line = function(line)
        if line == "" or line == "\r" then
          return nil
        end
        return parse_verbose_line(line)
      end

      -- `:Rest last` ruft run_request() außerhalb eines nio-Tasks auf. Das darin enthaltene
      -- future.wait() schlägt dann fehl, und im Log steht nur "request failed" (request.lua:66).
      -- `:Rest run` macht es richtig und startet den Request per nio.run, also hier genauso.
      local request = require("rest-nvim.request")
      local run_last = request.run_last
      request.run_last = function()
        if not request.last_request() then
          return run_last() -- zeigt "No last request found"
        end
        require("nio").run(run_last)
      end
    end,
    keys = {
      { "<leader>Rs", "<cmd>Rest run<cr>", desc = "Request senden", ft = "http" },
      { "<leader>Rl", "<cmd>Rest last<cr>", desc = "Letzten Request wiederholen", ft = "http" },
      { "<leader>Ro", "<cmd>Rest open<cr>", desc = "Ergebnisfenster öffnen", ft = "http" },
      { "<leader>Re", "<cmd>Rest env select<cr>", desc = "Env-Datei auswählen", ft = "http" },
      { "<leader>Rf", pick_env_file, desc = "Env-Datei im Dateisystem wählen", ft = "http" },
      { "<leader>RE", "<cmd>Rest env show<cr>", desc = "Aktive Env-Datei anzeigen", ft = "http" },
      { "<leader>Rc", yank_curl, desc = "Als curl kopieren", ft = "http" },
      { "<leader>RC", "<cmd>Rest cookies<cr>", desc = "Cookies anzeigen", ft = "http" },
      { "<leader>RL", "<cmd>Rest logs<cr>", desc = "Logs anzeigen", ft = "http" },
    },
  },

  -- Nur für die fzf-Suche in <leader>Rf. LazyVims globaler Picker (Snacks) bleibt unverändert.
  -- Braucht die fzf-Binary (macOS: `brew install fzf`).
  { "ibhagwan/fzf-lua", lazy = true },

  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "http" } },
  },

  {
    "folke/which-key.nvim",
    opts = {
      spec = {
        { "<leader>R", group = "rest", cond = function() return vim.bo.filetype == "http" end },
      },
    },
  },
}
