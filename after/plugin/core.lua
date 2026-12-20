vim.g.mapleader = ' '

vim.o.mouse = 'a'
vim.o.mousescroll = 'ver:1,hor:3'

vim.o.swapfile = false
vim.o.undofile = true
vim.o.autoread = true

vim.o.clipboard = 'unnamedplus'

vim.o.spell = false

vim.keymap.set({ 'n', 'v', 'i', 'o' }, '<Esc>', '<Esc><Cmd>noh<CR>', { desc = 'Clear highlights' })
vim.keymap.set({ 'n', 'x' }, '<C-d>', '<C-d>zz', { desc = 'Scroll down and center' })
vim.keymap.set({ 'n', 'x' }, '<C-u>', '<C-u>zz', { desc = 'Scroll up and center' })
