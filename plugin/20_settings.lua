vim.g.mapleader = ' '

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
vim.o.colorcolumn = '+1' -- Mark 'textwidth' when it is set
vim.o.formatoptions = 'rqnl1j' -- Better comment and list formatting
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


-- stylua: ignore start
---@type [string|table, string, string, string][]
local mappings = {
    { { 'n', 'v', 'i', 'o' }, '<Esc>',              '<Esc><Cmd>noh<CR>',       'Clear highlights' },
    { { 'n', 'x' },           '<C-d>',              '<C-d>zz',                 'Scroll down and center'},
    { { 'n', 'x' },           '<C-u>',              '<C-u>zz',                 'Scroll up and center'},
    { 'x',                    'p',                  'P',                       'Paste in visual mode' },
    { 'c',                    '<C-a>',              '<Home>',                  'Move to start of command line' },
    { 'c',                    '<C-e>',              '<End>',                   'Move to end of command line' },
    { 'c',                    '<C-f>',              '<Right>',                 'Move forward one character' },
    { 'c',                    '<M-h>',              '<C-f>',                   'Open command-line window' },
    { 'c',                    '<C-b>',              '<Left>',                  'Move backward one character' },
    { 'c',                    '<M-f>',              '<C-Right>',               'Move forward one word' },
    { 'c',                    '<M-b>',              '<C-Left>',                'Move backward one word' },
    { 'c',                    '<C-u>',              '<End><C-u>',              'Delete entire command line' },
    { 'c',                    '<C-w>',              '<C-w>',                   'Delete previous word' },
    { 'n',                    'Y',                  'yg_',                     'Yank to end of line' },
    { 'x',                    '>',                  '>gv',                     'Indent block' },
    { 'x',                    '<',                  '<gv',                     'Deindent block' },
    { 'n',                    '<Leader>uw',         '<Cmd>setlocal wrap!<CR>', 'Toggle linewrap' },
    { 'n',                    '<Leader>wc',         '<C-w>c',                  'Close current window' },
    { 'n',                    '<Leader>wL',         '<C-w>L',                  'Move window to the far right' },
    { 'n',                    '<Leader>wK',         '<C-w>K',                  'Move window to the top' },
    { 'n',                    '<Leader>wH',         '<C-w>H',                  'Move window to the far left' },
    { 'n',                    '<Leader>wJ',         '<C-w>J',                  'Move window to the bottom' },
    { 'n',                    '<Leader>wo',         '<C-w>o',                  'Close other windows' },
    { 'n',                    '<Leader>ws',         '<C-w>s',                  'Split window horizontally'},
    { 'n',                    '<Leader>wv',         '<C-w>v',                  'Split window vertically'},
    { 'n',                    '<Leader>wx',         '<C-w>x',                  'Exchange current window' }
}
-- stylua: ignore end

for _, mapping in ipairs(mappings) do
  local mode, lhs, rhs, desc = unpack(mapping)
  vim.keymap.set(mode, lhs, rhs, { desc = desc })
end

-- History keys close the completion menu first, as it is open while typing.
local function history(key)
  return function() return vim.fn.wildmenumode() == 1 and '<C-e>' .. key or key end
end
vim.keymap.set('c', '<C-p>', history('<S-Up>'), { expr = true, desc = 'Previous command in history' })
vim.keymap.set('c', '<C-n>', history('<S-Down>'), { expr = true, desc = 'Next command in history' })
