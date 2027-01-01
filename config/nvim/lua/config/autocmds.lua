-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- Autosave: write modified file buffers when you leave insert mode, pause after
-- a normal-mode change (debounced), switch buffers or lose focus. Uses plain
-- `:update` (no `noautocmd`) so BufWritePre runs and conform formats on save.
-- Never writes while in insert/replace mode. Turn off with
-- `vim.g.autosave = false` (global) or `vim.b.autosave = false` (one buffer),
-- or toggle with <leader>uW.
local autosave_delay = 1000 -- ms
local autosave_timers = {}

local function autosave_allowed(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    return false
  end
  local bo = vim.bo[buf]
  return vim.g.autosave ~= false
    and vim.b[buf].autosave ~= false
    and bo.modified
    and bo.buftype == ""
    and bo.modifiable
    and not bo.readonly
    and vim.api.nvim_buf_get_name(buf) ~= ""
end

local function autosave(buf)
  if vim.api.nvim_get_mode().mode:match("^[iR]") then
    return -- mid-typing; InsertLeave will schedule another attempt
  end
  if autosave_allowed(buf) then
    vim.api.nvim_buf_call(buf, function()
      vim.cmd("silent! update")
    end)
  end
end

local function autosave_cancel(buf)
  local timer = autosave_timers[buf]
  if timer then
    autosave_timers[buf] = nil
    timer:stop()
    timer:close()
  end
end

local function autosave_debounced(buf)
  autosave_cancel(buf)
  local timer = (vim.uv or vim.loop).new_timer()
  autosave_timers[buf] = timer
  timer:start(
    autosave_delay,
    0,
    vim.schedule_wrap(function()
      autosave_cancel(buf)
      autosave(buf)
    end)
  )
end

local autosave_group = vim.api.nvim_create_augroup("gdaas_autosave", { clear = true })

-- InsertLeave fires while still in insert mode, so it is debounced too.
vim.api.nvim_create_autocmd({ "InsertLeave", "TextChanged" }, {
  group = autosave_group,
  callback = function(ev)
    autosave_debounced(ev.buf)
  end,
})

vim.api.nvim_create_autocmd({ "BufLeave", "FocusLost" }, {
  group = autosave_group,
  callback = function(ev)
    autosave_cancel(ev.buf)
    autosave(ev.buf)
  end,
})

vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
  group = autosave_group,
  callback = function(ev)
    autosave_cancel(ev.buf)
  end,
})
