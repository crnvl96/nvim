local deps = require('deps')

local hard_requirements = {
  {
    executables = { 'git' },
    message = 'git\n    Install git. Required by the plugin manager (vim.pack) and other features.',
  },
  {
    executables = { 'tree-sitter' },
    message = 'tree-sitter-cli\n    Install tree-sitter-cli (provides the `tree-sitter` executable). '
      .. 'Required by nvim-treesitter to build parsers.',
  },
  {
    executables = { 'gcc', 'clang', 'cc' },
    message = 'C compiler\n    Install one of: gcc, clang, cc. Required to build tree-sitter parsers from source.',
  },
}

local function check_hard_requirements()
  local missing = {}
  for _, requirement in ipairs(hard_requirements) do
    if not deps.any(requirement.executables) then table.insert(missing, requirement.message) end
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

local function check_clipboard_provider()
  local sysname = vim.uv.os_uname().sysname
  if sysname == 'Darwin' then
    deps.check('pbcopy', deps.install_hint('pbcopy (macOS CLI tools)', 'clipboard support'))
    return
  end
  if sysname ~= 'Linux' then return end

  local wayland = vim.env.WAYLAND_DISPLAY ~= nil and vim.env.WAYLAND_DISPLAY ~= ''
  local x11 = vim.env.DISPLAY ~= nil and vim.env.DISPLAY ~= ''
  if wayland then
    deps.check('wl-copy', deps.install_hint('wl-clipboard', 'clipboard support on Wayland'))
  elseif x11 then
    deps.check_any(
      { 'xclip', 'xsel' },
      'No X11 clipboard provider found.',
      deps.install_hint('xclip or xsel', 'clipboard support on X11')
    )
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
