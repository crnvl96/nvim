local function later(f) require('mini.misc').safely('later', f) end

vim.o.termguicolors = true
vim.o.background = 'light'

local hues = require('mini.hues')
local palette = hues.make_palette({
  background = '#FFFCF0', -- Flexoki 'paper'
  foreground = '#100F0F', -- Flexoki 'black'
  accent = 'red',
})

-- stylua: ignore start
palette.red,     palette.red_bg    = '#AF3029', '#FFE1D5' -- Flexoki red 600, 50
palette.orange,  palette.orange_bg = '#BC5215', '#FFE7CE' -- Flexoki orange 600, 50
palette.yellow,  palette.yellow_bg = '#AD8301', '#FAEEC6' -- Flexoki yellow 600, 50
palette.green,   palette.green_bg  = '#66800B', '#EDEECF' -- Flexoki green 600, 50
palette.cyan,    palette.cyan_bg   = '#24837B', '#DDF1E4' -- Flexoki cyan 600, 50
palette.azure,   palette.azure_bg  = '#A02F6F', '#FEE4E5' -- Flexoki magenta 600, 50
palette.blue,    palette.blue_bg   = '#205EA6', '#E1ECEB' -- Flexoki blue 600, 50
palette.purple,  palette.purple_bg = '#5E409D', '#F0EAEC' -- Flexoki purple 600, 50
palette.accent,  palette.accent_bg = '#AF3029', '#F2F0E5' -- Flexoki red 600, base-50 ('bg-2')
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
end)

-- stylua: ignore start
vim.keymap.set('n', '<Leader>ff', '<Cmd>Pick files<CR>', { desc = 'Find files' })
vim.keymap.set('n', '<Leader>fg', '<Cmd>lua MiniPick.builtin.grep_live()<CR>', { desc = 'Live grep' })
vim.keymap.set('n', '<Leader>fb', '<Cmd>lua MiniPick.builtin.buffers()<CR>', { desc = 'Find buffers' })
vim.keymap.set('n', '<Leader>fh', '<Cmd>lua MiniPick.builtin.help()<CR>', { desc = 'Find help' })
vim.keymap.set('n', '<Leader>fl', "<Cmd>lua MiniExtra.pickers.buf_lines({ scope = 'current' })<CR>", { desc = 'Buffer lines' })
vim.keymap.set('n', '<Leader>fo', '<Cmd>lua MiniExtra.pickers.oldfiles()<CR>', { desc = 'Old files' })
vim.keymap.set('n', '<Leader>fk', '<Cmd>lua MiniExtra.pickers.keymaps()<CR>', { desc = 'Keymaps' })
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
