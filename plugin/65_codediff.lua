-- Saturated teal/rose without neon backgrounds; changed text gets the emphasis.
local function diff_highlights()
  local colors = vim.o.background == 'light'
      and {
        line_insert = '#d9eee5',
        line_delete = '#f3dde3',
        char_insert = '#a9d8c0',
        char_delete = '#e7afbe',
        text = '#393245',
      }
    or {
      line_insert = '#203b35',
      line_delete = '#432837',
      char_insert = '#2e6352',
      char_delete = '#733d55',
      text = '#f1edf7',
    }

  -- Explicit foregrounds keep the stronger character backgrounds readable.
  vim.api.nvim_set_hl(0, 'DotfilesDiffInsert', { bg = colors.char_insert, fg = colors.text, bold = true })
  vim.api.nvim_set_hl(0, 'DotfilesDiffDelete', { bg = colors.char_delete, fg = colors.text, bold = true })
  return {
    line_insert = colors.line_insert,
    line_delete = colors.line_delete,
    char_insert = 'DotfilesDiffInsert',
    char_delete = 'DotfilesDiffDelete',
  }
end

-- require('codediff').setup() also loads the whole diff UI (~10 ms), which the
-- plugin otherwise defers to the first :CodeDiff. Set the same two things it
-- does, the options and the highlights, without that.
local function setup(opts)
  require('codediff.config').setup(opts)
  require('codediff.ui.highlights').setup()
end

-- Commit review: each history entry compares the commit with its parent.
setup({
  highlights = diff_highlights(),
  diff = {
    layout = 'side-by-side',
    -- Fold unchanged code; gc toggles full context in the diff view.
    compact = true,
    compact_context_lines = 3,
    -- Review forward without wrapping back to already-reviewed changes.
    cycle_next_hunk = false,
    cycle_next_file = false,
    cycle_hunks_across_files = true,
  },
  explorer = {
    auto_open_on_cursor = true, -- auto-open diff for file under cursor while moving
    auto_open_debounce_ms = 80, -- debounce window (ms) for the above
  },
  history = {
    position = 'bottom',
    height = 12,
    initial_focus = 'history',
    view_mode = 'list',
    date_format = '%Y-%m-%d',
  },
  keymaps = {
    view = {
      -- Keep CodeDiff under <Leader>d without shadowing MiniFiles' <Leader>e prefix.
      toggle_explorer = '<Leader>de',
      focus_explorer = '<Leader>db',
    },
  },
})

-- The terminal palette can change after startup or when macOS changes appearance.
local group = vim.api.nvim_create_augroup('DotfilesCodeDiffHighlights', { clear = true })
local function refresh_highlights() setup({ highlights = diff_highlights() }) end
vim.api.nvim_create_autocmd('ColorScheme', { group = group, callback = refresh_highlights })
vim.api.nvim_create_autocmd('OptionSet', { group = group, pattern = 'background', callback = refresh_highlights })

vim.keymap.set('n', '<Leader>dh', '<Cmd>CodeDiff history<CR>', { desc = 'Review commit history' })
vim.keymap.set('n', '<Leader>df', '<Cmd>CodeDiff history %<CR>', { desc = 'Review current file history' })
vim.keymap.set('n', '<Leader>dr', function()
  vim.ui.input({ prompt = 'Commit range (e.g. origin/main..HEAD): ' }, function(range)
    if not range or vim.trim(range) == '' then return end
    -- Read a branch's commits in chronological order, each against its own parent.
    vim.cmd.CodeDiff({ 'history', vim.trim(range), '--reverse' })
  end)
end, { desc = 'Review commit range (oldest first)' })
vim.keymap.set('n', '<Leader>dd', '<Cmd>CodeDiff<CR>', { desc = 'Review working tree changes' })
vim.keymap.set('n', '<Leader>ds', '<Cmd>CodeDiff --staged<CR>', { desc = 'Review staged changes' })
