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

require('mini.notify').setup()

vim.keymap.set('n', '<Leader>uh', '<Cmd>lua MiniNotify.show_history()<CR>', { desc = 'Show notification history' })

local MiniStatusline = require('mini.statusline')

local function lsp_status(buf_id)
  if vim.g.lsp_enabled ~= true then return 'LSP: off' end

  local names = {}
  local seen = {}
  local ok, clients = pcall(vim.lsp.get_clients, { bufnr = buf_id })
  if ok then
    for _, client in ipairs(clients) do
      if not seen[client.name] then
        seen[client.name] = true
        names[#names + 1] = client.name
      end
    end
  end

  if #names == 0 then return 'LSP: -' end
  table.sort(names)
  return 'LSP: ' .. table.concat(names, ', ')
end

local function treesitter_status(buf_id)
  local highlighter = vim.treesitter.highlighter and vim.treesitter.highlighter.active[buf_id]
  if not (highlighter and highlighter.tree) then return 'TS: off' end

  local ok, language = pcall(highlighter.tree.lang, highlighter.tree)
  if ok and type(language) == 'string' and language ~= '' then return 'TS: ' .. language end
  return 'TS: on'
end

local function opencode_status()
  if not vim.g.opencode_working then return '' end
  return vim.g.opencode_status or 'opencode'
end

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
          strings = { lsp_status(buf_id), diagnostics, treesitter_status(buf_id) },
        },
        '%<',
        { hl = 'MiniStatuslineFilename', strings = { filename } },
        '%=',
        { hl = 'MiniStatuslineDevinfo', strings = { opencode_status() } },
        { hl = 'MiniStatuslineFileinfo', strings = { fileinfo } },
        { hl = mode_hl, strings = { location } },
      })
    end,
  },
})

vim.api.nvim_create_autocmd('User', {
  group = vim.api.nvim_create_augroup('LSPStatusline', { clear = true }),
  pattern = 'LspToggle',
  callback = util.redraw_statusline,
  desc = 'Refresh statusline on LSP toggle',
})

require('mini.statuscolumn').setup()
