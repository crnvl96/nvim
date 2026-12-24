-- Health check: external dependencies required by this config.
-- git is mandatory because `vim.pack` clones plugins from GitHub.
-- fd is used by MiniPick for finding files.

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

local function check_fd()
  check_executable(
    'fd',
    'Install fd and restart Neovim. '
      .. 'MiniPick uses fd for the "Find files" picker.'
  )
end

vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  group = vim.api.nvim_create_augroup('HealthCheck', { clear = true }),
  callback = function()
    check_git()
    check_fd()
  end,
  desc = 'Check required external dependencies (git, fd)',
})

return M
