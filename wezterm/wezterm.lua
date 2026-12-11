local wezterm = require 'wezterm'
local act = wezterm.action
local keys = require 'keys'

local config = {}

if wezterm.config_builder then
  config = wezterm.config_builder()
end

config.color_scheme = 'Bauhaus'
config.font = wezterm.font('JetBrainsMono Nerd Font')
config.font_size = 16
config.default_cursor_style = 'BlinkingBlock'
config.animation_fps = 60
config.disable_default_key_bindings = true
config.window_close_confirmation = 'NeverPrompt'

config.window_decorations = 'RESIZE'
config.window_padding = {
  left = '1.25cell',
  right = '1.25cell',
  top = '1.5cell',
  bottom = '1.5cell',
}

-- Tabs / panes look ----------------------------------------------------
config.hide_tab_bar_if_only_one_tab = true
config.use_fancy_tab_bar = false
config.tab_bar_at_bottom = true
config.inactive_pane_hsb = { saturation = 0.8, brightness = 0.6 } -- dim unfocused panes

-- Keys -----------------------------------------------------------------
keys.apply(config)

local smart_splits = wezterm.plugin.require 'https://github.com/smart-splits-nvim/backend-wezterm'
smart_splits.apply_to_config(config, {
  direction_keys = { 'h', 'j', 'k', 'l' },
  modifiers = { move = 'CTRL', resize = 'META' },
})

config.set_environment_variables = config.set_environment_variables or {}
config.set_environment_variables.WSLENV = 'WEZTERM_PANE:SMART_SPLITS_WEZTERM'

local LEADER_COLOR = '#ff5f5f'

wezterm.on('update-status', function(window, _)
  local leader = window:leader_is_active()
  local key_table = window:active_key_table()

  -- Status text (visible when tab bar is shown)
  local left = ''
  if leader then
    left = ' LEADER '
  elseif key_table then
    left = ' ' .. key_table:upper() .. ' '
  end
  window:set_left_status(wezterm.format {
    { Background = { Color = LEADER_COLOR } },
    { Foreground = { Color = '#000000' } },
    { Text = left },
  })
  window:set_right_status(wezterm.format {
    { Text = '  ' .. window:active_workspace() .. '  ' .. wezterm.strftime '%H:%M' .. ' ' },
  })
end)

-- Mouse ----------------------------------------------------------------
config.mouse_bindings = {
  {
    event = { Down = { streak = 3, button = 'Left' } },
    action = wezterm.action.SelectTextAtMouseCursor 'SemanticZone',
    mods = 'NONE',
  },
  {
    event = { Down = { streak = 1, button = "Right" } },
    mods = "NONE",
    action = wezterm.action_callback(function(window, pane)
      local has_selection = window:get_selection_text_for_pane(pane) ~= ""
      if has_selection then
        window:perform_action(act.CopyTo("ClipboardAndPrimarySelection"), pane)
        window:perform_action(act.ClearSelection, pane)
      else
        window:perform_action(act({ PasteFrom = "Clipboard" }), pane)
      end
    end),
  },
}

config.default_domain = 'WSL:FedoraLinux-42'

return config
