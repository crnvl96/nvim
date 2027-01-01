-- Don't auto-wrap comments or add a comment leader after `o`. Done on FileType
-- so filetype plugins can't turn them back on.
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('FormatOptions', { clear = true }),
  desc = "Proper 'formatoptions'",
  callback = function() vim.cmd('setlocal formatoptions-=c formatoptions-=o') end,
})

vim.g.autoformat = false

local deps = require('deps')
local keygroups = require('keygroups')

vim.keymap.set('n', keygroups.key('ui', 'f'), function()
  vim.g.autoformat = not vim.g.autoformat
  vim.notify('Autoformat ' .. (vim.g.autoformat and 'enabled' or 'disabled'))
end, {
  desc = 'Toggle autoformat on save',
})

vim.o.autoindent = true
vim.o.smartindent = true
vim.o.colorcolumn = '+1'
vim.o.formatoptions = 'rqnl1j'
-- Start of a list item for `gq`/`gw`: a digit, -, + or *, optionally followed
-- by . or ), then at least one space.
vim.o.formatlistpat = [[^\s*[0-9\-\+\*]\+[\.\)]*\s\+]]

local formatter_specs = {
  { name = 'stylua', executable = 'stylua', filetypes = { 'lua' }, requirement = 'Lua formatting' },
  {
    name = 'oxfmt',
    executable = 'oxfmt',
    filetypes = { 'json', 'jsonc', 'markdown' },
    requirement = 'JSON/Markdown formatting',
  },
}

local formatter_checks = {}
local formatters_by_ft = {
  ['_'] = { 'trim_whitespace', 'trim_newlines' },
  go = { name = 'gopls', lsp_format = 'prefer' },
}
for _, formatter in ipairs(formatter_specs) do
  formatter_checks[formatter.name] = {
    executable = formatter.executable,
    filetypes = formatter.filetypes,
    hint = deps.install_hint(formatter.executable, formatter.requirement),
  }
  for _, filetype in ipairs(formatter.filetypes) do
    formatters_by_ft[filetype] = formatters_by_ft[filetype] or {}
    table.insert(formatters_by_ft[filetype], formatter.name)
  end
end

local checked = {}

local function check_formatters(bufnr)
  local ft = vim.bo[bufnr].filetype
  return deps.check_specs(checked, formatter_checks, function(_, spec) return vim.tbl_contains(spec.filetypes, ft) end)
end

local conform = require('conform')

conform.setup({
  format_on_save = function(bufnr)
    if not vim.g.autoformat then return nil end
    if not check_formatters(bufnr) then return nil end
    return { bufnr = bufnr, timeout_ms = 1000, lsp_format = 'fallback' }
  end,
  notify_on_error = false,
  notify_no_formatters = false,
  formatters = {
    oxfmt = { require_cwd = true },
  },
  formatters_by_ft = formatters_by_ft,
})
