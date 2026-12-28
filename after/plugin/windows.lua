vim.o.splitbelow = true
vim.o.splitright = true
vim.o.splitkeep = 'screen'

vim.keymap.set('n', '<Leader>wc', '<C-w>c', { desc = 'Close current window' })
vim.keymap.set('n', '<Leader>wL', '<C-w>L', { desc = 'Move window to the far right' })
vim.keymap.set('n', '<Leader>wK', '<C-w>K', { desc = 'Move window to the top' })
vim.keymap.set('n', '<Leader>wH', '<C-w>H', { desc = 'Move window to the far left' })
vim.keymap.set('n', '<Leader>wJ', '<C-w>J', { desc = 'Move window to the bottom' })
vim.keymap.set('n', '<Leader>wo', '<C-w>o', { desc = 'Close other windows' })
vim.keymap.set('n', '<Leader>ws', '<C-w>s', { desc = 'Split window horizontally' })
vim.keymap.set('n', '<Leader>wv', '<C-w>v', { desc = 'Split window vertically' })
vim.keymap.set('n', '<Leader>wx', '<C-w>x', { desc = 'Exchange current window' })
vim.keymap.set('n', '<leader>wh', '<C-w>h', { desc = 'Window: left' })
vim.keymap.set('n', '<leader>wj', '<C-w>j', { desc = 'Window: bottom' })
vim.keymap.set('n', '<leader>wk', '<C-w>k', { desc = 'Window: up' })
vim.keymap.set('n', '<leader>wl', '<C-w>l', { desc = 'Window: right' })
