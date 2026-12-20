-- h MiniMisc.safely()
local function later(f) require('mini.misc').safely('later', f) end

later(function() require('mini.operators').setup() end)
later(function() require('mini.extra').setup() end)
later(function() require('mini.align').setup() end)
later(function() require('mini.splitjoin').setup() end)

later(function()
  local ai = require('mini.ai')
  ai.setup({
    custom_textobjects = {
      g = MiniExtra.gen_ai_spec.buffer(),
      f = ai.gen_spec.treesitter({
        a = '@function.outer',
        i = '@function.inner',
      }),
    },
    search_method = 'cover',
  })
end)

later(function()
  require('mini.files').setup({
    content = { prefix = function() end },
    mappings = {
      go_in_plus = '<CR>',
      go_out_plus = '-',
      go_in = '',
      go_out = '',
    },
    windows = {
      max_number = math.huge,
      preview = true,
      width_focus = 50,
      width_nofocus = 15,
      width_preview = 80,
    },
  })

  local open_here = '<Cmd>lua MiniFiles.open(vim.api.nvim_buf_get_name(0))<CR>'

  vim.keymap.set('n', '<Leader>ef', '<Cmd>lua MiniFiles.open()<CR>', { desc = 'Toggle file explorer' })
  vim.keymap.set('n', '<Leader>ee', open_here, { desc = 'Toggle file explorer (Here)' })
end)

later(
  function()
    require('mini.surround').setup({
      mappings = {
        add = 'sa',
        delete = 'sd',
        replace = 'sr',
        find = '',
        find_left = '',
        highlight = '',
        suffix_last = '',
        suffix_next = '',
      },
    })
  end
)

later(function()
  vim.env.RIPGREP_CONFIG_PATH = vim.fn.stdpath('config') .. '/ripgreprc'
  local pick = require('mini.pick')
  pick.setup({ source = { show = pick.default_show } })

  MiniPick.registry.files = function()
    return MiniPick.builtin.cli({
      command = { 'fd', '--type=f', '--hidden', '--exclude=.git', '--color=never' },
    }, {
      source = {
        name = 'Files (fd)',
      },
    })
  end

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

  local lines = "<Cmd>lua MiniExtra.pickers.buf_lines({ scope = 'current' })<CR>"
  local cmd_hist = "<Cmd>lua MiniExtra.pickers.history({ scope = ':' })<CR>"

  vim.keymap.set('n', '<Leader>ff', '<Cmd>Pick files<CR>', { desc = 'Find files' })
  vim.keymap.set('n', '<Leader>fg', '<Cmd>Pick grep<CR>', { desc = 'Grep' })
  vim.keymap.set('n', '<Leader>fs', '<Cmd>lua MiniPick.builtin.grep_live()<CR>', { desc = 'Live grep' })
  vim.keymap.set('n', '<Leader>fb', '<Cmd>lua MiniPick.builtin.buffers()<CR>', { desc = 'Find buffers' })
  vim.keymap.set('n', '<Leader>fh', '<Cmd>lua MiniPick.builtin.help()<CR>', { desc = 'Find help' })
  vim.keymap.set('n', '<Leader>fl', lines, { desc = 'Buffer lines' })
  vim.keymap.set('n', '<Leader>fo', '<Cmd>lua MiniExtra.pickers.oldfiles()<CR>', { desc = 'Old files' })
  vim.keymap.set('n', '<Leader>fk', '<Cmd>lua MiniExtra.pickers.keymaps()<CR>', { desc = 'Keymaps' })
  vim.keymap.set('n', '<Leader>f:', cmd_hist, { desc = 'Command history' })
end)
