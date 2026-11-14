-- Session-wide opt-in for language servers and code formatting.
local M = { enabled = false }

local servers = { 'gopls', 'tsc', 'lua_ls', 'rust_analyzer' }

-- Root resolution / initialization can finish after IDE mode was switched off.
-- Detach before on_attach so late clients cannot install LSP buffer defaults.
vim.lsp.config('*', {
  on_init = function(client)
    if M.enabled or not vim.tbl_contains(servers, client.name) then return end
    for bufnr in pairs(client.attached_buffers) do
      vim.lsp.buf_detach_client(bufnr, client.id)
    end
    client:stop(true)
  end,
})

-- These mappings exist only while IDE mode is on. In particular, K, E, and
-- insert-mode <C-k> regain their normal editor behavior when it is off.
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

function M.set_enabled(enabled)
  if M.enabled == enabled then return end
  M.enabled = enabled

  -- Install mappings before starting clients so Neovim does not add its own
  -- buffer-local K mapping, which could survive switching IDE mode off.
  for _, mapping in ipairs(mappings) do
    local mode, lhs, rhs, desc = unpack(mapping)
    if enabled then
      vim.keymap.set(mode, lhs, rhs, { desc = desc })
    else
      vim.keymap.del(mode, lhs)
    end
  end

  -- Applies to existing and future buffers. Disabling also stops the clients;
  -- Neovim cleans up their diagnostics, semantic highlighting, and LSP options.
  vim.lsp.enable(servers, enabled)
  if not enabled then
    -- vim.lsp.enable(false) currently only stops initialized clients.
    for _, client in ipairs(vim.lsp.get_clients({ _uninitialized = true })) do
      if not client.initialized and vim.tbl_contains(servers, client.name) then client:stop(true) end
    end
  end
end

return M
