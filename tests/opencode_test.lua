local root = assert(vim.env.NVIM_CONFIG_ROOT, 'run via tests/run-opencode.sh')
local work = vim.env.FAKE_OPENCODE_WORK or vim.fn.tempname()
vim.fn.mkdir(work, 'p')
vim.cmd('cd ' .. vim.fn.fnameescape(work))

vim.opt.runtimepath:prepend(root)
vim.g.mapleader = ' '

_G.notifications = {}
vim.notify = function(msg, level) table.insert(_G.notifications, { msg = tostring(msg), level = level }) end

vim.cmd('source ' .. vim.fn.fnameescape(root .. '/after/plugin/opencode.lua'))
local ns = assert(vim.api.nvim_get_namespaces()['opencode'], 'opencode namespace missing')

local function reset_notifications() _G.notifications = {} end

local function has_notification(needle)
  for _, n in ipairs(_G.notifications) do
    if n.msg:find(needle, 1, true) then return true end
  end
  return false
end

local function last_notification()
  local n = _G.notifications[#_G.notifications]
  return n and n.msg or ''
end

local function make_buf(lines)
  local buf = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_set_current_buf(buf)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  return buf
end

local function find_buf_map(buf, mode, lhs)
  for _, m in ipairs(vim.api.nvim_buf_get_keymap(buf, mode)) do
    if m.callback and m.lhs == lhs then return m.callback end
  end
end

local function submit_prompt(input)
  local pbuf = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(pbuf, 0, -1, false, { input })
  local cb = find_buf_map(pbuf, 'n', '<CR>') or find_buf_map(pbuf, 'n', '<cr>')
  assert(cb, 'prompt submit mapping not found')
  cb()
end

local function open_vibe_prompt(input)
  local map = vim.fn.maparg(' 9a', 'n', false, true)
  assert(type(map.callback) == 'function', 'vibe mapping not found')
  map.callback()
  submit_prompt(input)
end

local function open_visual_prompt(start_row, end_row)
  assert(vim.api.nvim_get_mode().mode == 'n', 'expected normal mode before visual selection')
  vim.cmd('normal! ' .. start_row .. 'GV' .. (end_row - start_row) .. 'j')
  local map = vim.fn.maparg(' 9v', 'v', false, true)
  assert(type(map.callback) == 'function', 'visual mapping not found')
  map.callback()
end

local function start_visual(start_row, end_row, input)
  open_visual_prompt(start_row, end_row)
  submit_prompt(input)
end

local function wait_done()
  local ok = vim.wait(4000, function() return not vim.g.opencode_working end, 20)
  assert(ok, 'timeout waiting for opencode request')
  vim.wait(60, function() return false end, 10)
end

local function wait_settle()
  vim.wait(120, function() return false end, 10)
end

local function assert_eq(actual, expected, label)
  if not vim.deep_equal(actual, expected) then
    error(label .. ': expected ' .. vim.inspect(expected) .. ', got ' .. vim.inspect(actual), 2)
  end
end

local function extmarks(buf) return vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, { details = true }) end

local tests = {}

