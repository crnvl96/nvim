vim.g.mapleader = ' '

vim.o.completeopt = 'menuone,noselect,fuzzy,nosort'
vim.o.termguicolors = true
vim.o.background = 'dark'
vim.o.mouse = 'a'
vim.o.mousescroll = 'ver:1,hor:3'
vim.o.undofile = true
vim.o.autoread = true
vim.o.clipboard = 'unnamedplus'
vim.o.swapfile = false
vim.o.undofile = true
vim.o.breakindent = true
vim.o.cursorline = true
vim.o.foldenable = false
vim.o.linebreak = true
vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = 'yes'
vim.o.spell = false
vim.o.splitbelow = true
vim.o.splitkeep = 'screen'
vim.o.splitright = true
vim.o.wrap = false
vim.o.autoindent = true
vim.o.expandtab = true
vim.o.ignorecase = true
vim.o.incsearch = true
vim.o.infercase = true
vim.o.shiftwidth = 2
vim.o.smartcase = true
vim.o.smartindent = true
vim.o.softtabstop = 2
vim.o.tabstop = 2
vim.o.virtualedit = 'block'
-- Mark 'textwidth' when it is set
vim.o.colorcolumn = '+1'
-- Better comment and list formatting
vim.o.formatoptions = 'rqnl1j'
-- Start of a list item for `gq`/`gw`: a digit, -, + or *, optionally followed
-- by . or ), then at least one space.
vim.o.formatlistpat = [[^\s*[0-9\-\+\*]\+[\.\)]*\s\+]]
-- Command-line completion: fuzzy popup menu that opens as you type, without
-- inserting anything until an item is picked. Buffers sort by last use.
vim.o.wildoptions = 'pum,fuzzy'
vim.o.wildmode = 'noselect:lastused,full'
vim.o.wildignorecase = true -- 'fuzzy' does not apply to file names
vim.o.pumheight = 15

vim.api.nvim_create_autocmd('CmdlineChanged', {
  group = vim.api.nvim_create_augroup('CmdlineAutocomplete', { clear = true }),
  pattern = { ':', '/', '?' },
  desc = 'Autocomplete the command line',
  callback = function() vim.fn.wildtrigger() end,
})

-- Don't auto-wrap comments or add a comment leader after `o`. Done on FileType
-- so filetype plugins can't turn them back on.
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('FormatOptions', { clear = true }),
  desc = "Proper 'formatoptions'",
  callback = function() vim.cmd('setlocal formatoptions-=c formatoptions-=o') end,
})

local yank_group = vim.api.nvim_create_augroup('HighlightYank', { clear = true })
vim.api.nvim_create_autocmd('TextYankPost', {
  group = yank_group,
  desc = 'Briefly highlight yanked text',
  callback = function() vim.hl.hl_op({ higroup = 'Visual', timeout = 200 }) end,
})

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

-- History keys close the completion menu first, as it is open while typing.
local function history(key)
  return function() return vim.fn.wildmenumode() == 1 and '<C-e>' .. key or key end
end
vim.keymap.set('c', '<C-p>', history('<S-Up>'), { expr = true, desc = 'Previous command in history' })
vim.keymap.set('c', '<C-n>', history('<S-Down>'), { expr = true, desc = 'Next command in history' })
