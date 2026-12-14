-- h MiniMisc.safely()
local function later(f) require('mini.misc').safely('later', f) end

later(function()
  local diagnostics = "<Cmd>lua MiniExtra.pickers.diagnostic({ scope = 'all' })<CR>"
  local definitions = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'definition' })<CR>"
  local document_symbol = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'document_symbol' })<CR>"
  local workspace_symbol = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'workspace_symbol' })<CR>"
  local implementations = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'implementation' })<CR>"
  local references = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'references' })<CR>"
  local typedefs = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'type_definition' })<CR>"

  vim.keymap.set('n', 'K', '<Cmd>lua vim.lsp.buf.hover()<CR>', { desc = 'Hover symbol' })
  vim.keymap.set('i', '<C-k>', '<Cmd>lua vim.lsp.buf.signature_help()<CR>', { desc = 'Signature help' })
  vim.keymap.set({ 'n', 'x' }, '<Leader>la', '<Cmd>lua vim.lsp.buf.code_action()<CR>', { desc = 'Code action' })
  vim.keymap.set('n', 'E', '<Cmd>lua vim.diagnostic.open_float()<CR>', { desc = 'Hover diagnostic' })
  vim.keymap.set('n', '<Leader>fd', diagnostics, { desc = 'Diagnostics' })
  vim.keymap.set('n', '<Leader>ld', definitions, { desc = 'LSP definitions' })
  vim.keymap.set('n', '<Leader>ls', document_symbol, { desc = 'LSP document symbols' })
  vim.keymap.set('n', '<Leader>lS', workspace_symbol, { desc = 'LSP workspace symbols' })
  vim.keymap.set('n', '<Leader>li', implementations, { desc = 'LSP implementations' })
  vim.keymap.set('n', '<Leader>lr', references, { desc = 'LSP references' })
  vim.keymap.set('n', '<Leader>lt', typedefs, { desc = 'LSP type definitions' })

  local servers = {
    'gopls',
    'tsc',
    'lua_ls',
    'rust_analyzer',
  }

  vim.lsp.enable(servers)
end)
