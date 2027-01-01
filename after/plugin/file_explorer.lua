local keygroups = require('keygroups')
local MiniFiles = require('mini.files')

MiniFiles.setup({
  content = { prefix = function() end },
  mappings = {
    go_in_plus = '<CR>',
    go_out_plus = '-',
    go_in = '',
    go_out = '',
  },
  windows = {
    max_number = math.huge,
    preview = true,
    width_focus = 50,
    width_nofocus = 15,
    width_preview = 80,
  },
})

local function open_here() MiniFiles.open(vim.api.nvim_buf_get_name(0)) end

vim.keymap.set('n', keygroups.key('explorer', 'f'), function() MiniFiles.open() end, {
  desc = 'Toggle file explorer',
})
vim.keymap.set('n', keygroups.key('explorer', 'e'), open_here, { desc = 'Toggle file explorer (Here)' })
