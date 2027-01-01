local deps = require('deps')
local keygroups = require('keygroups')
local extra = require('mini.extra')
local pick = require('mini.pick')

local fd_message = deps.install_hint('fd', 'the MiniPick "Find files" picker')
local rg_message = deps.install_hint('ripgrep (rg)', 'MiniPick grep and live grep')

vim.env.RIPGREP_CONFIG_PATH = vim.fn.stdpath('config') .. '/ripgreprc'

-- Must run before the registry overrides below.
pick.setup({ source = { show = pick.default_show } })
extra.setup()

pick.registry.files = function()
  if not deps.check('fd', fd_message) then return end
  return pick.builtin.cli({
    command = { 'fd', '--type=f', '--hidden', '--exclude=.git', '--color=never' },
  }, {
    source = {
      name = 'Files (fd)',
    },
  })
end

vim.keymap.set('n', keygroups.key('find', 'f'), '<Cmd>Pick files<CR>', { desc = 'Find files' })

-- Builtin `grep` plus `<C-o>` (add glob, empty clears) and `<C-e>` (switch
-- regex/plain) like `grep_live`.
pick.registry.grep = function(local_opts)
  if not deps.check('rg', rg_message) then return end
  local_opts = vim.tbl_extend('force', { globs = {}, method = 'regex' }, local_opts or {})
  local_opts.pattern = local_opts.pattern or vim.fn.input('Grep pattern: ')
  if local_opts.pattern == '' then return end

  local rerun = function() pick.registry.grep(local_opts) end
  local add_glob = function()
    local glob = vim.fn.input('Glob pattern (empty clears all): ')
    if glob == '' then
      local_opts.globs = {}
    else
      table.insert(local_opts.globs, glob)
    end
    rerun()
  end
  local switch_method = function()
    local_opts.method = local_opts.method == 'regex' and 'plain' or 'regex'
    rerun()
  end

  local mappings =
    { add_glob = { char = '<C-o>', func = add_glob }, switch_method = { char = '<C-e>', func = switch_method } }
  return pick.builtin.grep(local_opts, { mappings = mappings })
end

vim.keymap.set('n', keygroups.key('find', 'g'), '<Cmd>Pick grep<CR>', { desc = 'Grep' })
vim.keymap.set('n', keygroups.key('find', 's'), function()
  if deps.check('rg', rg_message) then pick.builtin.grep_live() end
end, { desc = 'Live grep' })

vim.keymap.set('n', keygroups.key('find', 'b'), function() pick.builtin.buffers() end, { desc = 'Find buffers' })
vim.keymap.set('n', keygroups.key('find', 'h'), function() pick.builtin.help() end, { desc = 'Find help' })
vim.keymap.set(
  'n',
  keygroups.key('find', 'l'),
  function() extra.pickers.buf_lines({ scope = 'current' }) end,
  { desc = 'Buffer lines' }
)
vim.keymap.set('n', keygroups.key('find', 'o'), function() extra.pickers.oldfiles() end, { desc = 'Old files' })
vim.keymap.set('n', keygroups.key('find', 'k'), function() extra.pickers.keymaps() end, { desc = 'Keymaps' })
vim.keymap.set(
  'n',
  keygroups.key('find', ':'),
  function() extra.pickers.history({ scope = ':' }) end,
  { desc = 'Command history' }
)
