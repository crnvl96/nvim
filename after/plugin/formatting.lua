local safely = require('safely')
local now, later = safely.now, safely.later

-- Don't auto-wrap comments or add a comment leader after `o`. Done on FileType
-- so filetype plugins can't turn them back on.
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('FormatOptions', { clear = true }),
  desc = "Proper 'formatoptions'",
  callback = function()
    now(function() vim.cmd('setlocal formatoptions-=c formatoptions-=o') end)
  end,
})

vim.g.autoformat = false

local function toggle_autoformat()
  vim.g.autoformat = not vim.g.autoformat
  vim.notify('Autoformat ' .. (vim.g.autoformat and 'enabled' or 'disabled'))
end

vim.keymap.set('n', '<Leader>uf', function() now(toggle_autoformat) end, { desc = 'Toggle autoformat on save' })

vim.o.autoindent = true
vim.o.smartindent = true
vim.o.colorcolumn = '+1'
vim.o.formatoptions = 'rqnl1j'
-- Start of a list item for `gq`/`gw`: a digit, -, + or *, optionally followed
-- by . or ), then at least one space.
vim.o.formatlistpat = [[^\s*[0-9\-\+\*]\+[\.\)]*\s\+]]

-- Health checks: formatters required by specific filetypes. Checked lazily
-- when autoformat actually runs on a matching buffer, at most once per session.
local formatter_checks = {
  stylua = {
    executable = 'stylua',
    filetypes = { 'lua' },
    message = 'Install stylua and restart Neovim. ' .. 'Required for Lua formatting.',
  },
  oxfmt = {
    executable = 'oxfmt',
    filetypes = { 'json', 'jsonc', 'markdown' },
    message = 'Install oxfmt and restart Neovim. ' .. 'Required for JSON/Markdown formatting.',
  },
}

local formatter_checked = {}

local function check_formatters(bufnr)
  local ft = vim.bo[bufnr].filetype
  local ok = true
  for name, spec in pairs(formatter_checks) do
    if not formatter_checked[name] and vim.tbl_contains(spec.filetypes, ft) then
      formatter_checked[name] = true
      if vim.fn.executable(spec.executable) == 0 then
        ok = false
        vim.schedule(
          function()
            vim.notify(
              '[healthcheck] ' .. spec.executable .. ' is not installed.\n' .. '  ' .. spec.message,
              vim.log.levels.ERROR,
              { title = 'Health check failed' }
            )
          end
        )
      end
    end
  end
  return ok
end

later(function()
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
      prettier = { require_cwd = true },
      oxfmt = { require_cwd = true },
    },
    formatters_by_ft = {
      ['_'] = { 'trim_whitespace', 'trim_newlines' },
      go = { name = 'gopls', lsp_format = 'prefer' },
      json = { 'oxfmt' },
      jsonc = { 'oxfmt' },
      markdown = { 'oxfmt' },
      lua = { 'stylua' },
    },
  })
end)
