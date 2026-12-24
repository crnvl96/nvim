local later = require('safely').later

-- Health check: fd is required for the "Find files" feature.
-- Kept close to the feature since it is only used by MiniPick's file picker.
local function check_fd()
  if vim.fn.executable('fd') == 0 then
    vim.schedule(function()
      vim.notify(
        '[healthcheck] fd is not installed.\n'
          .. '  Install fd and restart Neovim. '
          .. 'MiniPick uses fd for the "Find files" picker.',
        vim.log.levels.ERROR,
        { title = 'Health check failed' }
      )
    end)
  end
end

vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  callback = check_fd,
  desc = 'Check fd dependency for find feature',
})

later(function()
  MiniPick.registry.files = function()
    return MiniPick.builtin.cli({
      command = { 'fd', '--type=f', '--hidden', '--exclude=.git', '--color=never' },
    }, {
      source = {
        name = 'Files (fd)',
      },
    })
  end

  vim.keymap.set('n', '<Leader>ff', '<Cmd>Pick files<CR>', { desc = 'Find files' })
end)
