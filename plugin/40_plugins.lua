local languages = {
  'lua',
  'vimdoc',
  'markdown',
  'graphql',
  'git_config',
  'git_rebase',
  'gitattributes',
  'gitcommit',
  'gitignore',
  'go',
  'javascript',
  'typescript',
  'tsx',
  'make',
  'bash',
  'zsh',
}

local installed = {}

for _, path in ipairs(vim.api.nvim_get_runtime_file('parser/*', true)) do
  installed[vim.fn.fnamemodify(path, ':t:r')] = true
end

local missing = vim.tbl_filter(function(language) return not installed[language] end, languages)
if #missing > 0 then require('nvim-treesitter').install(missing) end

vim.api.nvim_create_autocmd('FileType', {
  pattern = vim
    .iter(languages)
    :map(
      ---@param language string
      -- LuaLS misreads Iter:map's variadic generics as requiring 2+ returns.
      ---@diagnostic disable-next-line: missing-return-value
      function(language) return vim.treesitter.language.get_filetypes(language) end
    )
    :flatten()
    :totable(),
  callback = function(event) vim.treesitter.start(event.buf) end,
  desc = 'Start tree-sitter',
})

vim.keymap.set('n', 'K', '<Cmd>lua vim.lsp.buf.hover()<CR>', { desc = 'Hover symbol' })
vim.keymap.set('i', '<C-k>', '<Cmd>lua vim.lsp.buf.signature_help()<CR>', { desc = 'Signature help' })
vim.keymap.set({ 'n', 'x' }, '<Leader>la', '<Cmd>lua vim.lsp.buf.code_action()<CR>', { desc = 'Code action' })
vim.keymap.set('n', 'E', '<Cmd>lua vim.diagnostic.open_float()<CR>', { desc = 'Hover diagnostic' })
local diagnostics = "<Cmd>lua MiniExtra.pickers.diagnostic({ scope = 'all' })<CR>"
vim.keymap.set('n', '<Leader>fd', diagnostics, { desc = 'Diagnostics' })
local definitions = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'definition' })<CR>"
vim.keymap.set('n', '<Leader>ld', definitions, { desc = 'LSP definitions' })
local document_symbol = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'document_symbol' })<CR>"
vim.keymap.set('n', '<Leader>ls', document_symbol, { desc = 'LSP document symbols' })
local workspace_symbol = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'workspace_symbol' })<CR>"
vim.keymap.set('n', '<Leader>lS', workspace_symbol, { desc = 'LSP workspace symbols' })
local implementations = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'implementation' })<CR>"
vim.keymap.set('n', '<Leader>li', implementations, { desc = 'LSP implementations' })
local references = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'references' })<CR>"
vim.keymap.set('n', '<Leader>lr', references, { desc = 'LSP references' })
local typedefs = "<Cmd>lua MiniExtra.pickers.lsp({ scope = 'type_definition' })<CR>"
vim.keymap.set('n', '<Leader>lt', typedefs, { desc = 'LSP type definitions' })

local servers = {
  'gopls',
  'tsc',
  'lua_ls',
  'rust_analyzer',
}

vim.lsp.enable(servers)

local conform = require('conform')

conform.setup({
  format_on_save = function(bufnr) return { bufnr = bufnr, timeout_ms = 1000, lsp_format = 'fallback' } end,
  formatters_by_ft = {
    json = { 'oxfmt' },
    jsonc = { 'oxfmt' },
    lua = { 'stylua' },
    ['_'] = { 'trim_whitespace', 'trim_newlines' },
    ['*'] = { 'trim_whitespace', 'trim_newlines' },
  },
})
