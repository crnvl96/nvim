-- Health check: external dependencies required by this config.
-- git, tree-sitter-cli, and a C compiler are mandatory: git is required by
-- `vim.pack` to clone plugins, and the tree-sitter CLI plus a C compiler are
-- required by nvim-treesitter to build parsers. Missing any is a hard stop at
-- startup.

local M = {}

-- Hard stop: these are mandatory for the config to function. If any are
-- missing, print install instructions and wait for a keypress before exiting.
local function check_hard_requirements()
  local missing = {}

  if vim.fn.executable('git') == 0 then
    table.insert(missing, 'git\n    Install git. Required by the plugin manager (vim.pack) and other features.')
  end

  if vim.fn.executable('tree-sitter') == 0 then
    table.insert(
      missing,
      'tree-sitter-cli\n    Install tree-sitter-cli (provides the `tree-sitter` executable). '
        .. 'Required by nvim-treesitter to build parsers.'
    )
  end

  local has_compiler = false
  for _, compiler in ipairs({ 'gcc', 'clang', 'cc' }) do
    if vim.fn.executable(compiler) == 1 then
      has_compiler = true
      break
    end
  end
  if not has_compiler then
    table.insert(
      missing,
      'C compiler\n    Install one of: gcc, clang, cc. Required to build tree-sitter parsers from source.'
    )
  end

  if #missing == 0 then return end

  local lines = { 'You must install the following before opening Neovim:' }
  for _, item in ipairs(missing) do
    table.insert(lines, '  - ' .. item)
  end
  table.insert(lines, '')
  table.insert(lines, 'Press any key to exit.')
  local message = table.concat(lines, '\n')

  if #vim.api.nvim_list_uis() == 0 then
    io.stderr:write(message .. '\n')
    vim.cmd('cquit 1')
  end

  vim.api.nvim_echo({ { message, 'ErrorMsg' } }, true, {})
  vim.fn.getchar()
  vim.cmd('cquit 1')
end

-- Check clipboard provider based on platform and display server.
-- macOS uses pbcopy/pbpaste internally; Linux needs xclip/xsel (X11) or wl-copy (Wayland).
local function check_clipboard_provider()
  local sysname = vim.loop.os_uname().sysname

  if sysname == 'Darwin' then
    if vim.fn.executable('pbcopy') == 0 then
      vim.schedule(
        function()
          vim.notify(
            '[healthcheck] pbcopy is not installed.\n'
              .. '  Install pbcopy (macOS CLI tools). '
              .. 'Required for clipboard support.',
            vim.log.levels.ERROR,
            { title = 'Health check failed' }
          )
        end
      )
    end
    return
  end

  if sysname == 'Linux' then
    local wayland = vim.env.WAYLAND_DISPLAY ~= nil and vim.env.WAYLAND_DISPLAY ~= ''
    local x11 = vim.env.DISPLAY ~= nil and vim.env.DISPLAY ~= ''

    if wayland then
      if vim.fn.executable('wl-copy') == 0 then
        vim.schedule(
          function()
            vim.notify(
              '[healthcheck] wl-copy is not installed.\n'
                .. '  Install wl-clipboard. '
                .. 'Required for clipboard support on Wayland.',
              vim.log.levels.ERROR,
              { title = 'Health check failed' }
            )
          end
        )
      end
    elseif x11 then
      if vim.fn.executable('xclip') == 0 and vim.fn.executable('xsel') == 0 then
        vim.schedule(
          function()
            vim.notify(
              '[healthcheck] No X11 clipboard provider found.\n'
                .. '  Install xclip or xsel. '
                .. 'Required for clipboard support on X11.',
              vim.log.levels.ERROR,
              { title = 'Health check failed' }
            )
          end
        )
      end
    end
    -- headless Linux: no clipboard provider needed
  end
end

vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  group = vim.api.nvim_create_augroup('HealthCheck', { clear = true }),
  callback = function()
    check_hard_requirements()
    check_clipboard_provider()
  end,
  desc = 'Check external dependencies (hard stop: git, tree-sitter-cli, C compiler; warning: clipboard)',
})

return M
