-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- Toggle autosave (see config/autocmds.lua). <leader>uS is LazyVim's scroll
-- toggle, so this uses <leader>uW ("write").
Snacks.toggle({
  name = "Autosave",
  get = function()
    return vim.g.autosave ~= false
  end,
  set = function(state)
    vim.g.autosave = state
  end,
}):map("<leader>uW")
