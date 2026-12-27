local M = {}

-- Flip a boolean global and notify whether it is now enabled or disabled.
---@param name string Name of the global variable to toggle.
---@param label string Human-readable label shown in the notification.
---@return boolean enabled New state of the global.
function M.toggle_global(name, label)
  local enabled = not vim.g[name]
  vim.g[name] = enabled
  vim.notify(label .. ' ' .. (enabled and 'enabled' or 'disabled'))
  return enabled
end

-- Schedule a statusline redraw, ignoring errors if Neovim is shutting down.
---@return nil
function M.redraw_statusline()
  ---@diagnostic disable-next-line: param-type-mismatch
  vim.schedule(function() pcall(vim.cmd, 'redrawstatus') end)
end

return M