tests['visual edit end mark keeps right_gravity=false while status renders'] = function()
  local buf = make_buf({ 'a', 'b', 'c', 'd' })
  reset_notifications()
  start_visual(2, 3, 'replace b and c')

  local marks = extmarks(buf)
  local start_mark, bottom_mark
  for _, m in ipairs(marks) do
    local details = m[4]
    if details and details.virt_lines then
      if details.virt_lines_above then
        start_mark = m
      else
        bottom_mark = m
      end
    end
  end
  assert(start_mark, 'start status extmark was not rendered: ' .. vim.inspect(marks))
  assert(bottom_mark, 'bottom status extmark was not rendered: ' .. vim.inspect(marks))
  assert(start_mark[4].right_gravity == true, 'start mark right_gravity changed')
  assert(bottom_mark[4].right_gravity == false, 'end mark right_gravity reset to true')

  local end_col_before = bottom_mark[3]
  vim.api.nvim_buf_set_text(buf, 2, 1, 2, 1, { 'X' })
  local bottom_after
  for _, m in ipairs(extmarks(buf)) do
    if m[1] == bottom_mark[1] then bottom_after = m end
  end
  assert(bottom_after, 'bottom mark disappeared after edit')
  assert_eq(bottom_after[3], end_col_before, 'end mark shifted when typing at boundary')

  wait_done()
  assert(has_notification('selection changed'), 'selection change should abort: ' .. last_notification())
  assert_eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), { 'a', 'b', 'cX', 'd' }, 'buffer contents')
  assert_eq(#extmarks(buf), 0, 'marks should be cleaned up')
end

tests['closing prompt window directly releases visual range'] = function()
  local buf = make_buf({ 'a', 'b', 'c', 'd' })
  local target_win = vim.api.nvim_get_current_win()
  reset_notifications()

  open_visual_prompt(1, 2)
  local prompt_win = vim.api.nvim_get_current_win()
  assert(prompt_win ~= target_win, 'prompt window did not open')
  vim.api.nvim_win_close(prompt_win, true)
  assert_eq(vim.api.nvim_get_current_win(), target_win, 'focus should return to target window')
  assert_eq(#extmarks(buf), 0, 'marks leaked after direct prompt close')

  reset_notifications()
  open_visual_prompt(2, 3)
  assert(not has_notification('already running'), 'range lock leaked: ' .. last_notification())
  local second_prompt_win = vim.api.nvim_get_current_win()
  assert(second_prompt_win ~= target_win, 'second overlapping prompt did not open')

  local qcb = find_buf_map(vim.api.nvim_get_current_buf(), 'n', 'q')
  assert(qcb, 'prompt cancel mapping not found')
  qcb()
  assert_eq(vim.api.nvim_get_current_win(), target_win, 'focus should return after cancel')
  assert_eq(#extmarks(buf), 0, 'marks leaked after q cancel')
end

tests['missing opencode executable reports error and leaves no spinner'] = function()
  local old_path = vim.env.PATH
  local empty_dir = vim.fn.tempname()
  vim.fn.mkdir(empty_dir, 'p')
  vim.env.PATH = empty_dir
  local ok, err = pcall(function()
    local buf = make_buf({ 'hello world' })
    reset_notifications()
    open_vibe_prompt('hi')
    wait_settle()
    assert(not vim.g.opencode_working, 'spinner stuck after missing opencode (vibe)')
    assert(has_notification('not found in PATH'), 'missing binary not reported (vibe): ' .. last_notification())

    reset_notifications()
    local vbuf = make_buf({ 'a', 'b' })
    start_visual(1, 1, 'replace a')
    wait_settle()
    assert(not vim.g.opencode_working, 'spinner stuck after missing opencode (visual)')
    assert(has_notification('not found in PATH'), 'missing binary not reported (visual): ' .. last_notification())
    assert_eq(#extmarks(vbuf), 0, 'visual marks left after missing binary')
    assert_eq(vim.api.nvim_buf_get_lines(vbuf, 0, -1, false), { 'a', 'b' }, 'visual buffer changed on missing binary')
  end)
  vim.env.PATH = old_path
  assert(ok, tostring(err))
end

tests['visual edit applies replacement'] = function()
  local buf = make_buf({ 'a', 'b', 'c', 'd' })
  reset_notifications()
  start_visual(2, 3, 'replace b and c')
  wait_done()
  assert(has_notification('visual edit applied'), 'edit was not applied: ' .. last_notification())
  assert_eq(
    vim.api.nvim_buf_get_lines(buf, 0, -1, false),
    { 'a', 'REPLACEMENT_A', 'REPLACEMENT_B', 'd' },
    'buffer contents'
  )
  assert_eq(#extmarks(buf), 0, 'marks should be cleaned up after apply')
end

tests['empty agent response aborts without blanking selection'] = function()
  local out_file = work .. '/empty-response.out'
  vim.fn.writefile({}, out_file)
  local old_out = vim.env.FAKE_OPENCODE_OUT_FILE
  vim.env.FAKE_OPENCODE_OUT_FILE = out_file
  local ok, err = pcall(function()
    local buf = make_buf({ 'keep1', 'keep2' })
    reset_notifications()
    start_visual(1, 2, 'replace')
    wait_done()
    assert(has_notification('empty response'), 'empty response was not rejected: ' .. last_notification())
    assert_eq(vim.api.nvim_buf_get_lines(buf, 0, -1, false), { 'keep1', 'keep2' }, 'selection was modified')
  end)
  if old_out == nil then
    vim.env.FAKE_OPENCODE_OUT_FILE = ''
  else
    vim.env.FAKE_OPENCODE_OUT_FILE = old_out
  end
  assert(ok, tostring(err))
end

tests['@file completion accepts paths with spaces'] = function()
  local path = work .. '/space name.txt'
  vim.fn.writefile({ 'x' }, path)
  make_buf({ 'hello' })
  reset_notifications()
  local map = vim.fn.maparg(' 9a', 'n', false, true)
  assert(type(map.callback) == 'function', 'vibe mapping not found')
  map.callback()

  local pbuf = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(pbuf, 0, -1, false, { '@sp' })
  vim.api.nvim_win_set_cursor(0, { 1, 3 })
  vim.cmd('doautocmd <nomodeline> TextChanged')

  local tabcb = find_buf_map(pbuf, 'i', '<Tab>') or find_buf_map(pbuf, 'i', '<tab>')
  assert(tabcb, 'Tab completion mapping not found')
  tabcb()
  assert_eq(vim.api.nvim_buf_get_lines(pbuf, 0, -1, false), { '@space\\ name.txt ' }, 'completion insertion')

  local crcb = find_buf_map(pbuf, 'n', '<CR>') or find_buf_map(pbuf, 'n', '<cr>')
  assert(crcb, 'prompt submit mapping not found')
  crcb()
  wait_done()

  local args = vim.fn.readfile(assert(vim.env.FAKE_OPENCODE_ARGS, 'FAKE_OPENCODE_ARGS missing'))
  assert(vim.tbl_contains(args, path), 'completion path was not passed via --file: ' .. vim.inspect(args))
  assert(buf == buf, 'sanity')
end

local failed = 0
for name, fn in pairs(tests) do
  local ok, err = pcall(fn)
  if ok then
    print('PASS: ' .. name)
  else
    failed = failed + 1
    print('FAIL: ' .. name .. ' -> ' .. tostring(err))
  end
end

if failed > 0 then
  vim.cmd('cquit 1')
else
  vim.cmd('qa!')
end
