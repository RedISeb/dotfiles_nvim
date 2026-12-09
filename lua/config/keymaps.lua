-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
vim.keymap.set("i", "jj", "<Esc>", { desc = "Exit insert mode" })
vim.keymap.set("n", "<leader>nf", function()
  local filename = vim.fn.input("New file: ")
  if filename ~= "" then
    vim.cmd("edit " .. filename)
  end
end, { desc = "New file" })

-- Terminal im Floating Window. Die Referenz wird hier gemerkt, damit <leader>fo immer
-- dasselbe Terminal ein-/ausblendet, egal in welchem Buffer man gerade ist. (Snacks
-- erkennt Terminals sonst an cwd = LazyVim.root(), und das unterscheidet sich zwischen
-- Datei- und Terminal-Buffer.) count = 99 trennt es von den Terminals aus <leader>ft/fT.
local float_term
local function toggle_float_term()
  if float_term and float_term:buf_valid() then
    float_term:toggle()
  else
    float_term = Snacks.terminal.open(nil, {
      cwd = LazyVim.root(),
      count = 99,
      win = { position = "float", border = "rounded", title = " Terminal ", title_pos = "center" },
    })
  end
end
vim.keymap.set("n", "<leader>fo", toggle_float_term, { desc = "Terminal (Float)" })
-- <C-t> funktioniert auch direkt im Terminal-Modus, ohne vorher in den Normal Mode zu
-- wechseln. Überschreibt im Normal Mode Vims <C-t> (zurück im Tag-Stack).
vim.keymap.set({ "n", "t" }, "<C-t>", toggle_float_term, { desc = "Terminal (Float)" })
