local later = require('safely').later

-- ============================================================================
-- Health checks (feature-specific dependencies)
-- ============================================================================
-- These are kept here because fd/rg are only used by specific MiniPick
-- features, not by the entire config (unlike git, which is a global
-- pre-requisite checked in after/plugin/healthcheck.lua).

-- fd is required for the "Find files" feature.
local function check_fd()
  if vim.fn.executable('fd') == 0 then
    vim.schedule(
      function()
        vim.notify(
          '[healthcheck] fd is not installed.\n'
            .. '  Install fd and restart Neovim. '
            .. 'MiniPick uses fd for the "Find files" picker.',
          vim.log.levels.ERROR,
          { title = 'Health check failed' }
        )
      end
    )
  end
end

vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  callback = check_fd,
  desc = 'Check fd dependency for find feature',
})

-- rg (ripgrep) is required for grep / live grep features.
vim.env.RIPGREP_CONFIG_PATH = vim.fn.stdpath('config') .. '/ripgreprc'

local function check_rg()
  if vim.fn.executable('rg') == 0 then
    vim.schedule(
      function()
        vim.notify(
          '[healthcheck] rg is not installed.\n'
            .. '  Install ripgrep (rg) and restart Neovim. '
            .. 'MiniPick uses rg for grep and live grep.',
          vim.log.levels.ERROR,
          { title = 'Health check failed' }
        )
      end
    )
  end
end

vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  callback = check_rg,
  desc = 'Check rg dependency for grep feature',
})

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
  vim.keymap.set('n', '<Leader>fs', '<Cmd>lua MiniPick.builtin.grep_live()<CR>', { desc = 'Live grep' })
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
