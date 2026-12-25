local M = {}

local level_names = {}
for name, value in pairs(vim.log.levels) do
  level_names[value] = name
end

local level_priority = {
  ERROR = 6,
  WARN = 5,
  INFO = 4,
  DEBUG = 3,
  TRACE = 2,
  OFF = 1,
}

local defaults = {
  durations = {
    ERROR = 5000,
    WARN = 5000,
    INFO = 5000,
    DEBUG = 0,
    TRACE = 0,
    OFF = 0,
  },
  hl_groups = {
    ERROR = 'DiagnosticError',
    WARN = 'DiagnosticWarn',
    INFO = 'DiagnosticInfo',
    DEBUG = 'DiagnosticHint',
    TRACE = 'DiagnosticOk',
    OFF = 'NormalFloat',
  },
  max_width_share = 0.382,
  winblend = 25,
  border = 'single',
  title = ' Notifications ',
}

local config = vim.deepcopy(defaults)
local active = {}
local history = {}
local next_id = 0
local namespace = vim.api.nvim_create_namespace('ConfigNotify')

local cache = {
  buf_id = nil,
  win_id = nil,
  textlock_buf_id = nil,
  safestate_au_id = nil,
}

local function timestamp()
  local seconds, microseconds = vim.uv.gettimeofday()
  return seconds + microseconds * 0.000001
end

local function is_valid_buf(buf_id) return type(buf_id) == 'number' and vim.api.nvim_buf_is_valid(buf_id) end

local function is_loaded_buf(buf_id) return is_valid_buf(buf_id) and vim.api.nvim_buf_is_loaded(buf_id) end

local function is_valid_win(win_id) return type(win_id) == 'number' and vim.api.nvim_win_is_valid(win_id) end

local function is_win_in_current_tab(win_id)
  return vim.api.nvim_win_get_tabpage(win_id) == vim.api.nvim_get_current_tabpage()
end

local function normalize_level(level)
  if type(level) == 'number' and level_names[level] then return level end
  if type(level) == 'string' and vim.log.levels[level] then return vim.log.levels[level] end
  return vim.log.levels.INFO
end

local function sorted_notifications()
  local notifs = vim.tbl_values(active)
  table.sort(notifs, function(a, b)
    local a_priority = level_priority[a.level] or 0
    local b_priority = level_priority[b.level] or 0
    if a_priority == b_priority then return a.ts_update > b.ts_update end
    return a_priority > b_priority
  end)
  return notifs
end

local function is_textlock()
  if not is_loaded_buf(cache.textlock_buf_id) then
    if is_valid_buf(cache.textlock_buf_id) then
      pcall(vim.api.nvim_buf_delete, cache.textlock_buf_id, { force = true })
    end
    cache.textlock_buf_id = vim.api.nvim_create_buf(false, true)
    vim.bo[cache.textlock_buf_id].modifiable = true
  end
  local ok = pcall(vim.api.nvim_buf_set_lines, cache.textlock_buf_id, 0, -1, false, {})
  return not ok
end

local function fit_to_width(text, width)
  if vim.api.nvim_strwidth(text) <= width then return text end
  for chars = vim.fn.strchars(text) - 1, 1, -1 do
    local candidate = vim.fn.strcharpart(text, 0, chars)
    if vim.api.nvim_strwidth(candidate) < width then return candidate .. '…' end
  end
  return width < 1 and '' or '…'
end

local function buffer_create()
  if is_loaded_buf(cache.buf_id) then return cache.buf_id end
  if is_valid_buf(cache.buf_id) then pcall(vim.api.nvim_buf_delete, cache.buf_id, { force = true }) end
  local buf_id = vim.api.nvim_create_buf(false, true)
  vim.bo[buf_id].modifiable = true
  vim.bo[buf_id].filetype = 'notify'
  cache.buf_id = buf_id
  return buf_id
end

