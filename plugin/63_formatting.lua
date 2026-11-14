local conform = require('conform')
local ide = require('ide')

-- Gate both format-on-save and ordinary conform.format() calls. Keep cleanup
-- out of these lists so it cannot suppress the LSP formatting fallback.
local function ide_formatters(names)
  return function()
    if not ide.enabled then return { lsp_format = 'never' } end
    return vim.tbl_extend('force', names, { lsp_format = 'fallback' })
  end
end

conform.setup({
  format_on_save = function(bufnr)
    if ide.enabled then return { bufnr = bufnr, timeout_ms = 1000 } end
  end,
  formatters_by_ft = {
    lua = ide_formatters({ 'stylua' }),
    ['_'] = ide_formatters({}),
  },
})

-- Editor feature: always clean up whitespace, after any IDE formatting.
-- Trim whitespace first so whitespace-only lines at EOF are removed too.
vim.api.nvim_create_autocmd('BufWritePre', {
  group = vim.api.nvim_create_augroup('DotfilesWhitespaceCleanup', { clear = true }),
  callback = function(event)
    if vim.bo[event.buf].buftype ~= '' or not vim.bo[event.buf].modifiable then return end
    conform.format({
      bufnr = event.buf,
      formatters = { 'trim_whitespace', 'trim_newlines' },
      lsp_format = 'never',
      timeout_ms = 1000,
    })
  end,
  desc = 'Trim trailing whitespace and extra trailing newlines',
})
