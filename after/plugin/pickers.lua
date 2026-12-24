local later = require('safely').later

later(function()
  local pick = require('mini.pick')
  pick.setup({ source = { show = pick.default_show } })

  local lines = "<Cmd>lua MiniExtra.pickers.buf_lines({ scope = 'current' })<CR>"
  local cmd_hist = "<Cmd>lua MiniExtra.pickers.history({ scope = ':' })<CR>"

  vim.keymap.set('n', '<Leader>fb', '<Cmd>lua MiniPick.builtin.buffers()<CR>', { desc = 'Find buffers' })
  vim.keymap.set('n', '<Leader>fh', '<Cmd>lua MiniPick.builtin.help()<CR>', { desc = 'Find help' })
  vim.keymap.set('n', '<Leader>fl', lines, { desc = 'Buffer lines' })
  vim.keymap.set('n', '<Leader>fo', '<Cmd>lua MiniExtra.pickers.oldfiles()<CR>', { desc = 'Old files' })
  vim.keymap.set('n', '<Leader>fk', '<Cmd>lua MiniExtra.pickers.keymaps()<CR>', { desc = 'Keymaps' })
  vim.keymap.set('n', '<Leader>f:', cmd_hist, { desc = 'Command history' })
end)
