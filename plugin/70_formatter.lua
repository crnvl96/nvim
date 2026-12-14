-- h MiniMisc.safely()
local function later(f) require('mini.misc').safely('later', f) end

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
    formatters_by_ft = {
      json = { 'oxfmt' },
      jsonc = { 'oxfmt' },
      markdown = { 'oxfmt' },
      lua = { 'stylua' },
      ['_'] = { 'trim_whitespace', 'trim_newlines' },
      ['*'] = { 'trim_whitespace', 'trim_newlines' },
    },
  })
end)
