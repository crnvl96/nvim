local keygroups = require('keygroups')

local close_group = vim.api.nvim_create_augroup('QuickfixList', { clear = true })

local function close_list()
  local info = vim.fn.getwininfo(vim.api.nvim_get_current_win())[1]
  if info and info.loclist == 1 then
    vim.cmd('lclose')
  else
    vim.cmd('cclose')
  end
end

local function toggle_quickfix()
  if vim.fn.getqflist({ winid = 0 }).winid ~= 0 then
    vim.cmd('cclose')
    return
  end

  local height = math.max(6, math.min(16, #vim.fn.getqflist() + 1))
  vim.cmd('botright copen ' .. height)
end

vim.keymap.set('n', keygroups.key('ui', 'x'), toggle_quickfix, { desc = 'Toggle quickfix list' })

vim.api.nvim_create_autocmd('filetype', {
  group = close_group,
  pattern = 'qf',
  callback = function(args)
    local win = vim.api.nvim_get_current_win()
    local wo = vim.wo[win]

    wo.cursorline = true
    wo.number = false
    wo.relativenumber = false
    wo.signcolumn = 'no'
    wo.statuscolumn = ' '
    wo.foldcolumn = '0'
    wo.foldenable = false
    wo.wrap = false
    wo.linebreak = false
    wo.list = false
    wo.spell = false
    wo.colorcolumn = ''
    wo.winfixheight = true
    wo.winhighlight = 'normal:normalfloat,quickfixline:visual,cursorline:visual'

    vim.keymap.set('n', 'q', close_list, {
      buffer = args.buf,
      silent = true,
      nowait = true,
      desc = 'close quickfix list',
    })
  end,
})
