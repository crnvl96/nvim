-- Shared helpers for health check notifications.
local M = {}

-- Show a non-blocking health check error. Scheduled so it is safe to call from
-- startup and autocmds.
function M.notify(subject, hint)
  vim.schedule(
    function()
      vim.notify('[healthcheck] ' .. subject .. '\n  ' .. hint, vim.log.levels.ERROR, { title = 'Health check failed' })
    end
  )
end

-- Return true when `name` is executable; otherwise notify and return false.
function M.check_executable(name, hint)
  if vim.fn.executable(name) ~= 0 then return true end
  M.notify(name .. ' is not installed.', hint)
  return false
end

return M
