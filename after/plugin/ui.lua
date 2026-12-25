local yank_group = vim.api.nvim_create_augroup('HighlightYank', { clear = true })
vim.api.nvim_create_autocmd('TextYankPost', {
  group = yank_group,
  desc = 'Briefly highlight yanked text',
  callback = function()
    vim.hl.hl_op({ higroup = 'Visual', timeout = 200 })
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
require('mini.colors').setup()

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
  callback = make_transparent,
})

vim.cmd.colorscheme('miniwinter')
make_transparent()

require('mini.statusline').setup({ use_icons = false })
require('mini.statuscolumn').setup()
