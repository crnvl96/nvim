-- Loaded first (alphabetical file order) and scheduled first, so MiniExtra globals
-- exist before mini.ai/mini.pick in later-loaded files read them.
require('mini.extra').setup()

vim.o.breakindent = true
vim.o.foldenable = false
vim.o.linebreak = true
vim.o.wrap = false

vim.o.expandtab = true
vim.o.smartcase = true
vim.o.ignorecase = true
vim.o.infercase = true
vim.o.incsearch = true
vim.o.shiftwidth = 2
vim.o.softtabstop = 2
vim.o.tabstop = 2

vim.o.virtualedit = 'block'

vim.keymap.set('x', 'p', 'P', { desc = 'Paste in visual mode' })
vim.keymap.set('n', 'Y', 'yg_', { desc = 'Yank to end of line' })
vim.keymap.set('x', '>', '>gv', { desc = 'Indent block' })
vim.keymap.set('x', '<', '<gv', { desc = 'Deindent block' })
vim.keymap.set('n', '<Leader>uw', '<Cmd>setlocal wrap!<CR>', { desc = 'Toggle linewrap' })

require('mini.operators').setup()
require('mini.align').setup()
require('mini.splitjoin').setup()

local ai = require('mini.ai')
ai.setup({
  custom_textobjects = {
    g = MiniExtra.gen_ai_spec.buffer(),
    f = ai.gen_spec.treesitter({
      a = '@function.outer',
      i = '@function.inner',
    }),
  },
  search_method = 'cover',
})

require('mini.surround').setup({
  mappings = {
    add = 'sa',
    delete = 'sd',
    replace = 'sr',
    find = '',
    find_left = '',
    highlight = '',
    suffix_last = '',
    suffix_next = '',
  },
})
