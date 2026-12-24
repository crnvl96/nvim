local safely = require('safely')
local now, later = safely.now, safely.later

later(function()
  local miniclue = require('mini.clue')

  local function build_clues(lsp_enabled)
    local clues = {
      { mode = 'n', keys = '<Leader>e', desc = '+Explorer' },
      { mode = 'n', keys = '<leader>f', desc = '+Find' },
    }
    if lsp_enabled then table.insert(clues, { mode = 'n', keys = '<leader>l', desc = '+Lsp' }) end
    vim.list_extend(clues, {
      { mode = 'n', keys = '<leader>u', desc = '+Ui' },
      { mode = 'n', keys = '<Leader>w', desc = '+Window' },
      miniclue.gen_clues.square_brackets(),
      miniclue.gen_clues.builtin_completion(),
      miniclue.gen_clues.g(),
      miniclue.gen_clues.marks(),
      miniclue.gen_clues.registers(),
      miniclue.gen_clues.windows(),
      miniclue.gen_clues.z(),
    })
    return clues
  end

  miniclue.setup({
    triggers = {
      { mode = { 'n', 'x' }, keys = '<Leader>' },
      { mode = 'n', keys = '[' },
      { mode = 'n', keys = ']' },
      { mode = 'i', keys = '<C-x>' },
      { mode = { 'n', 'x' }, keys = 'g' },
      { mode = { 'n', 'x' }, keys = "'" },
      { mode = { 'n', 'x' }, keys = '`' },
      { mode = { 'n', 'x' }, keys = '"' },
      { mode = { 'i', 'c' }, keys = '<C-r>' },
      { mode = 'n', keys = '<C-w>' },
      { mode = { 'n', 'x' }, keys = 'z' },
    },
    clues = build_clues(vim.g.lsp_enabled),
    window = {
      delay = 500,
      config = {
        width = 'auto',
      },
    },
  })

  vim.api.nvim_create_autocmd('User', {
    group = vim.api.nvim_create_augroup('MiniClueLSP', { clear = true }),
    pattern = 'LspToggle',
    callback = function()
      now(function() miniclue.config.clues = build_clues(vim.g.lsp_enabled) end)
    end,
    desc = 'Update LSP clue with LSP toggle state',
  })
end)
