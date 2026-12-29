local util = require('util')
local opencode = require('opencode')

local ns = vim.api.nvim_create_namespace('opencode')
local active_procs = {}
local active_visual_ranges = {}

local config = {
  model = 'opencode-go/deepseek-v4.1-flash',
  -- `plan` denies edit tools but still allows shell commands; use a custom
  -- shell-denied agent here if requests need a hard filesystem guarantee.
  plan_agent = 'plan',
  visual_agent = 'plan',
  prompt_split = 'horizontal', -- 'vertical' | 'horizontal'
  max_completion_items = 12,
  max_status_lines = 3,
  status_refresh_ms = 80,
}

local message_divider_width = 64

local function message_divider(label)
  local prefix = label and ('── ' .. label .. ' ') or ''
  local fill = math.max(0, message_divider_width - vim.fn.strdisplaywidth(prefix))
  return prefix .. string.rep('─', fill)
end

--- Emit a message wrapped in dividers so outputs are easy to tell apart in :messages.
local function notify(msg, level)
  local body = table.concat({
    '',
    message_divider('opencode'),
    tostring(msg),
    message_divider(nil),
    '',
  }, '\n')
  vim.notify(body, level or vim.log.levels.INFO)
end

--- Collect project files once per prompt session (rg -> fd -> glob fallback).
local function collect_project_files()
  local root = vim.fn.getcwd()
  local cmd = vim.fn.executable('rg') == 1 and { 'rg', '--files', '--hidden', '--glob', '!.git/**' }
    or (vim.fn.executable('fd') == 1 and { 'fd', '--type', 'f', '--exclude', '.git' } or nil)

  if cmd then
    local res = vim.system(cmd, { cwd = root, text = true }):wait()
    if res.code == 0 and res.stdout then return vim.split(res.stdout, '\n', { trimempty = true }) end
  end

  local files = vim.fn.globpath(root, '**/*', false, true)
  local out = {}
  for _, p in ipairs(files) do
    if vim.fn.isdirectory(p) == 0 and not p:find('%.git/', 1, true) then
      table.insert(out, vim.fn.fnamemodify(p, ':.'))
    end
  end
  return out
end

--- Subsequence fuzzy score (higher is better; nil means no match).
local function fuzzy_score(needle, hay)
  if needle == '' then return 0 end
  local n = needle:lower()
  local h = hay:lower()
  local ni, hi = 1, 1
  local score, streak = 0, 0
  while ni <= #n and hi <= #h do
    if n:sub(ni, ni) == h:sub(hi, hi) then
      streak = streak + 1
      score = score + 10 + streak * 4
      ni = ni + 1
    else
      streak = 0
    end
    hi = hi + 1
  end
  return ni > #n and (score - (#h - #n)) or nil
end

--- Detect active `@query` token immediately before the cursor.
local function get_at_query(bufnr, row, col)
  local line = vim.api.nvim_buf_get_lines(bufnr, row, row + 1, false)[1] or ''
  local prefix = line:sub(1, col)
  local start_idx, query = prefix:match('()@([%w%._/%-]*)$')
  if not start_idx then return nil end
  return { start_col = start_idx - 1, end_col = col, query = query }
end

