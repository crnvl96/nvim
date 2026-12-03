local function later(f) require('mini.misc').safely('later', f) end

vim.o.termguicolors = true
vim.o.background = 'dark'

local hues = require('mini.hues')
-- Palette: ef-owl (ef-themes), same as the Emacs and kitty themes.
-- Hex values are taken from ef-owl-theme.el (ef-themes 2.3.0).
local palette = hues.make_palette({
  background = '#292c2f', -- ef-owl bg-main
  foreground = '#d0d0d0', -- ef-owl fg-main
  accent = 'red',
})

-- Surface shades lifted from ef-owl (instead of the generated ones)
palette.bg_edge = '#33363a' -- ef-owl bg-popup (floats, statusline-nc, tabline fill)
palette.bg_mid  = '#344255' -- ef-owl bg-hl-line (cursor line)

-- stylua: ignore start
palette.red,     palette.red_bg    = '#d67869', '#6f2f2f' -- ef-owl red, bg-red-subtle
palette.orange,  palette.orange_bg = '#df885f', '#60452f' -- ef-owl red-warmer, bg-yellow-subtle
palette.yellow,  palette.yellow_bg = '#c09f6f', '#51512f' -- ef-owl yellow, bg-changed
palette.green,   palette.green_bg  = '#70bb70', '#2a533f' -- ef-owl green, bg-green-subtle
palette.cyan,    palette.cyan_bg   = '#7ac0b9', '#354f6f' -- ef-owl cyan-cooler, bg-cyan-subtle
palette.azure,   palette.azure_bg  = '#8fb8ea', '#3f4273' -- ef-owl cyan, bg-blue-subtle
palette.blue,    palette.blue_bg   = '#80a4e0', '#3f4273' -- ef-owl blue, bg-blue-subtle
palette.purple,  palette.purple_bg = '#cfa0e8', '#66395a' -- ef-owl magenta-cooler, bg-magenta-subtle
palette.accent,  palette.accent_bg = '#d67869', '#4a2034' -- ef-owl red, bg-removed-faint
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