local function buffer_refresh(buf_id, notifs)
  vim.api.nvim_buf_clear_namespace(buf_id, namespace, 0, -1)
  vim.api.nvim_buf_set_lines(buf_id, 0, -1, false, {})

  local lines = {}
  local highlights = {}
  for _, notif in ipairs(notifs) do
    local time = vim.fn.strftime('%H:%M:%S', math.floor(notif.ts_update))
    local text = time .. ' │ ' .. notif.msg
    local notif_lines = vim.split(text, '\n', { plain = true })
    for _, line in ipairs(notif_lines) do
      lines[#lines + 1] = line
    end
    highlights[#highlights + 1] = {
      group = notif.hl_group,
      from_line = #lines - #notif_lines + 1,
      to_line = #lines,
    }
  end

  vim.api.nvim_buf_set_lines(buf_id, 0, -1, false, lines)
  for _, highlight in ipairs(highlights) do
    vim.api.nvim_buf_set_extmark(buf_id, namespace, highlight.from_line - 1, 0, {
      end_row = highlight.to_line,
      end_col = 0,
      hl_group = highlight.group,
      hl_eol = true,
      hl_mode = 'combine',
    })
  end
end

local function buffer_dimensions(buf_id)
  local widths = {}
  local width = 1
  for _, line in ipairs(vim.api.nvim_buf_get_lines(buf_id, 0, -1, false)) do
    local line_width = vim.fn.strdisplaywidth(line)
    widths[#widths + 1] = line_width
    width = math.max(width, line_width)
  end

  local max_width = math.max(math.floor(config.max_width_share * vim.o.columns), 1)
  width = math.min(width, max_width)

  local height = 0
  for _, line_width in ipairs(widths) do
    height = height + math.floor(math.max(line_width - 1, 0) / width) + 1
  end

  return math.max(width, 1), math.max(height, 1)
end

local function window_config(buf_id, is_for_open)
  local has_tabline = vim.o.showtabline == 2 or (vim.o.showtabline == 1 and #vim.api.nvim_list_tabpages() > 1)
  local has_statusline = vim.o.laststatus > 0
  local max_height = math.max(vim.o.lines - vim.o.cmdheight - (has_tabline and 1 or 0) - (has_statusline and 1 or 0), 1)
  local max_width = math.max(vim.o.columns, 1)

  local width, height = buffer_dimensions(buf_id)
  local offset = config.border == 'none' and 0 or 2
  width = math.max(math.min(width, max_width - offset), 1)
  height = math.max(math.min(height, max_height - offset), 1)

  local win_config = {
    relative = 'editor',
    style = 'minimal',
    noautocmd = is_for_open,
    zindex = 999,
    anchor = 'NE',
    col = vim.o.columns,
    row = has_tabline and 1 or 0,
    width = width,
    height = height,
    border = config.border,
    focusable = false,
  }
  if config.border ~= 'none' then win_config.title = fit_to_width(config.title, width) end
  return win_config
end

local function window_open(buf_id)
  local ok, win_id = pcall(vim.api.nvim_open_win, buf_id, false, window_config(buf_id, true))
  if not ok then return nil end

  vim.wo[win_id].foldenable = false
  vim.wo[win_id].foldmethod = 'manual'
  vim.wo[win_id].winblend = config.winblend
  vim.wo[win_id].winhighlight = 'NormalFloat:NormalFloat,FloatBorder:FloatBorder,FloatTitle:FloatTitle'
  vim.wo[win_id].wrap = true
  return win_id
end

local function window_close()
  if is_valid_win(cache.win_id) then pcall(vim.api.nvim_win_close, cache.win_id, true) end
  cache.win_id = nil
end

function M.refresh()
  if vim.in_fast_event() then return vim.schedule(M.refresh) end
  if is_textlock() then
    if cache.safestate_au_id then pcall(vim.api.nvim_del_autocmd, cache.safestate_au_id) end
    cache.safestate_au_id = vim.api.nvim_create_autocmd('SafeState', {
      once = true,
      nested = true,
      callback = vim.schedule_wrap(function()
        cache.safestate_au_id = nil
        M.refresh()
      end),
    })
    return
  end
  if type(vim.v.exiting) == 'number' and vim.v.exiting ~= 0 then return window_close() end

  local notifs = sorted_notifications()
  if #notifs == 0 then return window_close() end

  local buf_id = buffer_create()
  buffer_refresh(buf_id, notifs)

  local win_id = cache.win_id
  if not (is_valid_win(win_id) and is_win_in_current_tab(win_id)) then
    window_close()
    win_id = window_open(buf_id)
  else
    local ok = pcall(vim.api.nvim_win_set_config, win_id, window_config(buf_id, false))
    if not ok then
      window_close()
      win_id = window_open(buf_id)
    end
  end
  cache.win_id = win_id

  pcall(vim.cmd, 'redraw')
end

function M.notify(msg, level, opts)
  level = normalize_level(level)
  local level_name = level_names[level] or 'INFO'
  local duration = config.durations[level_name] or 0
  if duration <= 0 then return end

  msg = tostring(msg)
  if type(opts) == 'table' and type(opts.title) == 'string' and opts.title ~= '' then
    msg = opts.title .. '\n' .. msg
  end

  next_id = next_id + 1
  local id = next_id
  local now = timestamp()
  local notif = {
    id = id,
    msg = msg,
    level = level_name,
    hl_group = config.hl_groups[level_name] or 'NormalFloat',
    ts_add = now,
    ts_update = now,
  }
  active[id] = notif
  history[id] = notif
  M.refresh()
  vim.defer_fn(function() M.remove(id) end, duration)
  return id
end

function M.remove(id)
  local notif = active[id]
  if not notif then return end
  notif.ts_remove = timestamp()
  active[id] = nil
  M.refresh()
end

function M.clear()
  local now = timestamp()
  for id, notif in pairs(active) do
    notif.ts_remove = now
    active[id] = nil
  end
  M.refresh()
end

function M.get_all() return vim.deepcopy(history) end

function M.setup(opts)
  config = vim.tbl_deep_extend('force', vim.deepcopy(defaults), opts or {})

  local group = vim.api.nvim_create_augroup('ConfigNotify', { clear = true })
  vim.api.nvim_create_autocmd({ 'TabEnter', 'VimResized' }, {
    group = group,
    callback = function() M.refresh() end,
    desc = 'Refresh notifications',
  })

  vim.notify = vim.schedule_wrap(M.notify)
end

return M
