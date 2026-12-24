-- Health check: external dependencies required by this config.
-- git is mandatory because `vim.pack` clones plugins from GitHub.
-- It is a pre-requisite for the entire config to work.

local M = {}

local function check_executable(name, message)
  if vim.fn.executable(name) == 0 then
    vim.schedule(
      function()
        vim.notify(
          '[healthcheck] ' .. name .. ' is not installed.\n' .. '  ' .. message,
          vim.log.levels.ERROR,
          { title = 'Health check failed' }
        )
      end
    )
  end
end

local function check_git()
  check_executable('git', 'Install git and restart Neovim. ' .. 'The plugin manager (vim.pack) cannot work without it.')
end

-- Check C compiler: any of gcc, clang, cc is sufficient.
-- Required to build tree-sitter parsers from source.
local function check_c_compiler()
  local compilers = { 'gcc', 'clang', 'cc' }
  local found = false
  for _, compiler in ipairs(compilers) do
    if vim.fn.executable(compiler) == 1 then
      found = true
      break
    end
  end
  if not found then
    vim.schedule(
      function()
        vim.notify(
          '[healthcheck] No C compiler found.\n'
            .. '  Install one of: gcc, clang, cc. '
            .. 'Required to build tree-sitter parsers.',
          vim.log.levels.ERROR,
          { title = 'Health check failed' }
        )
      end
    )
  end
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
    check_git()
    check_c_compiler()
    check_clipboard_provider()
  end,
  desc = 'Check required external dependencies (git, C compiler, clipboard)',
})

return M
