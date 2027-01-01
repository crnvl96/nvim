local M = {}

local function has(executable) return vim.fn.executable(executable) ~= 0 end

local function notify(subject, hint)
  -- Scheduled so it is safe to call from startup and autocmds.
  vim.schedule(
    function()
      vim.notify('[healthcheck] ' .. subject .. '\n  ' .. hint, vim.log.levels.ERROR, { title = 'Health check failed' })
    end
  )
end

---@param executables string[]
---@return boolean
function M.any(executables)
  for _, executable in ipairs(executables) do
    if has(executable) then return true end
  end
  return false
end

---@param executable string
---@param requirement string
---@return string
function M.install_hint(executable, requirement)
  return ('Install %s and restart Neovim. Required for %s.'):format(executable, requirement)
end

---@param executable string
---@param hint string
---@return boolean
function M.check(executable, hint)
  if has(executable) then return true end
  notify(executable .. ' is not installed.', hint)
  return false
end

---@param executables string[]
---@param subject string
---@param hint string
---@return boolean
function M.check_any(executables, subject, hint)
  if M.any(executables) then return true end
  notify(subject, hint)
  return false
end

---@generic K, V
---@param checked table<K, boolean>
---@param specs table<K, V>
---@param applies fun(name: K, spec: V): boolean
---@return boolean
function M.check_specs(checked, specs, applies)
  local ok = true
  for name, spec in pairs(specs) do
    if applies(name, spec) then
      if checked[name] == nil then checked[name] = M.check(spec.executable, spec.hint) end
      if not checked[name] then ok = false end
    end
  end
  return ok
end

return M
