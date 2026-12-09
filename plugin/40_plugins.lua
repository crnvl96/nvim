local function later(f) require('mini.misc').safely('later', f) end

local cmp = require('blink.cmp')

later(function()
  cmp.setup({
    keymap = { preset = 'super-tab' },
    sources = {
      default = function() return { 'lsp', 'path' } end,
    },
    completion = {
      menu = {
        draw = {
          -- No icons: show the item kind as text instead of a nerd font icon
          columns = { { 'label', 'label_description', gap = 1 }, { 'kind' } },
        },
      },
    },
    cmdline = {
      enabled = true,
      keymap = { preset = 'inherit' },
      sources = { default = { 'cmdline', 'buffer', 'path' } },
      completion = {
        menu = { auto_show = true },
      },
    },
    fuzzy = { implementation = 'rust' },
  })
end)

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
    :map(function(language) return vim.treesitter.language.get_filetypes(language) end)
    :flatten()
    :totable(),
  callback = function(event) vim.treesitter.start(event.buf) end,
  desc = 'Start tree-sitter',
})

-- stylua: ignore start
local mappings = {
  { 'n', 'K', '<Cmd>lua vim.lsp.buf.hover()<CR>', 'Hover symbol' },
  { 'i', '<C-k>', '<Cmd>lua vim.lsp.buf.signature_help()<CR>', 'Signature help' },
  { {'n', 'x'}, '<Leader>la', '<Cmd>lua vim.lsp.buf.code_action()<CR>', 'Code action' },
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

local servers = {
  'gopls',
  'tsc',
  'lua_ls',
  'rust_analyzer',
  -- 'oxlint',
  -- 'oxfmt',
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

require('gitsigns').setup({
  signs = {
    add = { text = '▒' },
    change = { text = '▒' },
    delete = { text = '▒' },
    topdelete = { text = '▒' },
    changedelete = { text = '▒' },
    untracked = { text = '▒' },
  },
  signs_staged = {
    add = { text = '▒' },
    change = { text = '▒' },
    delete = { text = '▒' },
    topdelete = { text = '▒' },
    changedelete = { text = '▒' },
    untracked = { text = '▒' },
  },
  attach_to_untracked = true,
  on_attach = function(bufnr)
    local gitsigns = require('gitsigns')

    local function goto_next_hunk()
      if vim.wo.diff then
        vim.cmd.normal({ ']c', bang = true })
      else
        gitsigns.nav_hunk('next')
      end
    end

    local function goto_prev_hunk()
      if vim.wo.diff then
        vim.cmd.normal({ '[c', bang = true })
      else
        gitsigns.nav_hunk('prev')
      end
    end

    -- stylua: ignore
    local m = {
      { { 'o', 'x' }, 'ih', gitsigns.select_hunk, 'Select hunk' },
      { 'v',  '<leader>hs', function() gitsigns.stage_hunk({ vim.fn.line('.'), vim.fn.line('v') }) end, 'Stage hunk' },
      { 'v',  '<leader>hr', function() gitsigns.reset_hunk({ vim.fn.line('.'), vim.fn.line('v') }) end, 'Reset hunk' },
      { 'n',          '[c', goto_next_hunk,                                                             'Next hunk'  },
      { 'n',          ']c', goto_prev_hunk,                                                             'Prev hunk'  },
      { 'n',  '<leader>hs', gitsigns.stage_hunk,                                                        'Stage hunk' },
      { 'n',  '<leader>hr', gitsigns.reset_hunk,                                                        'Reset hunk' },
      { 'n',  '<leader>hS', gitsigns.stage_buffer,                                                      'Stage buffer' },
      { 'n',  '<leader>hR', gitsigns.reset_buffer,                                                      'Reset buffer' },
      { 'n',  '<leader>hp', gitsigns.preview_hunk,                                                      'Preview hunk' },
      { 'n',  '<leader>hi', gitsigns.preview_hunk_inline,                                               'Preview hunk inline' },
      { 'n',  '<leader>hb', function() gitsigns.blame_line({ full = true }) end,                        'Blame line' },
      { 'n',  '<leader>hd', gitsigns.diffthis,                                                          'Diff this' },
      { 'n',  '<leader>hD', function() gitsigns.diffthis('~') end,                                      'Diff this against ~' },
      { 'n',  '<leader>hQ', function() gitsigns.setqflist('all') end,                                   'Populate QF list' },
      { 'n',  '<leader>hq', gitsigns.setqflist,                                                         'Populate QF list' },
      { 'n',  '<leader>ub', gitsigns.toggle_current_line_blame,                                         'Toggle line blame' },
      { 'n',  '<leader>uw', gitsigns.toggle_word_diff,                                                  'Toggle word diff' },
    }

    for _, mapping in ipairs(m) do
      local mode, lhs, rhs, desc = unpack(mapping)
      ---@diagnostic disable-next-line: param-type-mismatch, assign-type-mismatch
      vim.keymap.set(mode, lhs, rhs, { desc = desc, buffer = bufnr })
    end
  end,
})
