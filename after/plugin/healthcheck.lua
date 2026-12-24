-- Health check: external dependencies required by this config.
-- git is mandatory because `vim.pack` clones plugins from GitHub.

local M = {}

local function check_git()
  if vim.fn.executable('git') == 0 then
    vim.schedule(function()
      vim.notify(
        '[healthcheck] git is not installed.\n'
          .. '  Install git and restart Neovim. '
          .. 'The plugin manager (vim.pack) cannot work without it.',
        vim.log.levels.ERROR,
        { title = 'Health check failed' }
      )
    end)
  end
end

vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  group = vim.api.nvim_create_augroup('HealthCheck', { clear = true }),
  callback = check_git,
  desc = 'Check required external dependencies (git)',
})

return M
