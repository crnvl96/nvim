local ns = vim.api.nvim_create_namespace('opencode')
local active_procs = {}

local config = {
  model = 'opencode-go/deepseek-v4.1-flash',
  build_agent = 'build',
  plan_agent = 'plan',
  max_completion_items = 12,
}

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
local function parse_file_refs(prompt)
  local files, seen = {}, {}
  for token in prompt:gmatch('@([%w%._/%-]+)') do
    local path = vim.fn.fnamemodify(token, ':p')
    if vim.fn.filereadable(path) == 1 and not seen[path] then
      seen[path] = true
      table.insert(files, path)
    end
  end
  return files
end

local function strip_fences(text)
  local stripped = text:match('^%s*```[%w_%-]*\n(.-)\n```%s*$')
  return stripped or text
end

--- Floating multi-line prompt with <CR> submit, <C-j> newline, and @file fuzzy popup.
local function open_prompt(title, on_submit, on_cancel)
  local width = math.min(84, math.max(44, math.floor(vim.o.columns * 0.6)))
  local height = 4
  local row = math.max(1, math.floor((vim.o.lines - height) * 0.35))
  local col = math.floor((vim.o.columns - width) / 2)

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = 'wipe'
  vim.bo[buf].filetype = 'markdown'
  -- This prompt has its own @file completion; suppress mini.completion popups.
  vim.b[buf].minicompletion_disable = true

  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor',
    row = row,
    col = col,
    width = width,
    height = height,
    style = 'minimal',
    border = 'rounded',
    title = ' ' .. title .. ' (<CR> send, <C-j> nl, @file) ',
    title_pos = 'left',
  })

  local candidates = collect_project_files()
  local matches = {}
  local selected_idx = 1
  local cmp_buf, cmp_win = nil, nil

  local function close_cmp()
    if cmp_win and vim.api.nvim_win_is_valid(cmp_win) then vim.api.nvim_win_close(cmp_win, true) end
    if cmp_buf and vim.api.nvim_buf_is_valid(cmp_buf) then vim.api.nvim_buf_delete(cmp_buf, { force = true }) end
    cmp_win, cmp_buf, matches, selected_idx = nil, nil, {}, 1
  end

  local function close_all()
    close_cmp()
    if win and vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
  end

  local function render_cmp()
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
    end

    local lines = {}
    for i, m in ipairs(matches) do
      lines[i] = (i == selected_idx and '▸ ' or '  ') .. m
    end
    vim.api.nvim_buf_set_lines(cmp_buf, 0, -1, false, lines)

    local cmp_opts = {
      relative = 'editor',
      row = row + height + 2,
      col = col,
      width = width,
      height = #lines,
      style = 'minimal',
      border = 'rounded',
      focusable = false,
    }
    if cmp_win and vim.api.nvim_win_is_valid(cmp_win) then
      vim.api.nvim_win_set_config(cmp_win, cmp_opts)
    else
      cmp_win = vim.api.nvim_open_win(cmp_buf, false, cmp_opts)
    end
    vim.api.nvim_buf_set_extmark(cmp_buf, ns, selected_idx - 1, 0, { line_hl_group = 'PmenuSel' })
  end

  local function accept_completion()
    if #matches == 0 then return false end
    local cursor = vim.api.nvim_win_get_cursor(win)
    local r, c = cursor[1] - 1, cursor[2]
    local ctx = get_at_query(buf, r, c)
    if not ctx then return false end

    local chosen = '@' .. matches[selected_idx] .. ' '
    vim.api.nvim_buf_set_text(buf, r, ctx.start_col, r, ctx.end_col, { chosen })
    vim.api.nvim_win_set_cursor(win, { r + 1, ctx.start_col + #chosen })
    close_cmp()
    return true
  end

  local function submit()
    local text = vim.trim(table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n'))
    close_all()
    if text == '' then
      if on_cancel then on_cancel() end
      return
    end
    on_submit(text)
  end

  local function cancel()
    close_all()
    if on_cancel then on_cancel() end
  end

  vim.api.nvim_create_autocmd({ 'TextChangedI', 'TextChanged', 'CursorMovedI' }, {
    buffer = buf,
    callback = render_cmp,
  })

  local map_opts = { buffer = buf, silent = true }
  for _, mode in ipairs({ 'i', 'n' }) do
    vim.keymap.set(mode, '<CR>', function()
      if mode == 'i' and cmp_win and vim.api.nvim_win_is_valid(cmp_win) then
        accept_completion()
      else
        submit()
      end
    end, map_opts)
    vim.keymap.set(mode, '<Esc>', cancel, map_opts)
    vim.keymap.set(mode, '<C-c>', cancel, map_opts)
  end

  vim.keymap.set('i', '<C-j>', '<CR>', map_opts)
  vim.keymap.set('i', '<Tab>', function()
    if accept_completion() then return end
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Tab>', true, false, true), 'n', false)
  end, map_opts)
  vim.keymap.set('i', '<C-n>', function()
    if #matches > 0 then
      selected_idx = (selected_idx % #matches) + 1
      render_cmp()
    end
  end, map_opts)
  vim.keymap.set('i', '<C-p>', function()
    if #matches > 0 then
      selected_idx = ((selected_idx - 2) % #matches) + 1
      render_cmp()
    end
  end, map_opts)

  vim.cmd('startinsert')
end

local function run_opencode(agent, prompt, attached_files, on_done)
  local cmd = { 'opencode', 'run', '--agent', agent, '-m', config.model }
  for _, f in ipairs(attached_files) do
    vim.list_extend(cmd, { '--file', f })
  end
  table.insert(cmd, prompt)

  vim.notify('opencode (' .. agent .. '): running...', vim.log.levels.INFO)

  local proc
  proc = vim.system(cmd, { text = true }, function(res)
    vim.schedule(function()
      active_procs[proc] = nil
      if res.code ~= 0 then
        local err = (res.stderr and res.stderr ~= '') and res.stderr or ('exit code ' .. res.code)
        vim.notify('opencode error: ' .. err, vim.log.levels.ERROR)
        return
      end
      on_done(res.stdout or '')
    end)
  end)

  active_procs[proc] = true
end

local function stop_all()
  for proc, _ in pairs(active_procs) do
    pcall(function() proc:kill(9) end)
    active_procs[proc] = nil
  end
  vim.notify('opencode: stopped all active requests', vim.log.levels.WARN)
end

--- 1. VISUAL: Replace highlighted range in-place using extmarks.
local function visual()
  local mode = vim.fn.mode()
  if mode ~= 'v' and mode ~= 'V' and mode ~= '\22' then
    vim.notify('opencode visual edit requires Visual mode', vim.log.levels.WARN)
    return
  end

  local bufnr = vim.api.nvim_get_current_buf()
  local p1 = vim.fn.getpos('v')
  local p2 = vim.fn.getpos('.')
  local start_row = math.min(p1[2], p2[2]) - 1
  local end_row = math.max(p1[2], p2[2]) - 1

  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'nx', false)

  local selected = vim.api.nvim_buf_get_lines(bufnr, start_row, end_row + 1, false)
  local end_col = #(selected[#selected] or '')

  local start_mark = vim.api.nvim_buf_set_extmark(bufnr, ns, start_row, 0, {})
  local end_mark = vim.api.nvim_buf_set_extmark(bufnr, ns, end_row, end_col, {})

  local function clear_marks()
    pcall(vim.api.nvim_buf_del_extmark, bufnr, ns, start_mark)
    pcall(vim.api.nvim_buf_del_extmark, bufnr, ns, end_mark)
  end

  open_prompt('Visual Edit', function(input)
    local files = parse_file_refs(input)
    local cur_file = vim.api.nvim_buf_get_name(bufnr)
    if cur_file ~= '' and vim.fn.filereadable(cur_file) == 1 then table.insert(files, 1, cur_file) end

    local full_prompt = table.concat({
      'Replace ONLY the selected code below according to the instruction.',
      'Output ONLY the raw replacement code with matching indentation. No explanations, no markdown fences.',
      'Instruction: ' .. input,
      'Selected code:\n' .. table.concat(selected, '\n'),
    }, '\n\n')

    run_opencode(config.build_agent, full_prompt, files, function(stdout)
      local s = vim.api.nvim_buf_get_extmark_by_id(bufnr, ns, start_mark, {})
      local e = vim.api.nvim_buf_get_extmark_by_id(bufnr, ns, end_mark, {})
      clear_marks()

      if #s == 0 or #e == 0 then
        vim.notify('opencode: target buffer or marks no longer valid', vim.log.levels.ERROR)
        return
      end

      local replacement = vim.split(strip_fences(stdout):gsub('\n$', ''), '\n', { plain = true })
      vim.api.nvim_buf_set_lines(bufnr, s[1], e[1] + 1, false, replacement)
      vim.notify('opencode: visual edit applied', vim.log.levels.INFO)
    end)
  end, clear_marks)
end

--- 2. VIBE: General-purpose prompt to answer questions or edit files on disk.
local function vibe()
  local bufnr = vim.api.nvim_get_current_buf()
  local cur_file = vim.api.nvim_buf_get_name(bufnr)
  local line = vim.api.nvim_win_get_cursor(0)[1]

  open_prompt('Vibe', function(input)
    local files = parse_file_refs(input)
    local ctx = cur_file ~= '' and string.format('Current buffer: %s (cursor at line %d)\n\n', cur_file, line) or ''

    run_opencode(config.build_agent, ctx .. input, files, function(stdout)
      vim.cmd('checktime')
      local out = vim.trim(stdout)
      if out ~= '' then vim.notify(out, vim.log.levels.INFO) end
    end)
  end)
end

--- 3. SEARCH: Read-only scan via `plan` agent into quickfix.
local function search()
  open_prompt('Search (read-only)', function(input)
    local files = parse_file_refs(input)
    local full_prompt = table.concat({
      'Answer the question or locate relevant code across the repository without modifying any files.',
      'Format EVERY finding on its own line strictly as: relative/path:line:col: explanation',
      'Question: ' .. input,
    }, '\n')

    run_opencode(config.plan_agent, full_prompt, files, function(stdout)
      local qf_items = {}
      for line in stdout:gmatch('[^\r\n]+') do
        local filename, lnum, col, text = line:match('^([^:%s]+):(%d+):(%d+):%s*(.+)$')
        if filename and lnum then
          table.insert(qf_items, {
            filename = filename,
            lnum = tonumber(lnum),
            col = tonumber(col) or 1,
            text = text,
          })
        end
      end

      if #qf_items == 0 then table.insert(qf_items, { text = vim.trim(stdout) }) end

      vim.fn.setqflist({}, ' ', { title = 'opencode: ' .. input, items = qf_items })
      vim.cmd('copen')
    end)
  end)
end

vim.keymap.set('v', '<leader>9v', visual, { desc = 'AI: Visual edit' })
vim.keymap.set('n', '<leader>9a', vibe, { desc = 'AI: Vibe prompt' })
vim.keymap.set('n', '<leader>9s', search, { desc = 'AI: Read-only search' })
vim.keymap.set('n', '<leader>9x', stop_all, { desc = 'AI: Stop requests' })
