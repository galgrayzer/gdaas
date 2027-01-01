-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Python: use ty (Astral) as the type checker / language server instead of pyright
vim.g.lazyvim_python_lsp = "ty"

-- Format on save via conform.nvim (LazyVim's default, made explicit).
-- Autosave (config/autocmds.lua) writes through BufWritePre, so it formats too.
-- Toggle with <leader>uf (buffer) / <leader>uF (global).
vim.g.autoformat = true