--- Extract `@path/to/file` tokens that exist on disk and pass them as `--file` flags.
--- Backslash escapes (e.g. `\ `) are supported for paths containing whitespace.
local function parse_file_refs(prompt)
  local files, seen = {}, {}
  local i = 1
  while true do
    local at = prompt:find('@', i, true)
    if not at then break end
    local j = at + 1
    local chars = {}
    while j <= #prompt do
      local ch = prompt:sub(j, j)
      if ch == '\\' and j < #prompt then
        j = j + 1
        chars[#chars + 1] = prompt:sub(j, j)
        j = j + 1
      elseif ch:match('[%w%._/%-]') then
        chars[#chars + 1] = ch
        j = j + 1
      else
        break
      end
    end

    local token = table.concat(chars)
    if token ~= '' then
      local path = vim.fn.fnamemodify(token, ':p')
      if vim.fn.filereadable(path) == 1 and not seen[path] then
        seen[path] = true
        table.insert(files, path)
      end
    end
    i = math.max(j, at + 1)
  end
  return files
end

--- Normalize CRLF output from the model so fence stripping and line splitting are safe.
local function normalize_output(text) return (text:gsub('\r\n', '\n'):gsub('\r', '\n')) end

local function strip_fences(text)
  text = normalize_output(text)
  local stripped = text:match('^%s*```[%w_%-]*\n(.-)\n```%s*$')
  return stripped or text
end

local spinner_frames = { '⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏' }

-- Shared activity state consumed by the statusline (see after/plugin/ui.lua).
local status_state = { active = 0, frame = 1 }
local status_timer = vim.uv.new_timer()

vim.g.opencode_working = false
vim.g.opencode_status = ''

local function set_statusline_highlight()
  vim.api.nvim_set_hl(0, 'OpencodeStatusline', { fg = '#1a1a1a', bg = '#7dcfff', bold = true })
end

local function render_statusline()
  local working = status_state.active > 0
  vim.g.opencode_working = working
  vim.g.opencode_status = working and (spinner_frames[status_state.frame] .. ' Coding...') or ''
  util.redraw_statusline()
end

local function adjust_active(delta)
  local was_working = status_state.active > 0
  status_state.active = math.max(0, status_state.active + delta)
  local working = status_state.active > 0

  if working and not was_working then
    set_statusline_highlight()
    status_state.frame = 1
    status_timer:start(config.status_refresh_ms, config.status_refresh_ms, function()
      vim.schedule(function()
        if status_state.active == 0 then
          status_timer:stop()
          return
        end
        status_state.frame = status_state.frame % #spinner_frames + 1
        render_statusline()
      end)
    end)
  elseif not working then
    status_timer:stop()
    status_state.frame = 1
  end

  render_statusline()
end

local function sanitize_status_line(line)
  line = line:gsub('\r', '')
  line = line:gsub('\27%[[%d;?]*[ -/]*[@-~]', '')
  line = line:gsub('\t', '  ')
  line = line:gsub('%c', ' ')
  line = line:gsub('%s+$', '')
  if #line > 120 then line = vim.fn.strcharpart(line, 0, 117) .. '...' end
  return line
end

--- Attach or replace virt_lines on an existing extmark (same id updates in place).
local function set_virtual_lines(bufnr, mark_id, lines, above)
  if not vim.api.nvim_buf_is_valid(bufnr) then return end
  local mark = vim.api.nvim_buf_get_extmark_by_id(bufnr, ns, mark_id, { details = true })
  if #mark == 0 then return end

  local virt_lines = {}
  for _, line in ipairs(lines) do
    if type(line) == 'table' then
      virt_lines[#virt_lines + 1] = { { line[1], line[2] or 'Comment' } }
    else
      virt_lines[#virt_lines + 1] = { { line, 'Comment' } }
    end
  end

  local right_gravity = mark[3] and mark[3].right_gravity
  if right_gravity == nil then right_gravity = true end

  vim.api.nvim_buf_set_extmark(bufnr, ns, mark[1], mark[2], {
    id = mark_id,
    virt_lines = virt_lines,
    virt_lines_above = above or false,
    -- Updating an extmark resets omitted fields to defaults; preserve range gravity.
    right_gravity = right_gravity,
  })
end

--- Spinner + rolling stdout preview rendered above/below a visual selection.
local function create_visual_status(bufnr, top_mark, bottom_mark, title)
  vim.api.nvim_set_hl(0, 'OpencodeImplementing', { fg = '#1a1a1a', bg = '#ff9e64', bold = true })
  local complete_lines = {}
  local partial = ''
  local frame = 1
  local running = false

  local function render()
    if not running then return end
    if not vim.api.nvim_buf_is_valid(bufnr) then
      running = false
      return
    end

    local partial_display = sanitize_status_line(partial)
    local has_partial = partial_display ~= ''
    local max_output = math.max(0, config.max_status_lines - 1)
    local max_complete = has_partial and math.max(0, max_output - 1) or max_output
    local start = math.max(1, #complete_lines - max_complete + 1)

    local spinner = spinner_frames[frame]
    local title_line = spinner .. ' ' .. title
    local highlighted_title = ' ' .. title_line
    local top_lines = { { highlighted_title, 'OpencodeImplementing' } }
    for i = start, #complete_lines do
      top_lines[#top_lines + 1] = '  ' .. complete_lines[i]
    end
    if has_partial and max_output > 0 then top_lines[#top_lines + 1] = '  ' .. partial_display end

    set_virtual_lines(bufnr, top_mark, top_lines, true)
    set_virtual_lines(bufnr, bottom_mark, { { highlighted_title, 'OpencodeImplementing' } }, false)
  end

  local function tick()
    if not running then return end
    frame = frame % #spinner_frames + 1
    render()
    vim.defer_fn(tick, config.status_refresh_ms)
  end

  local status = {}

  function status:start()
    if running then return end
    running = true
    render()
    vim.defer_fn(tick, config.status_refresh_ms)
  end

  function status:stop() running = false end

  function status:feed(data)
    if not data or data == '' then return end
    partial = partial .. data
    while true do
      local nl = partial:find('\n', 1, true)
      if not nl then break end
      local line = sanitize_status_line(partial:sub(1, nl - 1))
      partial = partial:sub(nl + 1)
      if line ~= '' then
        complete_lines[#complete_lines + 1] = line
        local keep = math.max(1, config.max_status_lines - 1)
        while #complete_lines > keep do
          table.remove(complete_lines, 1)
        end
      end
    end
    if #partial > 200 then partial = partial:sub(-200) end
  end

  return status
end

--- Multi-line prompt split with @file fuzzy popup.
--- The prompt lives in a split so code can be navigated while writing.
--- Normal mode: <CR> or :w submits, `q` or <C-c><C-c> cancels.
local function open_prompt(title, on_submit, on_cancel, opts)
  opts = opts or {}
  local split_dir = opts.split or config.prompt_split
  if split_dir ~= 'vertical' and split_dir ~= 'horizontal' then split_dir = 'vertical' end

  local text_width = 88
  local origin_win = vim.api.nvim_get_current_win()

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = 'wipe'
  vim.bo[buf].buftype = 'acwrite'
  vim.bo[buf].filetype = 'markdown'
  vim.bo[buf].swapfile = false
  vim.b[buf].autoformat = true
  vim.bo[buf].textwidth = text_width
  -- This prompt has its own @file completion; suppress mini.completion popups.
  vim.b[buf].minicompletion_disable = true
  vim.api.nvim_buf_set_name(buf, string.format('opencode-prompt-%d', buf))

  if split_dir == 'horizontal' then
    vim.cmd('botright split')
  else
    vim.cmd('botright vsplit')
  end
  local win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(win, buf)

  if split_dir == 'horizontal' then
    vim.api.nvim_win_set_height(win, math.max(5, math.min(18, math.floor(vim.o.lines * 0.20))))
  else
    vim.api.nvim_win_set_width(win, math.max(30, math.min(text_width + 1, math.floor(vim.o.columns * 0.45))))
  end

  local wo = vim.wo[win]
  wo.number = false
  wo.relativenumber = false
  wo.signcolumn = 'no'
  wo.statuscolumn = ''
  wo.foldcolumn = '0'
  wo.wrap = true
  wo.linebreak = true
  wo.spell = false
  wo.list = false
  wo.colorcolumn = ''
  wo.cursorline = true
  wo.winfixwidth = split_dir == 'vertical'
  wo.winfixheight = split_dir == 'horizontal'
  wo.winbar = ' ' .. title .. '  <Esc> normal · <CR>/:w send · q close · @file '

  if opts.initial and opts.initial ~= '' then
    local lines = vim.split(opts.initial, '\n', { plain = true })
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.api.nvim_win_set_cursor(win, { #lines, #lines[#lines] })
  end

  local candidates = collect_project_files()
  local matches = {}
  local selected_idx = 1
  local cmp_buf, cmp_win = nil, nil
  local cmp_hl_mark = nil
  local handled = false

  local function close_cmp()
    if cmp_win and vim.api.nvim_win_is_valid(cmp_win) then vim.api.nvim_win_close(cmp_win, true) end
    if cmp_buf and vim.api.nvim_buf_is_valid(cmp_buf) then vim.api.nvim_buf_delete(cmp_buf, { force = true }) end
    cmp_win, cmp_buf, matches, selected_idx, cmp_hl_mark = nil, nil, {}, 1, nil
  end

  local function focus_origin()
    if origin_win and vim.api.nvim_win_is_valid(origin_win) then pcall(vim.api.nvim_set_current_win, origin_win) end
  end

  local function close_all()
    close_cmp()
    if win and vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
    pcall(vim.cmd, 'stopinsert')
    focus_origin()
  end

  local function run_cancel()
    if not on_cancel then return end
    local ok, err = pcall(on_cancel)
    if not ok then notify('opencode cleanup error: ' .. tostring(err), vim.log.levels.ERROR) end
  end

  local function completion_config(height)
    local pos = vim.fn.win_screenpos(win)
    local win_height = vim.api.nvim_win_get_height(win)
    local win_width = vim.api.nvim_win_get_width(win)
    local row = pos[1] - 1 + win_height
    if row + height + 1 > vim.o.lines then row = math.max(0, pos[1] - 1 - height) end
    return {
      relative = 'editor',
      row = row,
      col = math.max(0, pos[2] - 1),
      width = math.max(20, math.min(win_width, 100)),
      height = height,
      style = 'minimal',
      border = 'single',
      focusable = false,
    }
  end

  local function render_cmp()
    if not win or not vim.api.nvim_win_is_valid(win) then return end
    if not buf or not vim.api.nvim_buf_is_valid(buf) then return end
    local cursor = vim.api.nvim_win_get_cursor(win)
    local ctx = get_at_query(buf, cursor[1] - 1, cursor[2])
    if not ctx then
      close_cmp()
      return
    end

    local scored = {}
    for _, path in ipairs(candidates) do
      local s = fuzzy_score(ctx.query, path)
      if s then table.insert(scored, { path = path, score = s }) end
    end
    table.sort(scored, function(a, b) return a.score > b.score end)

    matches = {}
    for i = 1, math.min(#scored, config.max_completion_items) do
      table.insert(matches, scored[i].path)
    end
    if #matches == 0 then
      close_cmp()
      return
    end
    selected_idx = math.min(selected_idx, #matches)

    if not cmp_buf or not vim.api.nvim_buf_is_valid(cmp_buf) then
      cmp_buf = vim.api.nvim_create_buf(false, true)
      vim.bo[cmp_buf].bufhidden = 'wipe'
      cmp_hl_mark = nil
    end

    local lines = {}
    for i, m in ipairs(matches) do
      lines[i] = (i == selected_idx and '▸ ' or '  ') .. m
    end
    vim.api.nvim_buf_set_lines(cmp_buf, 0, -1, false, lines)

    local cmp_opts = completion_config(#lines)
    if cmp_win and vim.api.nvim_win_is_valid(cmp_win) then
      vim.api.nvim_win_set_config(cmp_win, cmp_opts)
    else
      cmp_win = vim.api.nvim_open_win(cmp_buf, false, cmp_opts)
    end
    if cmp_hl_mark then pcall(vim.api.nvim_buf_del_extmark, cmp_buf, ns, cmp_hl_mark) end
    cmp_hl_mark = vim.api.nvim_buf_set_extmark(cmp_buf, ns, selected_idx - 1, 0, { line_hl_group = 'PmenuSel' })
  end

  local function accept_completion()
    if #matches == 0 then return false end
    if not win or not vim.api.nvim_win_is_valid(win) then return false end
    local cursor = vim.api.nvim_win_get_cursor(win)
    local r, c = cursor[1] - 1, cursor[2]
    local ctx = get_at_query(buf, r, c)
    if not ctx then return false end

    local path = matches[selected_idx]:gsub('([%s\\])', '\\%1')
    local chosen = '@' .. path .. ' '
    vim.api.nvim_buf_set_text(buf, r, ctx.start_col, r, ctx.end_col, { chosen })
    vim.api.nvim_win_set_cursor(win, { r + 1, ctx.start_col + #chosen })
    close_cmp()
    return true
  end

  local function cycle_completion(delta)
    if #matches == 0 then return false end
    selected_idx = ((selected_idx - 1 + delta) % #matches) + 1
    render_cmp()
    return true
  end

  local function cancel()
    if handled then return end
    handled = true
    close_all()
    run_cancel()
  end

  local function submit()
    if handled then return end
    local text = vim.trim(table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n'))
    if text == '' and not opts.allow_empty then
      cancel()
      return
    end
    handled = true
    close_all()
    local ok, err = pcall(on_submit, text)
    if not ok then
      notify('opencode error: ' .. tostring(err), vim.log.levels.ERROR)
      run_cancel()
    end
  end

  vim.api.nvim_create_autocmd({ 'TextChangedI', 'TextChanged', 'CursorMovedI' }, {
    buffer = buf,
    callback = render_cmp,
  })
  vim.api.nvim_create_autocmd('BufWriteCmd', {
    buffer = buf,
    callback = function()
      vim.bo[buf].modified = false
      submit()
    end,
  })
  vim.api.nvim_create_autocmd('BufWipeout', {
    buffer = buf,
    once = true,
    callback = function()
      if handled then return end
      handled = true
      close_cmp()
      pcall(vim.cmd, 'stopinsert')
      focus_origin()
      run_cancel()
    end,
  })

  local map_opts = { buffer = buf, silent = true }

  -- Works like a regular buffer: <Esc>/<C-c> return to Normal mode.
  -- Send with <CR> or :w in Normal mode; close the split with `q` or <C-c><C-c>.
  vim.keymap.set('n', '<CR>', submit, map_opts)
  vim.keymap.set('n', 'q', cancel, map_opts)
  vim.keymap.set('n', '<C-c><C-c>', cancel, map_opts)
  vim.keymap.set('i', '<Tab>', function()
    if accept_completion() then return end
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Tab>', true, false, true), 'n', false)
  end, map_opts)
  vim.keymap.set('i', '<C-n>', function() cycle_completion(1) end, map_opts)
  vim.keymap.set('i', '<C-p>', function() cycle_completion(-1) end, map_opts)

  vim.cmd('startinsert')
end

--- Run `opencode run` asynchronously. `handlers` is either `on_done(stdout)` or a
--- table supporting `on_done(stdout)`, `on_error(err)`, `on_output(chunk)` and `on_finish()`.
local function run_opencode(agent, prompt, attached_files, handlers)
  if type(handlers) == 'function' then handlers = { on_done = handlers } end
  handlers = handlers or {}

  local cmd = { 'opencode', 'run', '--agent', agent, '-m', config.model }
  for _, f in ipairs(attached_files) do
    vim.list_extend(cmd, { '--file', f })
  end
  table.insert(cmd, prompt)

  local stdout_chunks = {}
  local finished = false
  local cancelled = false

  local function report_error(err)
    notify('opencode error: ' .. err, vim.log.levels.ERROR)
    if handlers.on_error then
      local ok, callback_err = pcall(handlers.on_error, err)
      if not ok then notify('opencode callback error: ' .. tostring(callback_err), vim.log.levels.ERROR) end
    end
  end

  local function cleanup()
    if handlers.on_finish then
      local ok, err = pcall(handlers.on_finish)
      if not ok then notify('opencode cleanup error: ' .. tostring(err), vim.log.levels.ERROR) end
    end
  end

  local function finish()
    if finished then return end
    finished = true
    adjust_active(-1)
    cleanup()
  end

  if vim.fn.executable('opencode') ~= 1 then
    finished = true
    report_error("'opencode' executable not found in PATH")
    cleanup()
    return
  end

  notify('opencode (' .. agent .. '): running...', vim.log.levels.INFO)

  adjust_active(1)
  local proc
  local spawn_ok, spawn_err = pcall(function()
    proc = vim.system(
      cmd,
      {
        text = true,
        stdout = vim.schedule_wrap(function(err, data)
          if err or not data or data == '' then return end
          stdout_chunks[#stdout_chunks + 1] = data
          if handlers.on_output then handlers.on_output(data) end
        end),
      },
      vim.schedule_wrap(function(res)
        active_procs[proc] = nil

        if cancelled then
          finish()
          return
        end

        local ok, callback_err = pcall(function()
          if res.code ~= 0 or (res.signal and res.signal ~= 0) then
            local err = res.stderr and res.stderr ~= '' and res.stderr
              or (res.signal and res.signal ~= 0 and ('signal ' .. res.signal) or ('exit code ' .. tostring(res.code)))
            report_error(err)
            return
          end
          if handlers.on_done then handlers.on_done(table.concat(stdout_chunks)) end
        end)

        finish()

        if not ok then notify('opencode callback error: ' .. tostring(callback_err), vim.log.levels.ERROR) end
      end)
    )
  end)

  if not spawn_ok then
    report_error(tostring(spawn_err))
    finish()
    return
  end

  active_procs[proc] = {
    cancel = function()
      cancelled = true
      finish()
    end,
  }
end

local function stop_all()
  local procs = {}
  for proc in pairs(active_procs) do
    procs[#procs + 1] = proc
  end
  for _, proc in ipairs(procs) do
    local req = active_procs[proc]
    active_procs[proc] = nil
    if req and req.cancel then req.cancel() end
    pcall(function() proc:kill(9) end)
  end
  notify('opencode: stopped all active requests', vim.log.levels.WARN)
end

--- True if [start_row, end_row] overlaps an active visual edit on bufnr.
local function has_visual_overlap(bufnr, start_row, end_row)
  local ranges = active_visual_ranges[bufnr]
  if not ranges then return false end
  if not vim.api.nvim_buf_is_valid(bufnr) then
    active_visual_ranges[bufnr] = nil
    return false
  end

  for token, marks in pairs(ranges) do
    local s = vim.api.nvim_buf_get_extmark_by_id(bufnr, ns, marks.start_mark, {})
    local e = vim.api.nvim_buf_get_extmark_by_id(bufnr, ns, marks.end_mark, {})
    if #s == 0 or #e == 0 then
      ranges[token] = nil
    else
      local active_start = math.min(s[1], e[1])
      local active_end = math.max(s[1], e[1])
      if start_row <= active_end and end_row >= active_start then return true end
    end
  end
  if next(ranges) == nil then active_visual_ranges[bufnr] = nil end
  return false
end

--- Buffer lines around a range, clamped to buffer bounds.
local function get_surrounding_context(bufnr, start_row, end_row, margin)
  local line_count = vim.api.nvim_buf_line_count(bufnr)
  local from = math.max(0, start_row - margin)
  local to = math.min(line_count, end_row + 1 + margin)
  return table.concat(vim.api.nvim_buf_get_lines(bufnr, from, to, false), '\n')
end

--- 1. VISUAL: Replace highlighted range in-place using extmarks.
local function visual()
  local mode = vim.fn.mode()
  if mode ~= 'v' and mode ~= 'V' and mode ~= '\22' then
    notify('opencode visual edit requires Visual mode', vim.log.levels.WARN)
    return
  end

  local bufnr = vim.api.nvim_get_current_buf()
  local p1 = vim.fn.getpos('v')
  local p2 = vim.fn.getpos('.')
  local start_row = math.min(p1[2], p2[2]) - 1
  local end_row = math.max(p1[2], p2[2]) - 1

  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'nx', false)

  if has_visual_overlap(bufnr, start_row, end_row) then
    notify('opencode: another visual edit is already running in this range', vim.log.levels.WARN)
    return
  end

  if not vim.bo[bufnr].modifiable then
    notify('opencode: target buffer is not modifiable', vim.log.levels.ERROR)
    return
  end

  local selected = vim.api.nvim_buf_get_lines(bufnr, start_row, end_row + 1, false)
  local end_col = #(selected[#selected] or '')
  local cur_file = vim.api.nvim_buf_get_name(bufnr)
  local surrounding = get_surrounding_context(bufnr, start_row, end_row, 100)

  local start_mark = vim.api.nvim_buf_set_extmark(bufnr, ns, start_row, 0, { right_gravity = true })
  local end_mark = vim.api.nvim_buf_set_extmark(bufnr, ns, end_row, end_col, { right_gravity = false })

  local range_token = {}
  active_visual_ranges[bufnr] = active_visual_ranges[bufnr] or {}
  active_visual_ranges[bufnr][range_token] = { start_mark = start_mark, end_mark = end_mark }

  local function clear_marks()
    local ranges = active_visual_ranges[bufnr]
    if ranges then
      ranges[range_token] = nil
      if next(ranges) == nil then active_visual_ranges[bufnr] = nil end
    end
    pcall(vim.api.nvim_buf_del_extmark, bufnr, ns, start_mark)
    pcall(vim.api.nvim_buf_del_extmark, bufnr, ns, end_mark)
  end

  open_prompt('Visual Edit', function(input)
    local files = parse_file_refs(input)
    if cur_file ~= '' then
      local abs = vim.fn.fnamemodify(cur_file, ':p')
      if vim.fn.filereadable(abs) == 1 and not vim.tbl_contains(files, abs) then table.insert(files, 1, abs) end
    end

    local range_label = start_row == end_row and tostring(start_row + 1)
      or string.format('%d-%d', start_row + 1, end_row + 1)
    local full_prompt = opencode.visual_prompt(input, {
      file = cur_file ~= '' and cur_file or '(unnamed buffer)',
      range = range_label,
      selection = table.concat(selected, '\n'),
      surrounding = surrounding,
    })

    local status = create_visual_status(bufnr, start_mark, end_mark, 'Implementing')
    status:start()

    local ok, run_err = pcall(run_opencode, config.visual_agent, full_prompt, files, {
      on_output = function(data) status:feed(data) end,
      on_done = function(stdout)
        if not vim.api.nvim_buf_is_valid(bufnr) then
          notify('opencode: target buffer no longer valid', vim.log.levels.ERROR)
          return
        end
        local s = vim.api.nvim_buf_get_extmark_by_id(bufnr, ns, start_mark, {})
        local e = vim.api.nvim_buf_get_extmark_by_id(bufnr, ns, end_mark, {})

        if #s == 0 or #e == 0 then
          clear_marks()
          notify('opencode: target buffer or marks no longer valid', vim.log.levels.ERROR)
          return
        end

        local current = s[1] <= e[1] and vim.api.nvim_buf_get_lines(bufnr, s[1], e[1] + 1, false) or nil
        if not current or not vim.deep_equal(current, selected) then
          clear_marks()
          notify('opencode: selection changed while request was running; edit not applied', vim.log.levels.WARN)
          return
        end

        if not vim.bo[bufnr].modifiable then
          clear_marks()
          notify('opencode: target buffer is not modifiable', vim.log.levels.ERROR)
          return
        end

        local cleaned = strip_fences(stdout):gsub('\n$', '')
        if vim.trim(cleaned) == '' then
          clear_marks()
          notify('opencode: empty response; edit not applied', vim.log.levels.WARN)
          return
        end

        clear_marks()
        local replacement = vim.split(cleaned, '\n', { plain = true })
        local set_ok, set_err = pcall(vim.api.nvim_buf_set_lines, bufnr, s[1], e[1] + 1, false, replacement)
        if not set_ok then
          notify('opencode: failed to apply edit: ' .. tostring(set_err), vim.log.levels.ERROR)
          return
        end
        notify('opencode: visual edit applied', vim.log.levels.INFO)
      end,
      on_finish = function()
        status:stop()
        clear_marks()
      end,
    })
    if not ok then
      status:stop()
      clear_marks()
      notify('opencode error: ' .. tostring(run_err), vim.log.levels.ERROR)
    end
  end, clear_marks)
end

--- 2. VIBE: Read-only question/answer through the `plan` agent.
local function vibe()
  local bufnr = vim.api.nvim_get_current_buf()
  local cur_file = vim.api.nvim_buf_get_name(bufnr)
  local line = vim.api.nvim_win_get_cursor(0)[1]

  open_prompt('Vibe (read-only)', function(input)
    local files = parse_file_refs(input)
    local full_prompt = opencode.vibe_prompt(input, cur_file ~= '' and cur_file or '(unnamed buffer)', line)

    run_opencode(config.plan_agent, full_prompt, files, function(stdout)
      local out = vim.trim(stdout)
      if out ~= '' then notify(out, vim.log.levels.INFO) end
    end)
  end)
end

--- 3. SEARCH: Read-only scan via `plan` agent into quickfix.
local function search()
  open_prompt('Search (read-only)', function(input)
    local files = parse_file_refs(input)
    local full_prompt = opencode.search_prompt(input)

    run_opencode(config.plan_agent, full_prompt, files, function(stdout)
      local qf_items = {}
      for line in strip_fences(stdout):gmatch('[^\r\n]+') do
        local cleaned = vim.trim(line)
        local filename, lnum, col, text = cleaned:match('^([^:]+):(%d+):(%d+):%s*(.+)$')
        if filename and lnum then
          table.insert(qf_items, {
            filename = filename,
            lnum = tonumber(lnum),
            col = tonumber(col) or 1,
            text = text,
          })
        end
      end

      if #qf_items == 0 then table.insert(qf_items, { text = vim.trim(strip_fences(stdout)) }) end

      vim.fn.setqflist({}, ' ', { title = 'opencode: ' .. input, items = qf_items })
      vim.cmd('copen')
    end)
  end)
end

local function report_work(saved)
  if saved then
    notify('opencode: checkpoint goal set\n' .. saved, vim.log.levels.INFO)
  else
    notify('opencode: checkpoint goal cleared', vim.log.levels.INFO)
  end
end

--- Set the checkpoint goal directly, or prompt for it when goal is nil.
local function set_work(goal)
  if goal ~= nil then
    report_work(opencode.set_work(goal))
    return
  end
  open_prompt('Checkpoint goal', function(input) report_work(opencode.set_work(input)) end, nil, {
    initial = opencode.get_work() or '',
    allow_empty = true,
  })
end

vim.api.nvim_create_user_command('OpencodeWork', function(args)
  local goal = vim.trim(args.args or '')
  set_work(goal ~= '' and goal or nil)
end, { nargs = '*', force = true, desc = 'Set the opencode checkpoint goal' })

vim.keymap.set('v', '<leader>9v', visual, { desc = 'AI: Visual edit' })
vim.keymap.set('n', '<leader>9a', vibe, { desc = 'AI: Vibe prompt (read-only)' })
vim.keymap.set('n', '<leader>9s', search, { desc = 'AI: Read-only search' })
vim.keymap.set('n', '<leader>9w', function() vim.cmd('OpencodeWork') end, { desc = 'AI: Set checkpoint goal' })
vim.keymap.set('n', '<leader>9x', stop_all, { desc = 'AI: Stop requests' })
