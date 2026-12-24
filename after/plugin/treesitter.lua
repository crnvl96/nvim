local safely = require('safely')
local now, later = safely.now, safely.later

later(function()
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
    callback = function(event)
      now(function() vim.treesitter.start(event.buf) end)
    end,
    desc = 'Start tree-sitter',
  })
end)
