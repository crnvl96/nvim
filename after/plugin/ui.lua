local keygroups = require('keygroups')
local lsp = require('lsp')
local treesitter = require('treesitter')
local util = require('util')

local yank_group = vim.api.nvim_create_augroup('HighlightYank', { clear = true })
vim.api.nvim_create_autocmd('TextYankPost', {
  group = yank_group,
  desc = 'Briefly highlight yanked text',
  callback = function() vim.hl.hl_op({ higroup = 'Visual', timeout = 200 }) end,
})

vim.o.termguicolors = true
vim.o.background = 'dark'
vim.o.cursorline = true
vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = 'yes'
vim.o.showcmd = false

-- Requires a terminal emulator with transparent background support.
local MiniColors = require('mini.colors')
MiniColors.setup()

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

vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('TransparentBg', { clear = true }),
  callback = make_transparent,
})

vim.cmd.colorscheme('miniwinter')

local MiniNotify = require('mini.notify')
MiniNotify.setup()

vim.keymap.set('n', keygroups.key('ui', 'h'), function() MiniNotify.show_history() end, {
  desc = 'Show notification history',
})

local MiniStatusline = require('mini.statusline')

MiniStatusline.setup({
  use_icons = false,
  content = {
    active = function()
      local win_id = vim.g.statusline_winid
      if type(win_id) ~= 'number' or win_id == 0 or not vim.api.nvim_win_is_valid(win_id) then
        win_id = vim.api.nvim_get_current_win()
      end
      local buf_id = vim.api.nvim_win_get_buf(win_id)

      local mode, mode_hl = MiniStatusline.section_mode({ trunc_width = 120 })
      local diagnostics = MiniStatusline.section_diagnostics({ trunc_width = 75 })
      local filename = MiniStatusline.section_filename({ trunc_width = 140 })
      local fileinfo = MiniStatusline.section_fileinfo({ trunc_width = 120 })
      local location = MiniStatusline.section_location({ trunc_width = 75 })

      return MiniStatusline.combine_groups({
        { hl = mode_hl, strings = { mode } },
        {
          hl = 'MiniStatuslineDevinfo',
          strings = { lsp.status(buf_id), diagnostics, treesitter.status(buf_id) },
        },
        '%<',
        { hl = 'MiniStatuslineFilename', strings = { filename } },
        '%=',
        { hl = 'MiniStatuslineFileinfo', strings = { fileinfo } },
        { hl = mode_hl, strings = { location } },
      })
    end,
  },
})

lsp.on_change(util.redraw_statusline)

require('mini.statuscolumn').setup()
