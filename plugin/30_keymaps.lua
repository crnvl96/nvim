-- h MiniMisc.safely()
local function later(f) require('mini.misc').safely('later', f) end

later(function()
  local miniclue = require('mini.clue')
  miniclue.setup({
    triggers = {
      { mode = { 'n', 'x' }, keys = '<Leader>' },
      { mode = 'n', keys = '[' },
      { mode = 'n', keys = ']' },
      { mode = 'i', keys = '<C-x>' },
      { mode = { 'n', 'x' }, keys = 'g' },
      { mode = { 'n', 'x' }, keys = "'" },
      { mode = { 'n', 'x' }, keys = '`' },
      { mode = { 'n', 'x' }, keys = '"' },
      { mode = { 'i', 'c' }, keys = '<C-r>' },
      { mode = 'n', keys = '<C-w>' },
      { mode = { 'n', 'x' }, keys = 'z' },
    },
    clues = {
      { mode = 'n', keys = '<Leader>d', desc = '+Diff' },
      { mode = 'n', keys = '<Leader>e', desc = '+Explorer' },
      { mode = 'n', keys = '<Leader>f', desc = '+Find' },
      { mode = 'n', keys = '<Leader>l', desc = '+LSP' },
      { mode = { 'n', 'x' }, keys = '<Leader>u', desc = '+UI' },
      { mode = { 'n', 'x' }, keys = '<Leader>h', desc = '+Hunks' },
      { mode = 'n', keys = '<Leader>w', desc = '+Window' },
      miniclue.gen_clues.square_brackets(),
      miniclue.gen_clues.builtin_completion(),
      miniclue.gen_clues.g(),
      miniclue.gen_clues.marks(),
      miniclue.gen_clues.registers(),
      miniclue.gen_clues.windows(),
      miniclue.gen_clues.z(),
    },
    window = {
      delay = 500,
      config = {
        width = 'auto',
      },
    },
  })
end)

vim.keymap.set({ 'n', 'v', 'i', 'o' }, '<Esc>', '<Esc><Cmd>noh<CR>', { desc = 'Clear highlights' })
vim.keymap.set({ 'n', 'x' }, '<C-d>', '<C-d>zz', { desc = 'Scroll down and center' })
vim.keymap.set({ 'n', 'x' }, '<C-u>', '<C-u>zz', { desc = 'Scroll up and center' })
vim.keymap.set('x', 'p', 'P', { desc = 'Paste in visual mode' })
vim.keymap.set('c', '<C-a>', '<Home>', { desc = 'Move to start of command line' })
vim.keymap.set('c', '<C-e>', '<End>', { desc = 'Move to end of command line' })
vim.keymap.set('c', '<C-f>', '<Right>', { desc = 'Move forward one character' })
vim.keymap.set('c', '<M-h>', '<C-f>', { desc = 'Open command-line window' })
vim.keymap.set('c', '<C-b>', '<Left>', { desc = 'Move backward one character' })
vim.keymap.set('c', '<M-f>', '<C-Right>', { desc = 'Move forward one word' })
vim.keymap.set('c', '<M-b>', '<C-Left>', { desc = 'Move backward one word' })
vim.keymap.set('c', '<C-u>', '<End><C-u>', { desc = 'Delete entire command line' })
vim.keymap.set('c', '<C-w>', '<C-w>', { desc = 'Delete previous word' })
vim.keymap.set('n', 'Y', 'yg_', { desc = 'Yank to end of line' })
vim.keymap.set('x', '>', '>gv', { desc = 'Indent block' })
vim.keymap.set('x', '<', '<gv', { desc = 'Deindent block' })
vim.keymap.set('n', '<Leader>uw', '<Cmd>setlocal wrap!<CR>', { desc = 'Toggle linewrap' })
vim.keymap.set('n', '<Leader>wc', '<C-w>c', { desc = 'Close current window' })
vim.keymap.set('n', '<Leader>wL', '<C-w>L', { desc = 'Move window to the far right' })
vim.keymap.set('n', '<Leader>wK', '<C-w>K', { desc = 'Move window to the top' })
vim.keymap.set('n', '<Leader>wH', '<C-w>H', { desc = 'Move window to the far left' })
vim.keymap.set('n', '<Leader>wJ', '<C-w>J', { desc = 'Move window to the bottom' })
vim.keymap.set('n', '<Leader>wo', '<C-w>o', { desc = 'Close other windows' })
vim.keymap.set('n', '<Leader>ws', '<C-w>s', { desc = 'Split window horizontally' })
vim.keymap.set('n', '<Leader>wv', '<C-w>v', { desc = 'Split window vertically' })
vim.keymap.set('n', '<Leader>wx', '<C-w>x', { desc = 'Exchange current window' })

local function history(key)
  return function() return vim.fn.wildmenumode() == 1 and '<C-e>' .. key or key end
end

vim.keymap.set('c', '<C-p>', history('<S-Up>'), { expr = true, desc = 'Previous command in history' })
vim.keymap.set('c', '<C-n>', history('<S-Down>'), { expr = true, desc = 'Next command in history' })
