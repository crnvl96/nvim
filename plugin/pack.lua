vim.api.nvim_create_autocmd('PackChanged', {
  ---@param event vim.api.keyset.create_autocmd.callback_args
  callback = function(event)
    ---@type vim.event.packchanged.data
    local data = event.data

    if data.spec.name == 'nvim-treesitter' and vim.tbl_contains({ 'install', 'update' }, data.kind) then
      -- The hook can run before the plugin is loaded, especially when the
      -- lockfile is synchronized during the first vim.pack call.
      if vim.fn.exists(':TSUpdate') == 0 then vim.cmd.packadd('nvim-treesitter') end
      vim.cmd('TSUpdate')
    end
  end,
  desc = 'Run plugin update hooks',
})

vim.pack.add({
  'https://github.com/nvim-mini/mini.nvim',
  'https://github.com/nvim-treesitter/nvim-treesitter',
  'https://github.com/nvim-treesitter/nvim-treesitter-textobjects',
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/stevearc/conform.nvim',
})
