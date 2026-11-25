local servers = { 'gopls', 'tsc', 'lua_ls', 'rust_analyzer' }

-- stylua: ignore start
local mappings = {
  { 'n', 'K', '<Cmd>lua vim.lsp.buf.hover()<CR>', 'Hover symbol' },
  { 'i', '<C-k>', '<Cmd>lua vim.lsp.buf.signature_help()<CR>', 'Signature help' },
  { 'n', 'E', '<Cmd>lua vim.diagnostic.open_float()<CR>', 'Hover diagnostic' },
  { 'n', '<Leader>fd', "<Cmd>lua MiniExtra.pickers.diagnostic({ scope = 'all' })<CR>", 'Diagnostics' },
  { 'n', '<Leader>ld', "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'definition' })<CR>", 'LSP definitions' },
  { 'n', '<Leader>ls', "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'document_symbol' })<CR>", 'LSP document symbols' },
  { 'n', '<Leader>lS', "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'workspace_symbol' })<CR>", 'LSP workspace symbols' },
  { 'n', '<Leader>li', "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'implementation' })<CR>", 'LSP implementations' },
  { 'n', '<Leader>lr', "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'references' })<CR>", 'LSP references' },
  { 'n', '<Leader>lt', "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'type_definition' })<CR>", 'LSP type definitions' },
}
-- stylua: ignore end

for _, mapping in ipairs(mappings) do
  local mode, lhs, rhs, desc = unpack(mapping)
  vim.keymap.set(mode, lhs, rhs, { desc = desc })
end

vim.lsp.enable(servers)
