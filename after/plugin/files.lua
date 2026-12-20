local later = require('safely').later

later(function()
  require('mini.files').setup({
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

  local open_here = '<Cmd>lua MiniFiles.open(vim.api.nvim_buf_get_name(0))<CR>'

  vim.keymap.set('n', '<Leader>ef', '<Cmd>lua MiniFiles.open()<CR>', { desc = 'Toggle file explorer' })
  vim.keymap.set('n', '<Leader>ee', open_here, { desc = 'Toggle file explorer (Here)' })
end)
