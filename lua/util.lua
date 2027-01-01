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

-- Show a non-blocking health check error. Scheduled so it is safe to call from
-- startup and autocmds.
---@param subject string Short description of what failed.
---@param hint string Install or repair instructions shown below the subject.
---@return nil
function M.notify(subject, hint)
  vim.schedule(
    function()
      vim.notify('[healthcheck] ' .. subject .. '\n  ' .. hint, vim.log.levels.ERROR, { title = 'Health check failed' })
    end
  )
end

-- Return true when `name` is executable; otherwise notify and return false.
---@param name string Executable name to look up on `PATH`.
---@param hint string Install or repair instructions shown if it is missing.
---@return boolean ok
function M.check_executable(name, hint)
  if vim.fn.executable(name) ~= 0 then return true end
  M.notify(name .. ' is not installed.', hint)
  return false
end

-- Run `check(name, spec)` for each entry in `specs` matching `predicate(name, spec)`,
-- at most once per session per entry (tracked in `checked`). Returns false if any
-- check that ran returned false, true otherwise.
---@generic K, V
---@param checked table<K, boolean> Entries already checked this session.
---@param specs table<K, V> Named specs to consider.
---@param predicate fun(name: K, spec: V): boolean Returns true when this entry applies now.
---@param check fun(name: K, spec: V): boolean|nil Runs the check; false marks the call failed.
---@return boolean ok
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
