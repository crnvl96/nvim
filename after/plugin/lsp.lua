local safely = require('safely')
local now, later = safely.now, safely.later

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

-- Lazily check servers whose installation is only relevant when their
-- filetypes activate. Filetypes copied from nvim-lspconfig's lsp/*.lua.
-- Each server is checked at most once per session.
local lsp_health_checks = {
  gopls = {
    executable = 'gopls',
    filetypes = { 'go', 'gomod', 'gowork', 'gotmpl' },
    message = 'Install gopls and restart Neovim. ' .. 'Required for Go LSP and formatting.',
  },
  tsc = {
    executable = 'tsc',
    filetypes = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' },
    message = 'Install tsc and restart Neovim. ' .. 'Required for TypeScript LSP.',
  },
  lua_ls = {
    executable = 'lua-language-server',
    filetypes = { 'lua' },
    message = 'Install lua-language-server and restart Neovim. ' .. 'Required for Lua LSP.',
  },
  rust_analyzer = {
    executable = 'rust-analyzer',
    filetypes = { 'rust' },
    message = 'Install rust-analyzer and restart Neovim. ' .. 'Required for Rust LSP.',
  },
}

local lsp_health_checked = {}

local function check_lsp_servers(bufnr)
  if not vim.g.lsp_enabled then return end
  bufnr = bufnr or 0
  if not vim.api.nvim_buf_is_valid(bufnr) then return end
  local ft = vim.bo[bufnr].filetype
  for name, spec in pairs(lsp_health_checks) do
    if not lsp_health_checked[name] and vim.tbl_contains(spec.filetypes, ft) then
      lsp_health_checked[name] = true
      check_lsp_server(spec.executable, spec.message)
    end
  end
end

vim.api.nvim_create_autocmd({ 'FileType', 'BufEnter' }, {
  group = vim.api.nvim_create_augroup('LSPHealthChecks', { clear = true }),
  callback = function(args)
    now(function() check_lsp_servers(args.buf) end)
  end,
  desc = 'Check LSP server dependencies when matching filetypes activate',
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
    if vim.g.lsp_enabled then
      for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(bufnr) then check_lsp_servers(bufnr) end
      end
    end
    vim.api.nvim_exec_autocmds('User', { pattern = 'LspToggle' })
    vim.notify('LSP ' .. (vim.g.lsp_enabled and 'enabled' or 'disabled'))
  end

  vim.keymap.set('n', '<Leader>ul', function() now(toggle_lsp) end, { desc = 'Toggle LSP' })

  if vim.g.lsp_enabled then
    set_lsp_keymaps()
    vim.lsp.enable(servers)
  end
end)
