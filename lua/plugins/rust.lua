return {
  {
    "mrcjkb/rustaceanvim",
    init = function()
      -- Lesbare Rust-Typen im Debugger (codelldb): Vec, String, Option, HashMap … werden mit
      -- ihren Werten angezeigt statt als Rohstruktur (buf, ptr, alloc, cap …).
      -- rustaceanvim lädt dafür beim Debug-Start die Formatter, die mit rustc ausgeliefert
      -- werden (`$(rustc --print sysroot)/lib/rustlib/etc/lldb_lookup.py` + `lldb_commands`),
      -- und übergibt sie als `initCommands` an codelldb.
      -- Standardmäßig macht rustaceanvim das nur für den Adapter `lldb-dap`, nicht für den
      -- codelldb-Server, den LazyVim einrichtet. Deshalb hier explizit einschalten.
      --
      -- Gesetzt über vim.g statt über `opts`, weil LazyVims rust-Extra `opts.dap` in seiner
      -- config-Funktion komplett ersetzt. vim.g.rustaceanvim wird dort per "keep" gemerged,
      -- dieser Wert bleibt also erhalten.
      vim.g.rustaceanvim = vim.tbl_deep_extend("force", vim.g.rustaceanvim or {}, {
        dap = { load_rust_types = true },
      })
    end,
  },
}
