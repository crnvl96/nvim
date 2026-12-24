local later = require('safely').later

vim.g.lsp_enabled = false

-- Health checks: LSP servers required by specific language features.
-- Kept close to the LSP config since each server is only needed for its
-- respective language. Non-blocking: shows a notification, Neovim keeps running.
local function check_lsp_server(name, message)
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
    check_lsp_server('gopls', 'Install gopls and restart Neovim. ' .. 'Required for Go LSP and formatting.')
    check_lsp_server('tsc', 'Install tsc and restart Neovim. ' .. 'Required for TypeScript LSP.')
    check_lsp_server(
      'lua-language-server',
      'Install lua-language-server and restart Neovim. ' .. 'Required for Lua LSP.'
    )

    check_lsp_server('rust-analyzer', 'Install rust-analyzer and restart Neovim. ' .. 'Required for Rust LSP.')
  end,
  desc = 'Check LSP server dependencies (gopls, tsc, lua-language-server, rust-analyzer)',
})

later(function()
  local diagnostics = "<Cmd>lua MiniExtra.pickers.diagnostic({ scope = 'all' })<CR>"
  local definitions = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'definition' })<CR>"
  local document_symbol = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'document_symbol' })<CR>"
  local workspace_symbol = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'workspace_symbol' })<CR>"
  local implementations = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'implementation' })<CR>"
  local references = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'references' })<CR>"
  local typedefs = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'type_definition' })<CR>"

  local lsp_keymaps = {
    { mode = 'n', lhs = 'K', rhs = '<Cmd>lua vim.lsp.buf.hover()<CR>', desc = 'Hover symbol' },
    {
      mode = 'i',
      lhs = '<C-k>',
      rhs = '<Cmd>lua vim.lsp.buf.signature_help()<CR>',
      desc = 'Signature help',
    },
    {
      mode = { 'n', 'x' },
      lhs = '<Leader>la',
      rhs = '<Cmd>lua vim.lsp.buf.code_action()<CR>',
      desc = 'Code action',
    },
    { mode = 'n', lhs = 'E', rhs = '<Cmd>lua vim.diagnostic.open_float()<CR>', desc = 'Hover diagnostic' },
    { mode = 'n', lhs = '<Leader>fd', rhs = diagnostics, desc = 'Diagnostics' },
    { mode = 'n', lhs = '<Leader>ld', rhs = definitions, desc = 'LSP definitions' },
    { mode = 'n', lhs = '<Leader>ls', rhs = document_symbol, desc = 'LSP document symbols' },
    { mode = 'n', lhs = '<Leader>lS', rhs = workspace_symbol, desc = 'LSP workspace symbols' },
    { mode = 'n', lhs = '<Leader>li', rhs = implementations, desc = 'LSP implementations' },
    { mode = 'n', lhs = '<Leader>lr', rhs = references, desc = 'LSP references' },
    { mode = 'n', lhs = '<Leader>lt', rhs = typedefs, desc = 'LSP type definitions' },
  }

  local function set_lsp_keymaps()
    for _, map in ipairs(lsp_keymaps) do
      vim.keymap.set(map.mode, map.lhs, map.rhs, { desc = map.desc })
    end
  end

  local function unset_lsp_keymaps()
    for _, map in ipairs(lsp_keymaps) do
      pcall(vim.keymap.del, map.mode, map.lhs)
    end
  end

  local servers = {
    'gopls',
    'tsc',
    'lua_ls',
    'rust_analyzer',
  }

  local function toggle_lsp()
    vim.g.lsp_enabled = not vim.g.lsp_enabled
    if vim.g.lsp_enabled then
      set_lsp_keymaps()
    else
      unset_lsp_keymaps()
    end
    vim.lsp.enable(servers, vim.g.lsp_enabled)
    vim.notify('LSP ' .. (vim.g.lsp_enabled and 'enabled' or 'disabled'))
  end

  vim.keymap.set('n', '<Leader>ul', toggle_lsp, { desc = 'Toggle LSP' })

  if vim.g.lsp_enabled then
    set_lsp_keymaps()
    vim.lsp.enable(servers)
  end
end)
