local M = {}

-- Flip a boolean global and notify whether it is now enabled or disabled.
function M.toggle_global(name, label)
  vim.g[name] = not vim.g[name]
  vim.notify(label .. ' ' .. (vim.g[name] and 'enabled' or 'disabled'))
  return vim.g[name]
end

return M
