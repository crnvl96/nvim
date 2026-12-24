-- Don't auto-wrap comments or add a comment leader after `o`. Done on FileType
-- so filetype plugins can't turn them back on.
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('FormatOptions', { clear = true }),
  desc = "Proper 'formatoptions'",
  callback = function() vim.cmd('setlocal formatoptions-=c formatoptions-=o') end,
})

local later = require('safely').later

vim.g.autoformat = false

local function toggle_autoformat()
  vim.g.autoformat = not vim.g.autoformat
  vim.notify('Autoformat ' .. (vim.g.autoformat and 'enabled' or 'disabled'))
end

vim.keymap.set('n', '<Leader>uf', toggle_autoformat, { desc = 'Toggle autoformat on save' })

vim.o.autoindent = true
vim.o.smartindent = true
vim.o.colorcolumn = '+1'
vim.o.formatoptions = 'rqnl1j'
-- Start of a list item for `gq`/`gw`: a digit, -, + or *, optionally followed
-- by . or ), then at least one space.
vim.o.formatlistpat = [[^\s*[0-9\-\+\*]\+[\.\)]*\s\+]]

-- Health checks: formatters required by specific language features.
-- Kept close to the conform.nvim config since each formatter is only needed
-- for its respective filetypes. Non-blocking: shows a notification, Neovim
-- keeps running.
local function check_formatter(name, message)
  if vim.fn.executable(name) == 0 then
    vim.schedule(
      function()
        vim.notify(
          '[healthcheck] ' .. name .. ' is not installed.\n' .. '  ' .. message,
          vim.log.levels.ERROR,
          { title = 'Health check failed' }
        )
      end
    )
  end
end

vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  callback = function()
    check_formatter('stylua', 'Install stylua and restart Neovim. ' .. 'Required for Lua formatting.')
    check_formatter('oxfmt', 'Install oxfmt and restart Neovim. ' .. 'Required for JSON/Markdown formatting.')
    check_formatter(
      'prettier',
      'Install prettier and restart Neovim. ' .. 'Configured as a formatter (currently unmapped).'
    )
  end,
  desc = 'Check formatter dependencies (stylua, oxfmt, prettier)',
})

later(function()
  local conform = require('conform')

  conform.setup({
    format_on_save = function(bufnr)
      if not vim.g.autoformat then return nil end
      return { bufnr = bufnr, timeout_ms = 1000, lsp_format = 'fallback' }
    end,
    notify_on_error = false,
    notify_no_formatters = false,
    formatters = {
      prettier = { require_cwd = true },
      oxfmt = { require_cwd = true },
    },
    formatters_by_ft = {
      ['_'] = { 'trim_whitespace', 'trim_newlines' },
      go = { name = 'gopls', lsp_format = 'prefer' },
      json = { 'oxfmt' },
      jsonc = { 'oxfmt' },
      markdown = { 'oxfmt' },
      lua = { 'stylua' },
    },
  })
end)
