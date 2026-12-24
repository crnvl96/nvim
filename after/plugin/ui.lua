local safely = require('safely')
local now, later = safely.now, safely.later

local yank_group = vim.api.nvim_create_augroup('HighlightYank', { clear = true })
vim.api.nvim_create_autocmd('TextYankPost', {
  group = yank_group,
  desc = 'Briefly highlight yanked text',
  callback = function()
    now(function() vim.hl.hl_op({ higroup = 'Visual', timeout = 200 }) end)
  end,
})

vim.o.termguicolors = true
vim.o.background = 'dark'
vim.o.cursorline = true
vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = 'yes'

-- Make Neovim completely transparent using mini.colors.
-- Requires your terminal emulator to support a transparent background.
now(function() require('mini.colors').setup() end)

local function make_transparent()
  local scheme = MiniColors.get_colorscheme()
  scheme
    :resolve_links()
    :add_transparency({
      general = true,
      float = true,
      statuscolumn = true,
      statusline = true,
      tabline = true,
      winbar = true,
    })
    :apply()
end

-- Re-apply transparency whenever the colorscheme changes.
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('TransparentBg', { clear = true }),
  callback = function() now(make_transparent) end,
})

now(function()
  vim.cmd.colorscheme('miniwinter')
  make_transparent()
  -- local hues = require('mini.hues')
  -- local palette = hues.make_palette({
  --   background = '#292c2f',
  --   foreground = '#d0d0d0',
  --   accent = 'red',
  -- })
  --
  -- palette.bg_edge = '#33363a'
  -- palette.bg_mid = '#344255'
  -- palette.red, palette.red_bg = '#d67869', '#6f2f2f'
  -- palette.orange, palette.orange_bg = '#df885f', '#60452f'
  -- palette.yellow, palette.yellow_bg = '#c09f6f', '#51512f'
  -- palette.green, palette.green_bg = '#70bb70', '#2a533f'
  -- palette.cyan, palette.cyan_bg = '#7ac0b9', '#354f6f'
  -- palette.azure, palette.azure_bg = '#8fb8ea', '#3f4273'
  -- palette.blue, palette.blue_bg = '#80a4e0', '#3f4273'
  -- palette.purple, palette.purple_bg = '#cfa0e8', '#66395a'
  -- palette.accent, palette.accent_bg = '#d67869', '#4a2034'
  --
  -- hues.apply_palette(palette)
end)

later(function() require('mini.statusline').setup({ use_icons = false }) end)
later(function() require('mini.statuscolumn').setup() end)
