-- Health check: external dependencies required by this config.
-- git is mandatory because `vim.pack` clones plugins from GitHub.
-- It is a pre-requisite for the entire config to work.

local M = {}

local function check_executable(name, message)
  if vim.fn.executable(name) == 0 then
    vim.schedule(function()
      vim.notify(
        '[healthcheck] ' .. name .. ' is not installed.\n'
          .. '  ' .. message,
        vim.log.levels.ERROR,
        { title = 'Health check failed' }
      )
    end)
  end
end

local function check_git()
  check_executable(
    'git',
    'Install git and restart Neovim. '
      .. 'The plugin manager (vim.pack) cannot work without it.'
  )
end

vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  group = vim.api.nvim_create_augroup('HealthCheck', { clear = true }),
  callback = check_git,
  desc = 'Check required external dependencies (git)',
})

return M
