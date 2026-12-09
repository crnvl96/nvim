-- :SeedSupportFiles copies the support configs kept at the root of this repo
-- to where their programs read them.
--
-- Safety model:
--   1. Plan: every source and target is checked and read before anything is
--      written. If any check fails, nothing is touched.
--   2. Stage: each new file is fully written and fsynced to a temp file next
--      to its target. If any staging fails, temps and any folders created for
--      them are removed: nothing is touched.
--   3. Commit: each temp is renamed over its target (atomic on the same
--      filesystem, so a target is either the old file or the new one, never a
--      half-written one). If a rename fails, the targets already replaced are
--      restored from their original contents.
-- Targets whose contents already match are left alone, so running it again
-- changes nothing.

local uv = vim.uv

local repo_root = vim.fs.dirname(vim.fs.dirname(vim.fs.normalize(debug.getinfo(1, 'S').source:sub(2))))

local support_files = {
  { src = 'kitty.conf', dst = '~/.config/kitty/kitty.conf' },
  { src = 'tmux.conf', dst = '~/.config/tmux/tmux.conf' },
}

local function read_file(path)
  local fd, err = uv.fs_open(path, 'r', 438)
  if not fd then return nil, err end
  local stat, stat_err = uv.fs_fstat(fd)
  if not stat then
    uv.fs_close(fd)
    return nil, stat_err
  end
  local data, read_err = uv.fs_read(fd, stat.size, 0)
  uv.fs_close(fd)
  if not data then return nil, read_err end
  if #data ~= stat.size then return nil, 'short read of ' .. path end
  return data
end

-- Writes data to a path that must not exist yet ('wx'), and fsyncs it.
local function write_new_file(path, data, mode)
  local fd, err = uv.fs_open(path, 'wx', mode)
  if not fd then return false, err end
  local ok, write_err = true, nil
  local offset = 0
  while offset < #data do
    local n, e = uv.fs_write(fd, data:sub(offset + 1), offset)
    if not n then
      ok, write_err = false, e
      break
    end
    offset = offset + n
  end
  if ok then
    local synced, sync_err = uv.fs_fsync(fd)
    if not synced then
      ok, write_err = false, sync_err
    end
  end
  if ok then
    -- The umask may have narrowed the mode given to open.
    local chmoded, chmod_err = uv.fs_fchmod(fd, mode)
    if not chmoded then
      ok, write_err = false, chmod_err
    end
  end
  uv.fs_close(fd)
  if not ok then uv.fs_unlink(path) end
  return ok, write_err
end

-- Lists the missing ancestors of dir, outermost first, or errors if one of
-- them exists but is not a directory.
local function missing_dirs(dir)
  local missing = {}
  local current = dir
  while true do
    local stat = uv.fs_stat(current)
    if stat then
      if stat.type ~= 'directory' then return nil, current .. ' exists and is not a directory' end
      break
    end
    table.insert(missing, 1, current)
    local parent = vim.fs.dirname(current)
    if parent == current then break end
    current = parent
  end
  return missing
end

local function tilde(path) return (path:gsub('^' .. vim.pesc(vim.env.HOME), '~')) end

-- Decides what to do for one file without changing anything.
local function plan(entry)
  local item = {
    name = entry.src,
    src = vim.fs.joinpath(repo_root, entry.src),
    dst = vim.fs.normalize(entry.dst),
  }

  local src_stat = uv.fs_stat(item.src)
  if not src_stat or src_stat.type ~= 'file' then
    item.error = 'source ' .. item.src .. ' is missing or not a regular file'
    return item
  end
  local data, err = read_file(item.src)
  if not data then
    item.error = 'cannot read source: ' .. err
    return item
  end
  item.data = data
  item.mode = bit.band(src_stat.mode, 511)

  local dst_stat, lstat_err, lstat_code = uv.fs_lstat(item.dst)
  if not dst_stat then
    if lstat_code ~= 'ENOENT' then
      item.error = 'cannot inspect target: ' .. lstat_err
      return item
    end
    local dirs, dir_err = missing_dirs(vim.fs.dirname(item.dst))
    if not dirs then
      item.error = dir_err
      return item
    end
    item.dirs = dirs
    item.action = 'created'
    return item
  end

  if dst_stat.type == 'link' then
    if uv.fs_realpath(item.dst) == uv.fs_realpath(item.src) then
      item.action = 'unchanged'
      item.note = 'symlinked to this repo'
    else
      item.error = 'target is a symlink to ' .. tostring(uv.fs_readlink(item.dst)) .. '; refusing to replace it'
    end
    return item
  end
  if dst_stat.type ~= 'file' then
    item.error = 'target exists and is a ' .. dst_stat.type .. ', not a regular file'
    return item
  end

  local current, read_err = read_file(item.dst)
  if not current then
    item.error = 'cannot read target: ' .. read_err
    return item
  end
  if current == data then
    item.action = 'unchanged'
    return item
  end
  item.original = current
  item.mode = bit.band(dst_stat.mode, 511) -- keep the target's permissions
  item.dirs = {}
  item.action = 'updated'
  return item
