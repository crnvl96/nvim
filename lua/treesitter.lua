local util = require('util')

local M = {}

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

local function notify_failure(message, err)
  local detail = err and (': ' .. tostring(err)) or ''
  vim.schedule(function() vim.notify(message .. detail, vim.log.levels.ERROR) end)
end

local function start(bufnr, language)
  if not vim.api.nvim_buf_is_valid(bufnr) or not vim.api.nvim_buf_is_loaded(bufnr) then return end
  if vim.treesitter.language.get_lang(vim.bo[bufnr].filetype) ~= language then return end
  local ok, err = pcall(vim.treesitter.start, bufnr, language)
  if ok then
    util.redraw_statusline()
  else
    notify_failure(('Failed to start tree-sitter for %s'):format(language), err)
  end
end

local function install(language)
  if installing[language] then return end
  installing[language] = true

  local ok, task = pcall(function() return require('nvim-treesitter').install(language) end)
  if not ok or type(task) ~= 'table' or not task.await then
    installing[language] = nil
    notify_failure(('Failed to install tree-sitter parser for %s'):format(language), not ok and task or nil)
    return
  end

  task:await(function(err, success)
    installing[language] = nil
    if err or not success then
      notify_failure(('Failed to install tree-sitter parser for %s'):format(language), err)
      return
    end
    vim.schedule(function()
      for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
        start(bufnr, language)
      end
    end)
  end)
end

function M.status(bufnr)
  local highlighter = vim.treesitter.highlighter and vim.treesitter.highlighter.active[bufnr]
  if not (highlighter and highlighter.tree) then return 'TS: off' end

  local ok, language = pcall(highlighter.tree.lang, highlighter.tree)
  if ok and type(language) == 'string' and language ~= '' then return 'TS: ' .. language end
  return 'TS: on'
end

function M.setup()
  vim.api.nvim_create_autocmd('FileType', {
    group = vim.api.nvim_create_augroup('TreeSitterSetup', { clear = true }),
    callback = function(event)
      local bufnr = event.buf
      if not vim.api.nvim_buf_is_valid(bufnr) then return end
      local filetype = vim.bo[bufnr].filetype
      if filetype == '' then return end
      local language = vim.treesitter.language.get_lang(filetype)
      if not language or not language_set[language] then return end
      if vim.treesitter.language.add(language) then
        start(bufnr, language)
      else
        install(language)
      end
    end,
    desc = 'Start tree-sitter',
  })
end

return M
