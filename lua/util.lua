local M = {}

function M.redraw_statusline()
  -- Redraw is best-effort and may fail while Neovim shuts down.
  ---@diagnostic disable-next-line: param-type-mismatch
  vim.schedule(function() pcall(vim.cmd, 'redrawstatus') end)
end

return M