end

local function temp_path(dst)
  local name = string.format('.%s.seed-%d-%d', vim.fs.basename(dst), uv.os_getpid(), uv.hrtime())
  return vim.fs.joinpath(vim.fs.dirname(dst), name)
end

-- Removes temps and folders created during staging. rmdir only removes empty
-- folders, so this cannot delete anything that was there before.
local function unstage(items)
  for _, item in ipairs(items) do
    if item.tmp then uv.fs_unlink(item.tmp) end
    for i = #(item.created_dirs or {}), 1, -1 do
      uv.fs_rmdir(item.created_dirs[i])
    end
  end
end

local function stage(item)
  item.created_dirs = {}
  for _, dir in ipairs(item.dirs) do
    local ok, err, code = uv.fs_mkdir(dir, 493)
    if not ok and code ~= 'EEXIST' then return false, 'cannot create ' .. dir .. ': ' .. err end
    if ok then table.insert(item.created_dirs, dir) end
  end
  local tmp = temp_path(item.dst)
  local ok, err = write_new_file(tmp, item.data, item.mode)
  if not ok then return false, 'cannot write temp file: ' .. err end
  item.tmp = tmp
  return true
end

-- Puts back a target that was already replaced.
local function restore(item)
  if not item.original then return uv.fs_unlink(item.dst) end
  local tmp = temp_path(item.dst)
  local ok, err = write_new_file(tmp, item.original, item.mode)
  if not ok then return nil, err end
  return uv.fs_rename(tmp, item.dst)
end

local function report(items, headline, level, aborted)
  local lines = { headline }
  for _, item in ipairs(items) do
    local detail = item.error or (item.action .. (item.note and (', ' .. item.note) or ''))
    local mark = item.error and 'x' or (item.action == 'unchanged' and '=' or '+')
    if aborted and not item.error and item.action ~= 'unchanged' then
      detail, mark = 'would be ' .. item.action, '-'
    end
    table.insert(lines, string.format('  %s %s -> %s: %s', mark, item.name, tilde(item.dst), detail))
  end
  vim.notify(table.concat(lines, '\n'), level, { title = 'SeedSupportFiles' })
end

local function seed()
  local items = vim.tbl_map(plan, support_files)

  if vim.iter(items):any(function(item) return item.error ~= nil end) then
    return report(items, 'Seeding aborted: nothing was changed.', vim.log.levels.ERROR, true)
  end

  local pending = vim.tbl_filter(function(item) return item.action ~= 'unchanged' end, items)
  if #pending == 0 then return report(items, 'Support files already up to date.', vim.log.levels.INFO) end

  for _, item in ipairs(pending) do
    local ok, err = stage(item)
    if not ok then
      item.error = err
      unstage(pending)
      return report(items, 'Seeding aborted: nothing was changed.', vim.log.levels.ERROR, true)
    end
  end

  for i, item in ipairs(pending) do
    local ok, err = uv.fs_rename(item.tmp, item.dst)
    if not ok then
      item.error = 'cannot replace target: ' .. err
      local restore_failed = {}
      for j = 1, i - 1 do
        local restored, restore_err = restore(pending[j])
        if not restored then
          pending[j].error = 'replaced, and restoring it failed: ' .. restore_err
          table.insert(restore_failed, pending[j].name)
        else
          pending[j].action = 'restored'
        end
      end
      -- Removes the remaining temps, and folders left empty by a restore.
      unstage(pending)
      if #restore_failed > 0 then
        return report(items, 'Seeding failed and could not be fully undone.', vim.log.levels.ERROR)
      end
      return report(items, 'Seeding failed: every change was undone.', vim.log.levels.ERROR)
    end
    item.tmp = nil
  end

  report(items, 'Support files seeded.', vim.log.levels.INFO)
end

vim.api.nvim_create_user_command('SeedSupportFiles', seed, {
  desc = 'Copy kitty.conf and tmux.conf from this repo to ~/.config',
})
