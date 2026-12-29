-- =============================================================================
--  Wezterm terminal emulator configuration
-- =============================================================================

local wezterm = require("wezterm")
local config = wezterm.config_builder()

-- ─── Updates ────────────────────────────────────────────────────────────────

config.check_for_updates = true
config.check_for_updates_interval_seconds = 86400

-- Installs wezterm@nightly updates automatically via Homebrew, at most once a week.
-- Runs detached from within WezTerm: no login item, no launch agent, no
-- blocking. New version takes effect the next time WezTerm is relaunched.
-- Activity log: ~/.cache/wezterm-upgrade.log

local BREW = "/opt/homebrew/bin/brew"
local STAMP = wezterm.home_dir .. "/.cache/wezterm-last-upgrade"
local LOG = wezterm.home_dir .. "/.cache/wezterm-upgrade.log"

local function outdated_stamp()
	local f = io.open(STAMP, "r")
	if not f then
		return true
	end
	local last = tonumber(f:read("l")) or 0
	f:close()
	return os.time() - last > 7 * 24 * 60 * 60
end

local function run_silent_update()
	os.execute(string.format(
		"(mkdir -p %q; "
			.. "if out=$(%s outdated --cask --quiet --greedy-latest); then "
			.. "if echo \"$out\" | grep -q '^wezterm@nightly'; then %s upgrade --cask wezterm@nightly --greedy-latest; fi; "
			.. "date +%%s > %q; fi) >> %q 2>&1 &",
		wezterm.home_dir .. "/.cache",
		BREW,
		BREW,
		STAMP,
		LOG
	))
end

if not wezterm.GLOBAL.wezterm_auto_update_armed then
	wezterm.GLOBAL.wezterm_auto_update_armed = true

	local function arm(delay)
		wezterm.time.call_after(delay, function()
			if outdated_stamp() then
				run_silent_update()
			end
			arm(24 * 60 * 60)
		end)
	end

	arm(120)
end

-- ─── Appearance ─────────────────────────────────────────────────────────────

config.color_scheme = "Catppuccin Mocha (Gogh)"
config.font = wezterm.font("JetBrains Mono")
-- WezTerm's default bold on JetBrains Mono jumps to ExtraBold. Medium keeps
-- bold cells (the p10k clock, tmux pills, TUI emphasis) closer to regular.
config.font_rules = {
	{ intensity = "Bold", italic = false, font = wezterm.font("JetBrains Mono", { weight = "Medium" }) },
	{ intensity = "Bold", italic = true, font = wezterm.font("JetBrains Mono", { weight = "Medium", style = "Italic" }) },
}
config.font_size = 19
config.enable_tab_bar = false
-- RESIZE = hidden titlebar. On nightly builds macOS still supplies the native
-- rounded corners and shadow; on stable (20240203) transparency removed the
-- native corner rounding entirely, so this needs the nightly cask.
config.window_decorations = "RESIZE"
config.window_close_confirmation = "NeverPrompt"
config.window_background_opacity = 0.8
config.macos_window_background_blur = 10
config.window_padding = { left = 27, right = 10, top = 20, bottom = 0 }

-- ─── Cursor ─────────────────────────────────────────────────────────────────

config.default_cursor_style = "BlinkingUnderline"
config.animation_fps = 1
config.cursor_blink_ease_in = "Constant"
config.cursor_blink_ease_out = "Constant"
-- Double the font's underline thickness (~4px at 19pt on Retina). Using a
-- percentage keeps the cursor proportional when the font is zoomed.
config.cursor_thickness = "200%"

-- ─── Key bindings ───────────────────────────────────────────────────────────
-- Pane management, built on Cmd+Shift (comfortable thumb chord, and free of
-- AeroSpace, which uses bare Alt / Alt+Shift / Ctrl+Cmd).
--   Cmd+Shift+\      split right   (vertical divider)
--   Cmd+Shift+/      split down    (horizontal divider)
--   Cmd+Shift+arrows  move between panes
--   Cmd+Option+arrows resize panes
--   Cmd+Shift+Z      zoom current pane

local act = wezterm.action

