-- Don't auto-wrap comments or add a comment leader after `o`. Done on FileType
-- so filetype plugins can't turn them back on.
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('FormatOptions', { clear = true }),
  desc = "Proper 'formatoptions'",
  callback = function() vim.cmd('setlocal formatoptions-=c formatoptions-=o') end,
})

local later = require('safely').later

vim.o.autoindent = true
vim.o.smartindent = true
vim.o.colorcolumn = '+1'
vim.o.formatoptions = 'rqnl1j'
-- Start of a list item for `gq`/`gw`: a digit, -, + or *, optionally followed
-- by . or ), then at least one space.
vim.o.formatlistpat = [[^\s*[0-9\-\+\*]\+[\.\)]*\s\+]]

later(function()
  local conform = require('conform')

  conform.setup({
    format_on_save = function(bufnr) return { bufnr = bufnr, timeout_ms = 1000, lsp_format = 'fallback' } end,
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
