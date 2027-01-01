local deps = require('deps')
local keygroups = require('keygroups')

local M = {}

local enabled = false
local listeners = {}

local servers = {
  { name = 'gopls', executable = 'gopls', requirement = 'Go LSP and formatting' },
  { name = 'tsc', executable = 'tsc', requirement = 'TypeScript LSP' },
  { name = 'lua_ls', executable = 'lua-language-server', requirement = 'Lua LSP' },
  { name = 'rust_analyzer', executable = 'rust-analyzer', requirement = 'Rust LSP' },
}

local server_names = {}
local server_checks = {}
for _, server in ipairs(servers) do
  server_names[#server_names + 1] = server.name
  server_checks[server.name] = {
    executable = server.executable,
    hint = deps.install_hint(server.executable, server.requirement),
  }
end

local checked = {}

local function check_servers(bufnr)
  if not enabled then return end
  bufnr = bufnr or 0
  if not vim.api.nvim_buf_is_valid(bufnr) then return end
  local ft = vim.bo[bufnr].filetype
  deps.check_specs(checked, server_checks, function(name)
    local config = vim.lsp.config[name]
    if not config then return false end
    local filetypes = config.filetypes
    -- A nil `filetypes` means the config attaches to all filetypes.
    return filetypes == nil or vim.tbl_contains(filetypes, ft)
  end)
end

local function extra_picker(method, opts)
  return function() require('mini.extra').pickers[method](opts) end
end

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
    lhs = keygroups.key('lsp', 'a'),
    rhs = '<Cmd>lua vim.lsp.buf.code_action()<CR>',
    desc = 'Code action',
  },
  {
    mode = 'n',
    lhs = 'E',
    rhs = '<Cmd>lua vim.diagnostic.open_float()<CR>',
    desc = 'Hover diagnostic',
  },
  {
    mode = 'n',
    lhs = keygroups.key('find', 'd'),
    rhs = extra_picker('diagnostic', { scope = 'all' }),
    desc = 'Diagnostics',
  },
  {
    mode = 'n',
    lhs = keygroups.key('lsp', 'd'),
    rhs = extra_picker('lsp', { scope = 'definition' }),
    desc = 'LSP definitions',
  },
  {
    mode = 'n',
    lhs = keygroups.key('lsp', 's'),
    rhs = extra_picker('lsp', { scope = 'document_symbol' }),
    desc = 'LSP document symbols',
  },
  {
    mode = 'n',
    lhs = keygroups.key('lsp', 'S'),
    rhs = extra_picker('lsp', { scope = 'workspace_symbol' }),
    desc = 'LSP workspace symbols',
  },
  {
    mode = 'n',
    lhs = keygroups.key('lsp', 'i'),
    rhs = extra_picker('lsp', { scope = 'implementation' }),
    desc = 'LSP implementations',
  },
  {
    mode = 'n',
    lhs = keygroups.key('lsp', 'r'),
    rhs = extra_picker('lsp', { scope = 'references' }),
    desc = 'LSP references',
  },
  {
    mode = 'n',
    lhs = keygroups.key('lsp', 't'),
    rhs = extra_picker('lsp', { scope = 'type_definition' }),
    desc = 'LSP type definitions',
  },
}

local function set_keymaps()
  for _, map in ipairs(lsp_keymaps) do
    vim.keymap.set(map.mode, map.lhs, map.rhs, { desc = map.desc })
  end
end

local function unset_keymaps()
  for _, map in ipairs(lsp_keymaps) do
    pcall(vim.keymap.del, map.mode, map.lhs)
  end
end

local function clear_diagnostics()
  for name, ns_id in pairs(vim.api.nvim_get_namespaces()) do
    if name:match('^nvim%.lsp%.') then vim.diagnostic.reset(ns_id) end
  end
end

local function notify_listeners()
  for _, listener in ipairs(listeners) do
    listener(enabled)
  end
end

function M.is_enabled() return enabled end

function M.status(bufnr)
  if not enabled then return 'LSP: off' end

  local names = {}
  local seen = {}
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
    if not seen[client.name] then
      seen[client.name] = true
      names[#names + 1] = client.name
    end
  end

  if #names == 0 then return 'LSP: -' end
  table.sort(names)
  return 'LSP: ' .. table.concat(names, ', ')
end

function M.on_change(listener) listeners[#listeners + 1] = listener end

function M.toggle()
  enabled = not enabled
  vim.notify('LSP ' .. (enabled and 'enabled' or 'disabled'))
  if enabled then
    set_keymaps()
  else
    unset_keymaps()
  end
  vim.lsp.enable(server_names, enabled)
  if enabled then
    for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(bufnr) then check_servers(bufnr) end
    end
  else
    clear_diagnostics()
  end
  notify_listeners()
end

function M.setup()
  vim.api.nvim_create_autocmd({ 'FileType', 'BufEnter' }, {
    group = vim.api.nvim_create_augroup('LSPHealthChecks', { clear = true }),
    callback = function(args) check_servers(args.buf) end,
    desc = 'Check LSP server dependencies when matching filetypes activate',
  })
  vim.keymap.set('n', keygroups.key('ui', 'l'), M.toggle, { desc = 'Toggle LSP' })
end

return M
