local M = {}

local groups = {
  { name = 'explorer', key = 'e', desc = '+Explorer' },
  { name = 'find', key = 'f', desc = '+Find' },
  { name = 'lsp', key = 'l', desc = '+Lsp' },
  { name = 'ui', key = 'u', desc = '+Ui' },
  { name = 'window', key = 'w', desc = '+Window' },
}

local prefix = {}
for _, group in ipairs(groups) do
  prefix[group.name] = '<Leader>' .. group.key
end

function M.key(group, suffix) return assert(prefix[group], 'unknown key group: ' .. group) .. suffix end

function M.clues(include)
  local clues = {}
  for _, group in ipairs(groups) do
    if not include or include(group.name) then
      clues[#clues + 1] = { mode = 'n', keys = prefix[group.name], desc = group.desc }
    end
  end
  return clues
end

return M
