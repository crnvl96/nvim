local conform = require('conform')

conform.setup({
  format_on_save = function(bufnr) return { bufnr = bufnr, timeout_ms = 1000, lsp_format = 'fallback' } end,
  formatters_by_ft = {
    lua = { 'stylua' },
    ['_'] = { 'trim_whitespace', 'trim_newlines', lsp_format = 'never' },
    ['*'] = { 'trim_whitespace', 'trim_newlines', lsp_format = 'never' },
  },
})
