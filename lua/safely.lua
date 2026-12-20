-- Shared wrappers around MiniMisc.safely(), kept lazy so `mini.misc` is only
-- required when a callback is actually scheduled (mini.nvim may not be on the
-- runtimepath at the time `after/plugin/*.lua` files are sourced).
local M = {}

function M.now(f) require('mini.misc').safely('now', f) end

function M.later(f) require('mini.misc').safely('later', f) end

return M
