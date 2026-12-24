local safely = require('safely')
local now, later = safely.now, safely.later

-- ============================================================================
-- Health checks (feature-specific dependencies)
-- ============================================================================
-- fd and rg are only needed by specific MiniPick features, so check them
-- lazily when those pickers are actually invoked.

local function check_executable(name, message)
  if vim.fn.executable(name) ~= 0 then return true end
  vim.notify(
    '[healthcheck] ' .. name .. ' is not installed.\n' .. '  ' .. message,
    vim.log.levels.ERROR,
    { title = 'Health check failed' }
  )
  return false
end

local fd_message = 'Install fd and restart Neovim. ' .. 'MiniPick uses fd for the "Find files" picker.'
local rg_message = 'Install ripgrep (rg) and restart Neovim. ' .. 'MiniPick uses rg for grep and live grep.'

-- rg (ripgrep) is required for grep / live grep features.
vim.env.RIPGREP_CONFIG_PATH = vim.fn.stdpath('config') .. '/ripgreprc'

-- ============================================================================
-- MiniPick setup
-- ============================================================================
-- Must run before registry overrides below.
later(function()
  local pick = require('mini.pick')
  pick.setup({ source = { show = pick.default_show } })
end)

-- ============================================================================
-- Find files (fd)
-- ============================================================================
later(function()
  MiniPick.registry.files = function()
    if not check_executable('fd', fd_message) then return end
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

-- ============================================================================
-- Grep / live grep (rg)
-- ============================================================================
-- Builtin `grep` plus `<C-o>` (add glob, empty clears) and `<C-e>` (switch
-- regex/plain) like `grep_live`.
later(function()
  MiniPick.registry.grep = function(local_opts)
    if not check_executable('rg', rg_message) then return end
    local_opts = vim.tbl_extend('force', { globs = {}, method = 'regex' }, local_opts or {})
    local_opts.pattern = local_opts.pattern or vim.fn.input('Grep pattern: ')
    if local_opts.pattern == '' then return end

    local rerun = function() MiniPick.registry.grep(local_opts) end
    local add_glob = function()
      local glob = vim.fn.input('Glob pattern (empty clears all): ')
      if glob == '' then
        local_opts.globs = {}
      else
        table.insert(local_opts.globs, glob)
      end
      rerun()
    end
    local switch_method = function()
      local_opts.method = local_opts.method == 'regex' and 'plain' or 'regex'
      rerun()
    end

    local mappings =
      { add_glob = { char = '<C-o>', func = add_glob }, switch_method = { char = '<C-e>', func = switch_method } }
    return MiniPick.builtin.grep(local_opts, { mappings = mappings })
  end

  vim.keymap.set('n', '<Leader>fg', '<Cmd>Pick grep<CR>', { desc = 'Grep' })
  vim.keymap.set('n', '<Leader>fs', function()
    now(function()
      if check_executable('rg', rg_message) then MiniPick.builtin.grep_live() end
    end)
  end, { desc = 'Live grep' })
end)

-- ============================================================================
-- Feature-agnostic pickers
-- ============================================================================
later(function()
  local lines = "<Cmd>lua MiniExtra.pickers.buf_lines({ scope = 'current' })<CR>"
  local cmd_hist = "<Cmd>lua MiniExtra.pickers.history({ scope = ':' })<CR>"

  vim.keymap.set('n', '<Leader>fb', '<Cmd>lua MiniPick.builtin.buffers()<CR>', { desc = 'Find buffers' })
  vim.keymap.set('n', '<Leader>fh', '<Cmd>lua MiniPick.builtin.help()<CR>', { desc = 'Find help' })
  vim.keymap.set('n', '<Leader>fl', lines, { desc = 'Buffer lines' })
  vim.keymap.set('n', '<Leader>fo', '<Cmd>lua MiniExtra.pickers.oldfiles()<CR>', { desc = 'Old files' })
  vim.keymap.set('n', '<Leader>fk', '<Cmd>lua MiniExtra.pickers.keymaps()<CR>', { desc = 'Keymaps' })
  vim.keymap.set('n', '<Leader>f:', cmd_hist, { desc = 'Command history' })
end)
