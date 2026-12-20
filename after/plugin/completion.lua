-- h MiniMisc.safely()
local function later(f) require('mini.misc').safely('later', f) end

vim.o.completeopt = 'menuone,noselect,fuzzy,nosort'
-- Command-line completion: fuzzy popup menu that opens as you type, without
-- inserting anything until an item is picked. Buffers sort by last use.
vim.o.wildoptions = 'pum,fuzzy'
vim.o.wildmode = 'noselect:lastused,full'
vim.o.wildignorecase = true -- 'fuzzy' does not apply to file names
vim.o.pumheight = 15

vim.api.nvim_create_autocmd('CmdlineChanged', {
  group = vim.api.nvim_create_augroup('CmdlineAutocomplete', { clear = true }),
  pattern = { ':', '/', '?' },
  desc = 'Autocomplete the command line',
  callback = function() vim.fn.wildtrigger() end,
})

later(function()
  local completion = require('mini.completion')
  completion.setup({
    lsp_completion = { source_func = 'omnifunc', auto_setup = false },
  })

  vim.lsp.config('*', { capabilities = completion.get_lsp_capabilities() })
  vim.api.nvim_create_autocmd('LspAttach', {
    callback = function(event) vim.bo[event.buf].omnifunc = 'v:lua.MiniCompletion.completefunc_lsp' end,
    desc = 'Use mini.completion for LSP completion',
  })
end)

later(function()
  require('mini.keymap').map_multistep({ 'i', 's' }, '<Tab>', { 'pmenu_next' })
  require('mini.keymap').map_multistep({ 'i', 's' }, '<S-Tab>', { 'pmenu_prev' })
  require('mini.keymap').map_multistep('i', '<CR>', { 'pmenu_accept' })
end)
