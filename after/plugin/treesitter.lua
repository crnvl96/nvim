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

local language_set = {}
for _, language in ipairs(languages) do
  language_set[language] = true
end

local installing = {}

local function start_treesitter(bufnr, language)
  if not vim.api.nvim_buf_is_valid(bufnr) or not vim.api.nvim_buf_is_loaded(bufnr) then return end
  if vim.treesitter.language.get_lang(vim.bo[bufnr].filetype) ~= language then return end
  if pcall(vim.treesitter.start, bufnr, language) then vim.schedule(function() pcall(vim.cmd, 'redrawstatus') end) end
end

local function install_parser(language)
  if installing[language] then return end
  installing[language] = true

  local ok, task = pcall(require('nvim-treesitter').install, language)
  if not ok or type(task) ~= 'table' or not task.await then
    installing[language] = nil
    return
  end

  task:await(function(err, success)
    installing[language] = nil
    if err or not success then return end
    vim.schedule(function()
      for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
        start_treesitter(bufnr, language)
      end
    end)
  end)
end

vim.api.nvim_create_autocmd('FileType', {
  callback = function(event)
    local bufnr = event.buf
    if not vim.api.nvim_buf_is_valid(bufnr) then return end
    local filetype = vim.bo[bufnr].filetype
    if filetype == '' then return end
    local language = vim.treesitter.language.get_lang(filetype)
    if not language or not language_set[language] then return end
    if vim.treesitter.language.add(language) then
      start_treesitter(bufnr, language)
    else
      install_parser(language)
    end
  end,
  desc = 'Start tree-sitter',
})
