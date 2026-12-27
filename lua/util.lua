local M = {}

-- Flip a boolean global and notify whether it is now enabled or disabled.
function M.toggle_global(name, label)
  vim.g[name] = not vim.g[name]
  vim.notify(label .. ' ' .. (vim.g[name] and 'enabled' or 'disabled'))
  return vim.g[name]
end

-- Schedule a statusline redraw, ignoring errors if Neovim is shutting down.
function M.redraw_statusline()
  vim.schedule(function() pcall(vim.cmd, 'redrawstatus') end)
end

return M
