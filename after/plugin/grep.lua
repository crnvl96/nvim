-- rg (ripgrep) is required for the grep / live grep features.
-- Health check is kept close to the feature since rg is only used by MiniPick grep.
vim.env.RIPGREP_CONFIG_PATH = vim.fn.stdpath('config') .. '/ripgreprc'

local later = require('safely').later

local function check_rg()
  if vim.fn.executable('rg') == 0 then
    vim.schedule(function()
      vim.notify(
        '[healthcheck] rg is not installed.\n'
          .. '  Install ripgrep (rg) and restart Neovim. '
          .. 'MiniPick uses rg for grep and live grep.',
        vim.log.levels.ERROR,
        { title = 'Health check failed' }
      )
    end)
  end
end

vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  callback = check_rg,
  desc = 'Check rg dependency for grep feature',
})

later(function()
  -- Builtin `grep` plus `<C-o>` (add glob, empty clears) and `<C-e>` (switch regex/plain) like `grep_live`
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
