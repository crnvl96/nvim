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

-- Run `check(name, spec)` for each entry in `specs` matching `predicate(name, spec)`,
-- at most once per session per entry (tracked in `checked`). Returns false if any
-- check that ran returned false, true otherwise.
function M.check_once(checked, specs, predicate, check)
  local ok = true
  for name, spec in pairs(specs) do
    if not checked[name] and predicate(name, spec) then
      checked[name] = true
      if check(name, spec) == false then ok = false end
    end
  end
  return ok
end

return M
