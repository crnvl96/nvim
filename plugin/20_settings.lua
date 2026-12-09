vim.g.mapleader = ' '

vim.opt.fillchars:append({ eob = ' ' })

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

-- Don't auto-wrap comments or add a comment leader after `o`. Done on FileType
-- so filetype plugins can't turn them back on.
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('FormatOptions', { clear = true }),
  desc = "Proper 'formatoptions'",
  callback = function() vim.cmd('setlocal formatoptions-=c formatoptions-=o') end,
})

-- Toggles autoformat for the current buffer. Turning it on reflows the whole
-- buffer the way `gq` does and adds 'a' and 't' to 'formatoptions', so text
-- you type or delete keeps that shape. Turning it off puts the options back
-- and leaves the text as it is.
local autoformat_ns = vim.api.nvim_create_namespace('autoformat_cursor')

local function toggle_autoformat()
  local saved = vim.b.autoformat_saved
  if saved then
    vim.bo.formatoptions = saved.formatoptions
    vim.bo.textwidth = saved.textwidth
    vim.b.autoformat_saved = nil
    vim.notify('Autoformat off')
    return
  end

  if not vim.bo.modifiable then
    vim.notify('Autoformat: buffer is not modifiable', vim.log.levels.WARN)
    return
  end

  vim.b.autoformat_saved = { formatoptions = vim.bo.formatoptions, textwidth = vim.bo.textwidth }
  if vim.bo.textwidth == 0 then vim.bo.textwidth = 80 end
  vim.opt_local.formatoptions:append('at')
  -- 'l' would skip lines that were already long when Insert mode started.
  vim.opt_local.formatoptions:remove('l')

  -- Reflow the whole buffer. `gw` is `gq` without 'formatexpr' (which an LSP
  -- may set) so it matches what 'a' does while typing. The extmark keeps the
  -- cursor on the same text after lines are joined or split.
  local view = vim.fn.winsaveview()
  local mark = vim.api.nvim_buf_set_extmark(0, autoformat_ns, view.lnum - 1, view.col, {})
  vim.cmd('keepjumps normal! gggwG')
  local pos = vim.api.nvim_buf_get_extmark_by_id(0, autoformat_ns, mark, {})
  vim.api.nvim_buf_del_extmark(0, autoformat_ns, mark)
  view.lnum, view.col, view.curswant = pos[1] + 1, pos[2], pos[2]
  vim.fn.winrestview(view)

  vim.notify('Autoformat on (textwidth=' .. vim.bo.textwidth .. ')')
end

local yank_group = vim.api.nvim_create_augroup('HighlightYank', { clear = true })
vim.api.nvim_create_autocmd('TextYankPost', {
  group = yank_group,
  desc = 'Briefly highlight yanked text',
  callback = function() vim.hl.on_yank({ higroup = 'Visual', timeout = 200 }) end,
})


-- stylua: ignore start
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
    { 'c',                    '<C-p>',              '<S-Up>',                  'Previous command in history' },
    { 'c',                    '<C-n>',              '<S-Down>',                'Next command in history' },
    { 'c',                    '<C-u>',              '<End><C-u>',              'Delete entire command line' },
    { 'c',                    '<C-w>',              '<C-w>',                   'Delete previous word' },
    { 'n',                    'Y',                  'yg_',                     'Yank to end of line' },
    { 'x',                    '>',                  '>gv',                     'Indent block' },
    { 'x',                    '<',                  '<gv',                     'Deindent block' },
    { 'n',                    '<Leader>uw',         '<Cmd>setlocal wrap!<CR>', 'Toggle linewrap' },
    { 'n',                    '<Leader>uq',         toggle_autoformat,         'Toggle autoformat' },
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
  ---@diagnostic disable-next-line: param-type-mismatch, assign-type-mismatch
  vim.keymap.set(mode, lhs, rhs, { desc = desc })
end
