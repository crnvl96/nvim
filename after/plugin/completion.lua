local safely = require('safely')
local now, later = safely.now, safely.later

vim.o.completeopt = 'menuone,noselect,fuzzy,nosort'
-- Command-line completion: fuzzy popup menu that opens as you type, without
-- inserting anything until an item is picked. Buffers sort by last use.
vim.o.wildoptions = 'pum,fuzzy'
vim.o.wildmode = 'noselect:lastused,full'
vim.o.wildignorecase = true -- 'fuzzy' does not apply to file names
vim.o.pumheight = 15
vim.keymap.set('c', '<C-a>', '<Home>', { desc = 'Move to start of command line' })
vim.keymap.set('c', '<C-e>', '<End>', { desc = 'Move to end of command line' })
vim.keymap.set('c', '<C-f>', '<Right>', { desc = 'Move forward one character' })
vim.keymap.set('c', '<M-h>', '<C-f>', { desc = 'Open command-line window' })
vim.keymap.set('c', '<C-b>', '<Left>', { desc = 'Move backward one character' })
vim.keymap.set('c', '<M-f>', '<C-Right>', { desc = 'Move forward one word' })
vim.keymap.set('c', '<M-b>', '<C-Left>', { desc = 'Move backward one word' })
vim.keymap.set('c', '<C-u>', '<End><C-u>', { desc = 'Delete entire command line' })
vim.keymap.set('c', '<C-w>', '<C-w>', { desc = 'Delete previous word' })

local function history(key)
  return function() return vim.fn.wildmenumode() == 1 and '<C-e>' .. key or key end
end

vim.keymap.set('c', '<C-p>', history('<S-Up>'), { expr = true, desc = 'Previous command in history' })
vim.keymap.set('c', '<C-n>', history('<S-Down>'), { expr = true, desc = 'Next command in history' })

vim.api.nvim_create_autocmd('CmdlineChanged', {
  group = vim.api.nvim_create_augroup('CmdlineAutocomplete', { clear = true }),
  pattern = { ':', '/', '?' },
  desc = 'Autocomplete the command line',
  callback = function()
    now(function() vim.fn.wildtrigger() end)
  end,
})

later(function()
  local completion = require('mini.completion')
  completion.setup({
    lsp_completion = { source_func = 'omnifunc', auto_setup = false },
  })

  vim.lsp.config('*', { capabilities = completion.get_lsp_capabilities() })
  vim.api.nvim_create_autocmd('LspAttach', {
    callback = function(event)
      now(function() vim.bo[event.buf].omnifunc = 'v:lua.MiniCompletion.completefunc_lsp' end)
    end,
    desc = 'Use mini.completion for LSP completion',
  })
end)

later(function()
  require('mini.keymap').map_multistep({ 'i', 's' }, '<Tab>', { 'pmenu_next' })
  require('mini.keymap').map_multistep({ 'i', 's' }, '<S-Tab>', { 'pmenu_prev' })
  require('mini.keymap').map_multistep('i', '<CR>', { 'pmenu_accept' })
end)
