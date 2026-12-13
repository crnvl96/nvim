local function later(f) require('mini.misc').safely('later', f) end

vim.o.termguicolors = true
vim.o.background = 'dark'

local hues = require('mini.hues')
local palette = hues.make_palette({
  background = '#292c2f',
  foreground = '#d0d0d0',
  accent = 'red',
})

palette.bg_edge = '#33363a'
palette.bg_mid = '#344255'

-- stylua: ignore start
palette.red,     palette.red_bg    = '#d67869', '#6f2f2f'
palette.orange,  palette.orange_bg = '#df885f', '#60452f'
palette.yellow,  palette.yellow_bg = '#c09f6f', '#51512f'
palette.green,   palette.green_bg  = '#70bb70', '#2a533f'
palette.cyan,    palette.cyan_bg   = '#7ac0b9', '#354f6f'
palette.azure,   palette.azure_bg  = '#8fb8ea', '#3f4273'
palette.blue,    palette.blue_bg   = '#80a4e0', '#3f4273'
palette.purple,  palette.purple_bg = '#cfa0e8', '#66395a'
palette.accent,  palette.accent_bg = '#d67869', '#4a2034'
-- stylua: ignore end

hues.apply_palette(palette)

require('mini.statusline').setup({ use_icons = false })
require('mini.statuscolumn').setup()
require('mini.operators').setup()

require('mini.files').setup({
  content = {
    -- Show no icons
    prefix = function() end,
  },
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

-- stylua: ignore start
vim.keymap.set('n', '<Leader>ef', '<Cmd>lua MiniFiles.open()<CR>', { desc = 'Toggle file explorer' })
vim.keymap.set('n', '<Leader>ee', '<Cmd>lua MiniFiles.open(vim.api.nvim_buf_get_name(0))<CR>', { desc = 'Toggle file explorer (Here)' })
-- stylua: ignore end

require('mini.indentscope').setup({
  options = {
    border = 'both',
    indent_at_cursor = true,
    n_lines = 10000,
    try_as_border = true,
  },
  symbol = '╎',
})

vim.o.completeopt = 'menuone,noselect,fuzzy,nosort'
local completion = require('mini.completion')
completion.setup({
  lsp_completion = { source_func = 'omnifunc', auto_setup = false },
})

vim.lsp.config('*', { capabilities = completion.get_lsp_capabilities() })
vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(event) vim.bo[event.buf].omnifunc = 'v:lua.MiniCompletion.completefunc_lsp' end,
  desc = 'Use mini.completion for LSP completion',
})

local map_multistep = require('mini.keymap').map_multistep
map_multistep({ 'i', 's' }, '<Tab>', { 'pmenu_next' })
map_multistep({ 'i', 's' }, '<S-Tab>', { 'pmenu_prev' })
map_multistep('i', '<CR>', { 'pmenu_accept' })

later(function()
  require('mini.extra').setup()
  require('mini.align').setup()
  require('mini.splitjoin').setup()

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
end)

-- stylua: ignore start
vim.keymap.set('n', '<Leader>ff', '<Cmd>Pick files<CR>', { desc = 'Find files' })
vim.keymap.set('n', '<Leader>fg', '<Cmd>Pick grep<CR>', { desc = 'Grep' })
vim.keymap.set('n', '<Leader>fs', '<Cmd>lua MiniPick.builtin.grep_live()<CR>', { desc = 'Live grep' })
vim.keymap.set('n', '<Leader>fb', '<Cmd>lua MiniPick.builtin.buffers()<CR>', { desc = 'Find buffers' })
vim.keymap.set('n', '<Leader>fh', '<Cmd>lua MiniPick.builtin.help()<CR>', { desc = 'Find help' })
vim.keymap.set('n', '<Leader>fl', "<Cmd>lua MiniExtra.pickers.buf_lines({ scope = 'current' })<CR>", { desc = 'Buffer lines' })
vim.keymap.set('n', '<Leader>fo', '<Cmd>lua MiniExtra.pickers.oldfiles()<CR>', { desc = 'Old files' })
vim.keymap.set('n', '<Leader>fk', '<Cmd>lua MiniExtra.pickers.keymaps()<CR>', { desc = 'Keymaps' })
vim.keymap.set('n', '<Leader>f:', "<Cmd>lua MiniExtra.pickers.history({ scope = ':' })<CR>", { desc = 'Command history' })
-- stylua: ignore end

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

  local miniclue = require('mini.clue')
  miniclue.setup({
    triggers = {
      { mode = { 'n', 'x' }, keys = '<Leader>' },
      { mode = 'n', keys = '[' },
      { mode = 'n', keys = ']' },
      { mode = 'i', keys = '<C-x>' },
      { mode = { 'n', 'x' }, keys = 'g' },
      { mode = { 'n', 'x' }, keys = "'" },
      { mode = { 'n', 'x' }, keys = '`' },
      { mode = { 'n', 'x' }, keys = '"' },
      { mode = { 'i', 'c' }, keys = '<C-r>' },
      { mode = 'n', keys = '<C-w>' },
      { mode = { 'n', 'x' }, keys = 'z' },
    },
    clues = {
      { mode = 'n', keys = '<Leader>d', desc = '+Diff' },
      { mode = 'n', keys = '<Leader>e', desc = '+Explorer' },
      { mode = 'n', keys = '<Leader>f', desc = '+Find' },
      { mode = 'n', keys = '<Leader>l', desc = '+LSP' },
      { mode = { 'n', 'x' }, keys = '<Leader>u', desc = '+UI' },
      { mode = { 'n', 'x' }, keys = '<Leader>h', desc = '+Hunks' },
      { mode = 'n', keys = '<Leader>w', desc = '+Window' },
      miniclue.gen_clues.square_brackets(),
      miniclue.gen_clues.builtin_completion(),
      miniclue.gen_clues.g(),
      miniclue.gen_clues.marks(),
      miniclue.gen_clues.registers(),
      miniclue.gen_clues.windows(),
      miniclue.gen_clues.z(),
    },
    window = {
      delay = 1000,
      config = {
        width = 'auto',
      },
    },
  })
end)
