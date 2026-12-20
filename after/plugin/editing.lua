local later = require('safely').later

-- Loaded first (alphabetical file order) and scheduled first, so MiniExtra globals
-- exist before mini.ai/mini.pick in later-loaded files read them.
later(function() require('mini.extra').setup() end)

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

later(function() require('mini.operators').setup() end)
later(function() require('mini.align').setup() end)
later(function() require('mini.splitjoin').setup() end)

later(function()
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
end)

later(
  function()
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
  end
)
