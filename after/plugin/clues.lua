local keygroups = require('keygroups')
local lsp = require('lsp')
local miniclue = require('mini.clue')

local function build_clues()
  local clues = keygroups.clues(function(group) return group ~= 'lsp' or lsp.is_enabled() end)
  vim.list_extend(clues, {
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
  clues = build_clues(),
  window = {
    delay = 500,
    config = {
      width = 'auto',
    },
  },
})

lsp.on_change(function() miniclue.config.clues = build_clues() end)