config.keys = {
	{ key = "\\", mods = "SUPER|SHIFT", action = act.SplitHorizontal { domain = "CurrentPaneDomain" } },
	{ key = "/", mods = "SUPER|SHIFT", action = act.SplitVertical { domain = "CurrentPaneDomain" } },
	{ key = "LeftArrow", mods = "SUPER|SHIFT", action = act.ActivatePaneDirection "Left" },
	{ key = "RightArrow", mods = "SUPER|SHIFT", action = act.ActivatePaneDirection "Right" },
	{ key = "UpArrow", mods = "SUPER|SHIFT", action = act.ActivatePaneDirection "Up" },
	{ key = "DownArrow", mods = "SUPER|SHIFT", action = act.ActivatePaneDirection "Down" },
	{ key = "LeftArrow", mods = "SUPER|OPT", action = act.AdjustPaneSize { "Left", 4 } },
	{ key = "RightArrow", mods = "SUPER|OPT", action = act.AdjustPaneSize { "Right", 4 } },
	{ key = "UpArrow", mods = "SUPER|OPT", action = act.AdjustPaneSize { "Up", 4 } },
	{ key = "DownArrow", mods = "SUPER|OPT", action = act.AdjustPaneSize { "Down", 4 } },
	{ key = "Z", mods = "SUPER|SHIFT", action = act.TogglePaneZoomState },
}

-- ─── Links ───────────────────────────────────────────────────────────────────
-- Open URLs with Cmd+click (macOS) / Ctrl+click (elsewhere).
-- Two bindings per form so they fire both from the normal shell prompt AND
-- from TUI apps that have enabled mouse-reporting mode (vim, lazygit, etc.).
-- The `Down` events are set to Nop so the click is never swallowed by the
-- app running in the pane.

config.mouse_bindings = {
	-- Cmd+click (normal mode)
	{ event = { Up = { streak = 1, button = "Left" } }, mods = "SUPER", action = act.OpenLinkAtMouseCursor },
	{ event = { Down = { streak = 1, button = "Left" } }, mods = "SUPER", action = act.Nop },
	-- Cmd+click while the app has mouse-reporting enabled (tmux/vim/lazygit)
	{ event = { Up = { streak = 1, button = "Left" } }, mods = "SUPER", mouse_reporting = true, action = act.OpenLinkAtMouseCursor },
	{ event = { Down = { streak = 1, button = "Left" } }, mods = "SUPER", mouse_reporting = true, action = act.Nop },
	-- Ctrl+click (non-macOS + mouse-reporting apps), mirrors above
	{ event = { Up = { streak = 1, button = "Left" } }, mods = "CTRL", action = act.OpenLinkAtMouseCursor },
	{ event = { Down = { streak = 1, button = "Left" } }, mods = "CTRL", action = act.Nop },
	{ event = { Up = { streak = 1, button = "Left" } }, mods = "CTRL", mouse_reporting = true, action = act.OpenLinkAtMouseCursor },
	{ event = { Down = { streak = 1, button = "Left" } }, mods = "CTRL", mouse_reporting = true, action = act.Nop },
}

-- On some macOS releases WezTerm fails to dispatch the result of clicking a
-- link (the link is detected correctly — it underlines and shows a hand
-- cursor — but nothing opens) unless an open-uri handler is registered.
-- Registering a handler routes the URI to `open`/xdg-open and fixes it.
wezterm.on("open-uri", function(window, pane, uri)
	wezterm.log_info("open-uri: " .. uri)
end)

-- ─── Window placement ───────────────────────────────────────────────────────
-- Open windows at 60% of the active display, centred.
-- Size and position through set_inner_size/set_position after spawning:
-- spawn_window's x/y get divided by the display scale twice on macOS Retina,
-- which lands the window off-centre. New windows (Cmd+N, Dock reopen, cli)
-- skip gui-startup, so update-status centres them once on first sight.

local centred = {}

for _, win in ipairs(wezterm.mux.all_windows()) do
	centred["w" .. tostring(win:window_id())] = true
end

local function centre_window(gw)
	local screen = wezterm.gui.screens().active
	local width = screen.width * 0.6
	local height = screen.height * 0.6
	gw:set_inner_size(width, height)
	gw:set_position((screen.width - width) / 2, (screen.height - height) / 2)
end

local function centre_new_window(window)
	local ok, id = pcall(function()
		return window:window_id()
	end)
	if not ok then
		return
	end
	local key = "w" .. tostring(id)
	if centred[key] then
		return
	end
	centred[key] = true
	centre_window(window)
end

wezterm.on("update-status", function(window, pane)
	centre_new_window(window)
end)

wezterm.on("gui-startup", function()
	local _, _, window = wezterm.mux.spawn_window({})
	centred["w" .. tostring(window:window_id())] = true
	centre_window(window:gui_window())
end)

return config
