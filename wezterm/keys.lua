-- Keybindings, written as a plain declarative list.
--
-- Each entry: { mods, key, action, desc, group }
-- Why this shape: it's terminal-agnostic data. When porting to another client
-- (e.g. Rex), walk this list (or KEYBINDINGS.md) and re-map each `desc`.
--
-- Leader = Ctrl+Space (like tmux prefix). Press it, release, then the key.

local wezterm = require 'wezterm'
local act = wezterm.action

local M = {}

M.leader = { key = 'Space', mods = 'CTRL', timeout_milliseconds = 1000 }

-- Ctrl+hjkl (move) and Alt+hjkl (resize) are owned by the smart-splits WezTerm
-- plugin, applied in wezterm.lua (nvim-aware: forwards to nvim when it's focused).

M.bindings = {
  -- Leader passthrough --------------------------------------------------
  { mods = 'LEADER|CTRL', key = 'Space', action = act.SendKey { key = 'Space', mods = 'CTRL' }, desc = 'Send literal Ctrl+Space', group = 'General' },

  -- Panes ---------------------------------------------------------------
  { mods = 'LEADER', key = '\\', action = act.SplitHorizontal { domain = 'CurrentPaneDomain' }, desc = 'Split right', group = 'Panes' },
  { mods = 'LEADER|SHIFT', key = '|', action = act.SplitHorizontal { domain = 'CurrentPaneDomain' }, desc = 'Split right', group = 'Panes' },
  { mods = 'LEADER', key = '-', action = act.SplitVertical { domain = 'CurrentPaneDomain' }, desc = 'Split down', group = 'Panes' },
  { mods = 'LEADER', key = 'h', action = act.ActivatePaneDirection 'Left', desc = 'Focus pane left', group = 'Panes' },
  { mods = 'LEADER', key = 'j', action = act.ActivatePaneDirection 'Down', desc = 'Focus pane down', group = 'Panes' },
  { mods = 'LEADER', key = 'k', action = act.ActivatePaneDirection 'Up', desc = 'Focus pane up', group = 'Panes' },
  { mods = 'LEADER', key = 'l', action = act.ActivatePaneDirection 'Right', desc = 'Focus pane right', group = 'Panes' },
  { mods = 'LEADER', key = 'r', action = act.ActivateKeyTable { name = 'resize_pane', one_shot = false }, desc = 'Resize mode (hjkl, Esc to exit)', group = 'Panes' },
  { mods = 'LEADER', key = 'z', action = act.TogglePaneZoomState, desc = 'Zoom pane', group = 'Panes' },
  { mods = 'LEADER', key = 'x', action = act.CloseCurrentPane { confirm = true }, desc = 'Close pane', group = 'Panes' },
  { mods = 'LEADER', key = 'q', action = act.PaneSelect, desc = 'Pick pane by label', group = 'Panes' },
  { mods = 'LEADER|SHIFT', key = '{', action = act.PaneSelect { mode = 'SwapWithActive' }, desc = 'Swap pane', group = 'Panes' },
  { mods = 'LEADER', key = '!', action = act.PaneSelect { mode = 'MoveToNewTab' }, desc = 'Break pane into new tab', group = 'Panes' },

  -- Tabs (tmux "windows") ----------------------------------------------
  { mods = 'LEADER', key = 'c', action = act.SpawnTab 'CurrentPaneDomain', desc = 'New tab', group = 'Tabs' },
  { mods = 'LEADER', key = 'n', action = act.ActivateTabRelative(1), desc = 'Next tab', group = 'Tabs' },
  { mods = 'LEADER', key = 'p', action = act.ActivateTabRelative(-1), desc = 'Previous tab', group = 'Tabs' },
  { mods = 'LEADER', key = 'w', action = act.ShowTabNavigator, desc = 'Tab navigator', group = 'Tabs' },
  { mods = 'LEADER|SHIFT', key = '&', action = act.CloseCurrentTab { confirm = true }, desc = 'Close tab', group = 'Tabs' },
  {
    mods = 'LEADER', key = ',', desc = 'Rename tab', group = 'Tabs',
    action = act.PromptInputLine {
      description = 'Tab name:',
      action = wezterm.action_callback(function(win, _, line)
        if line then win:active_tab():set_title(line) end
      end),
    },
  },

  -- Workspaces (tmux "sessions") ---------------------------------------
  { mods = 'LEADER', key = 's', action = act.ShowLauncherArgs { flags = 'FUZZY|WORKSPACES' }, desc = 'Switch workspace', group = 'Workspaces' },
  {
    mods = 'LEADER|SHIFT', key = 'S', desc = 'New workspace', group = 'Workspaces',
    action = act.PromptInputLine {
      description = 'New workspace name:',
      action = wezterm.action_callback(function(win, pane, line)
        if line and line ~= '' then
          win:perform_action(act.SwitchToWorkspace { name = line }, pane)
        end
      end),
    },
  },
  {
    mods = 'LEADER|SHIFT', key = '$', desc = 'Rename workspace', group = 'Workspaces',
    action = act.PromptInputLine {
      description = 'Rename workspace:',
      action = wezterm.action_callback(function(_, _, line)
        if line and line ~= '' then
          wezterm.mux.rename_workspace(wezterm.mux.get_active_workspace(), line)
        end
      end),
    },
  },
  { mods = 'LEADER|SHIFT', key = ')', action = act.SwitchWorkspaceRelative(1), desc = 'Next workspace', group = 'Workspaces' },
  { mods = 'LEADER|SHIFT', key = '(', action = act.SwitchWorkspaceRelative(-1), desc = 'Previous workspace', group = 'Workspaces' },


  -- Copy / scroll -------------------------------------------------------
  { mods = 'LEADER', key = '[', action = act.ActivateCopyMode, desc = 'Copy mode (vim keys)', group = 'Copy & scroll' },
  { mods = 'CTRL|SHIFT', key = 'C', action = act.CopyTo 'Clipboard', desc = 'Copy', group = 'Copy & scroll' },
  { mods = 'CTRL|SHIFT', key = 'V', action = act.PasteFrom 'Clipboard', desc = 'Paste', group = 'Copy & scroll' },
  { mods = 'CTRL|SHIFT', key = 'F', action = act.Search { CaseInSensitiveString = '' }, desc = 'Search scrollback', group = 'Copy & scroll' },
  { mods = 'SHIFT', key = 'PageUp', action = act.ScrollByPage(-1), desc = 'Scroll up', group = 'Copy & scroll' },
  { mods = 'SHIFT', key = 'PageDown', action = act.ScrollByPage(1), desc = 'Scroll down', group = 'Copy & scroll' },

  -- General -------------------------------------------------------------
  { mods = 'CTRL', key = '=', action = act.IncreaseFontSize, desc = 'Font bigger', group = 'General' },
  { mods = 'CTRL', key = '-', action = act.DecreaseFontSize, desc = 'Font smaller', group = 'General' },
  { mods = 'CTRL', key = '0', action = act.ResetFontSize, desc = 'Font reset', group = 'General' },
  { mods = 'CTRL|SHIFT', key = 'P', action = act.ActivateCommandPalette, desc = 'Command palette', group = 'General' },
  { mods = 'LEADER|SHIFT', key = 'R', action = act.ReloadConfiguration, desc = 'Reload config', group = 'General' },
  { mods = 'LEADER', key = '?', action = act.ShowDebugOverlay, desc = 'Debug overlay', group = 'General' },
}

-- Leader + 1..9 -> tab N
for i = 1, 9 do
  table.insert(M.bindings, {
    mods = 'LEADER', key = tostring(i), action = act.ActivateTab(i - 1),
    desc = 'Go to tab ' .. i, group = 'Tabs',
  })
end

M.key_tables = {
  resize_pane = {
    { key = 'h', action = act.AdjustPaneSize { 'Left', 3 } },
    { key = 'j', action = act.AdjustPaneSize { 'Down', 3 } },
    { key = 'k', action = act.AdjustPaneSize { 'Up', 3 } },
    { key = 'l', action = act.AdjustPaneSize { 'Right', 3 } },
    { key = 'Escape', action = 'PopKeyTable' },
    { key = 'Enter', action = 'PopKeyTable' },
    { key = 'q', action = 'PopKeyTable' },
  },
}

-- Strip metadata into the shape wezterm expects.
function M.apply(config)
  config.leader = M.leader
  config.keys = {}
  for _, b in ipairs(M.bindings) do
    table.insert(config.keys, { key = b.key, mods = b.mods, action = b.action })
  end
  -- Keep wezterm's default copy-mode / search-mode tables (vim-style).
  local defaults = wezterm.gui and wezterm.gui.default_key_tables() or {}
  config.key_tables = defaults
  for name, tbl in pairs(M.key_tables) do
    config.key_tables[name] = tbl
  end
end

return M
