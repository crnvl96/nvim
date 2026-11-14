local ide = require('ide')

vim.api.nvim_create_user_command('IDE', function(opts)
  local action = opts.args
  if action == '' or action == 'toggle' then
    ide.set_enabled(not ide.enabled)
  elseif action == 'on' then
    ide.set_enabled(true)
  elseif action == 'off' then
    ide.set_enabled(false)
  elseif action ~= 'status' then
    vim.notify('Usage: :IDE [on|off|toggle|status]', vim.log.levels.ERROR)
    return
  end
  vim.notify('IDE mode: ' .. (ide.enabled and 'on' or 'off'))
end, {
  nargs = '?',
  complete = function(lead)
    return vim.tbl_filter(function(action) return vim.startswith(action, lead) end, { 'on', 'off', 'toggle', 'status' })
  end,
  desc = 'Toggle IDE mode (LSP and code formatting)',
})

vim.keymap.set('n', '<Leader>ui', '<Cmd>IDE<CR>', { desc = 'Toggle IDE mode' })
