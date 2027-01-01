local keygroups = require('keygroups')

vim.o.splitbelow = true
vim.o.splitright = true
vim.o.splitkeep = 'screen'

local operations = {
  { key = 'c', desc = 'Close current window' },
  { key = 'L', desc = 'Move window to the far right' },
  { key = 'K', desc = 'Move window to the top' },
  { key = 'H', desc = 'Move window to the far left' },
  { key = 'J', desc = 'Move window to the bottom' },
  { key = 'o', desc = 'Close other windows' },
  { key = 's', desc = 'Split window horizontally' },
  { key = 'v', desc = 'Split window vertically' },
  { key = 'x', desc = 'Exchange current window' },
}

for _, operation in ipairs(operations) do
  local rhs = '<C-w>' .. operation.key
  vim.keymap.set('n', keygroups.key('window', operation.key), rhs, { desc = operation.desc })
end

local moves = {
  { key = 'h', desc = 'left' },
  { key = 'j', desc = 'bottom' },
  { key = 'k', desc = 'up' },
  { key = 'l', desc = 'right' },
}

for _, move in ipairs(moves) do
  local rhs = '<C-w>' .. move.key
  local desc = 'Window: ' .. move.desc
  vim.keymap.set('n', keygroups.key('window', move.key), rhs, { desc = desc })
  vim.keymap.set('n', '<C-' .. move.key .. '>', rhs, { desc = desc })
end
