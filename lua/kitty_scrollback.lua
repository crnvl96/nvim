-- shell_integration   no-cursor
--
-- font_family      Berkeley Mono
-- bold_font        auto
-- italic_font      auto
-- bold_italic_font auto
-- font_size        20.0
--
-- window_padding_width 8
-- scrollbar            never
--
-- cursor_shape        block
-- cursor_blink_interval 0
--
-- tab_bar_edge         top
-- tab_bar_min_tabs     1
--
-- map_timeout 1.0
--
-- enabled_layouts splits:equalize_on_window_close=true
--
-- # --- vim-kitty-navigator: remote control (plugin drives kitty through kitten @) ---
-- # Allows Neovim to focus kitty panes. Takes effect only after a full kitty restart.
-- allow_remote_control yes
-- listen_on unix:@mykitty
--
-- # --- Scrollback. ---
-- map kitty_mod+h show_scrollback
-- scrollback_pager nvim -u NONE -R -M -c 'lua require("kitty_scrollback")(INPUT_LINE_NUMBER, CURSOR_LINE, CURSOR_COLUMN)' -
--
-- # kitty-side bindings for vim-kitty-navigator. The second set unmaps the keys
-- # while Neovim is focused so it receives them; the plugin then forwards the
-- # move to kitty when the active split is at the edge.
-- map ctrl+h neighboring_window left
-- map ctrl+j neighboring_window down
-- map ctrl+k neighboring_window up
-- map ctrl+l neighboring_window right
-- map --when-focus-on var:IS_VIM=true ctrl+h
-- map --when-focus-on var:IS_VIM=true ctrl+j
-- map --when-focus-on var:IS_VIM=true ctrl+k
-- map --when-focus-on var:IS_VIM=true ctrl+l
-- map alt+c       new_window_with_cwd
-- map alt+t       new_tab_with_cwd
-- map alt+v       launch --location=vsplit --cwd=current
-- map alt+s       launch --location=hsplit --cwd=current
-- map alt+x       close_window
-- map alt+1       goto_tab 1
-- map alt+2       goto_tab 2
-- map alt+3       goto_tab 3
-- map alt+4       goto_tab 4
-- map alt+5       goto_tab 5
-- map alt+9       goto_tab 9
-- map alt+0       goto_tab 10
--
-- # --- ef-owl theme (extracted from ef-themes 2.3.0: ef-owl-theme.el) ---
-- # Base palette: bg-main #292c2f, bg-dim #373b3d, bg-alt #40474b,
-- # fg-main #d0d0d0, fg-dim #857f8f, fg-alt #aab9af, cursor #afe6ef,
-- # bg-region #404f66, border #4f5f66, fg-link = cyan-warmer #99bfd0.
-- # ANSI mappings follow the theme's own terminal mappings
-- # (modus-themes `bg-term-*' / `fg-term-*' defaults, since ef-owl does not
-- # override them): black #000000, bright black #595959, white #a6a6a6,
-- # bright white #ffffff; hues use the theme's base/-warmer/-cooler colors.
-- foreground              #d0d0d0
-- background              #292c2f
-- cursor                  #afe6ef
-- cursor_text_color       #292c2f
-- selection_foreground    #d0d0d0
-- selection_background    #404f66
-- url_color               #99bfd0
--
-- color0                  #000000
-- color1                  #d67869
-- color2                  #70bb70
-- color3                  #c09f6f
-- color4                  #80a4e0
-- color5                  #e5a0ea
-- color6                  #8fb8ea
-- color7                  #a6a6a6
-- color8                  #595959
-- color9                  #df885f
-- color10                 #60bd90
-- color11                 #d1a45f
-- color12                 #a0a0ef
-- color13                 #cfa0e8
-- color14                 #7ac0b9
-- color15                 #ffffff
--
-- # Tab bar, per the theme's tab mappings (bg-tab-bar/current/other)
-- active_tab_background   #292c2f
-- active_tab_foreground   #d0d0d0
-- inactive_tab_background #40474b
-- inactive_tab_foreground #857f8f
-- tab_bar_background      #40474b
--
-- active_border_color     #4f5f66
-- inactive_border_color   #4f5f66
-- bell_border_color       #d1a45f

-- Kitty scrollback!
-- Reference: https://gist.github.com/galaxia4Eva/9e91c4f275554b4bd844b6feece16b3d
return function(INPUT_LINE_NUMBER, CURSOR_LINE, CURSOR_COLUMN)
  vim.opt.showmode = false
  vim.opt.laststatus = 0
  vim.opt.ruler = false
  vim.o.clipboard = 'unnamedplus'
  vim.opt.scrollback = INPUT_LINE_NUMBER + CURSOR_LINE

  local term_buf = vim.api.nvim_create_buf(true, false)
  local term_io = vim.api.nvim_open_term(term_buf, {})

  vim.api.nvim_buf_set_keymap(term_buf, 'n', 'q', '<cmd>q<CR>', {})

  local group = vim.api.nvim_create_augroup('mariasolos/kitty_scrollback', {})

  local set_cursor = function()
    vim.api.nvim_feedkeys(tostring(INPUT_LINE_NUMBER) .. [[ggzt]], 'n', true)
    local line = vim.api.nvim_buf_line_count(term_buf)
    if CURSOR_LINE <= line then line = CURSOR_LINE end

    vim.api.nvim_feedkeys(tostring(line - 1) .. [[j]], 'n', true)
    vim.api.nvim_feedkeys([[0]], 'n', true)
    vim.api.nvim_feedkeys(tostring(CURSOR_COLUMN - 1) .. [[l]], 'n', true)
  end

  vim.api.nvim_create_autocmd('ModeChanged', {
    group = group,
    buffer = term_buf,
    callback = function()
      local mode = vim.fn.mode()
      if mode == 't' then
        vim.cmd.stopinsert()
        vim.schedule(set_cursor)
      end
    end,
  })

  vim.api.nvim_create_autocmd('VimEnter', {
    group = group,
    once = true,
    callback = function(args)
      for _, line in ipairs(vim.api.nvim_buf_get_lines(args.buf, 0, -2, false)) do
        vim.api.nvim_chan_send(term_io, line)
        vim.api.nvim_chan_send(term_io, '\r\n')
      end
      for _, line in ipairs(vim.api.nvim_buf_get_lines(args.buf, -2, -1, false)) do
        vim.api.nvim_chan_send(term_io, line)
      end

      vim.api.nvim_win_set_buf(vim.fn.win_getid(), term_buf)
      vim.api.nvim_buf_delete(args.buf, { force = true })
      vim.schedule(set_cursor)
    end,
  })
end
