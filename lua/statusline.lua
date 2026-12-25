local M = {}

local modes = {
  n = { 'NORMAL', 'Cursor' },
  i = { 'INSERT', 'DiffChange' },
  v = { 'VISUAL', 'DiffAdd' },
  V = { 'V-LINE', 'DiffAdd' },
  [string.char(22)] = { 'V-BLOCK', 'DiffAdd' },
  s = { 'SELECT', 'DiffAdd' },
  S = { 'S-LINE', 'DiffAdd' },
  [string.char(19)] = { 'S-BLOCK', 'DiffAdd' },
  R = { 'REPLACE', 'DiffDelete' },
  c = { 'COMMAND', 'DiffText' },
  r = { 'PROMPT', 'IncSearch' },
  ['!'] = { 'SHELL', 'IncSearch' },
  t = { 'TERMINAL', 'IncSearch' },
}

local function mode_info()
  local info = modes[vim.fn.mode()]
  if not info then return 'UNKNOWN', 'StatusLine' end
  return info[1], info[2]
end

local function lsp_section(buf_id)
  if vim.g.lsp_enabled ~= true then return 'LSP: off' end

  local names = {}
  local seen = {}
  local ok, clients = pcall(vim.lsp.get_clients, { bufnr = buf_id })
  if ok then
    for _, client in ipairs(clients) do
      if not seen[client.name] then
        seen[client.name] = true
        names[#names + 1] = client.name
      end
    end
  end

  if #names == 0 then return 'LSP: -' end
  table.sort(names)
  return 'LSP: ' .. table.concat(names, ', ')
end

local function treesitter_section(buf_id)
  local highlighter = vim.treesitter.highlighter and vim.treesitter.highlighter.active[buf_id]
  if not (highlighter and highlighter.tree) then return 'TS: off' end

  local ok, language = pcall(highlighter.tree.lang, highlighter.tree)
  if ok and type(language) == 'string' and language ~= '' then return 'TS: ' .. language end
  return 'TS: on'
end

local function section(highlights, hl_group, text)
  if text == nil or text == '' then return end
  highlights[#highlights + 1] = string.format('%%#%s# %s ', hl_group, text)
end

function M.render()
  local win_id = vim.g.statusline_winid
  if type(win_id) ~= 'number' or win_id == 0 or not vim.api.nvim_win_is_valid(win_id) then
    win_id = vim.api.nvim_get_current_win()
  end

  local is_active = win_id == vim.api.nvim_get_current_win() or vim.o.laststatus == 3
  if not is_active then return '%#StatusLineNC# %f %=' end

  local buf_id = vim.api.nvim_win_get_buf(win_id)
  local mode, mode_hl = mode_info()
  local highlights = {}

  section(highlights, mode_hl, mode)
  section(highlights, 'StatusLine', lsp_section(buf_id))
  section(highlights, 'StatusLine', treesitter_section(buf_id))
  highlights[#highlights + 1] = '%<'
  section(highlights, 'StatusLine', '%f%m%r')
  highlights[#highlights + 1] = '%='
  section(highlights, 'StatusLine', vim.bo[buf_id].filetype)
  section(highlights, 'StatusLine', '%l:%v')

  return table.concat(highlights)
end

function M.setup()
  vim.o.showcmd = false

  local group = vim.api.nvim_create_augroup('ConfigStatusline', { clear = true })

  local redraw_status = vim.schedule_wrap(function() pcall(vim.cmd, 'redrawstatus') end)
  vim.api.nvim_create_autocmd({ 'LspAttach', 'LspDetach' }, {
    group = group,
    callback = redraw_status,
    desc = 'Refresh statusline on LSP changes',
  })
  vim.api.nvim_create_autocmd('User', {
    group = group,
    pattern = 'LspToggle',
    callback = redraw_status,
    desc = 'Refresh statusline on LSP toggle',
  })

  vim.go.statusline = [[%!v:lua.require'statusline'.render()]]
end

return M
