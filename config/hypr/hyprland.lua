-- PlutoDE Hyprland 0.56+ configuration, translated from PlutoDE i3.

-- Appearance values are generated from the universal themes/pluto.toml source.
local theme_path = os.getenv("PLUTO_THEME_FILE") or (os.getenv("HOME") .. "/.config/hypr/pluto-theme.lua")
local pluto_theme = dofile(theme_path)

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.env("XCURSOR_SIZE", "20")
hl.env("HYPRCURSOR_SIZE", "20")
hl.env("XCURSOR_THEME", "Pluto-Neon")
hl.env("HYPRCURSOR_THEME", "Pluto-Neon")
dofile(os.getenv("HOME") .. "/.config/hypr/cursor-shake.lua")

hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("MOZ_ENABLE_WAYLAND", "1")

hl.on("hyprland.start", function()
	for _, command in ipairs({
		"dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP",
		"systemctl --user start hyprpolkitagent",
        "systemctl --user start hypridle pluto-power-policy",
		"nm-applet --indicator",
		"blueman-applet",
		"copyq --start-server",
		"~/.config/hypr/scripts/appearance.sh",
		"flameshot",
		"hyprpaper",
		"qs",
	}) do
		hl.exec_cmd(command)
	end
end)

hl.config({
	cursor = { inactive_timeout = 5 },
	general = {
		gaps_in = 6,
		gaps_out = 3,
		border_size = 2,
		col = { active_border = "rgb(" .. pluto_theme.active_border:sub(2) .. ")", inactive_border = "rgb(" .. pluto_theme.inactive_border:sub(2) .. ")" },
		resize_on_border = true,
		layout = "dwindle",
		allow_tearing = false,
	},
	decoration = {
		rounding = 0,
		active_opacity = pluto_theme.opacity_active,
		inactive_opacity = pluto_theme.opacity_inactive,
		fullscreen_opacity = pluto_theme.opacity_fullscreen,
		dim_special = 0.0,
		shadow = { enabled = true, range = 8, render_power = 3, color = 0x40000000, offset = { -5, -5 } },
		blur = { enabled = false },
	},
	animations = { enabled = true },
	dwindle = {
		preserve_split = true,
		smart_split = false,
		smart_resizing = false,
	},
	misc = { disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0 },
	layers = { allow_new_top_layers_over_existing_fullscreen = false },
	render = { direct_scanout = 0 },
	input = {
		follow_mouse = 1,
		sensitivity = 0,
		kb_options = "caps:escape",
		touchpad = { natural_scroll = true, tap_to_click = true, tap_and_drag = true },
	},
})

-- Animate workspace travel while keeping the other compositor effects disabled.
hl.animation({ leaf = "global", enabled = false, speed = 3, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "default", style = "slide" })

-- Live horizontal motion is sent in-process to the shell over compositor IPC.
-- Keep numeric cycling (including empty orbits and the 10 <-> 1 boundary).
local swipe = { distance = 0, workspace = 1, monitor = "" }
local function swipe_event(phase, value)
    hl.dispatch(hl.dsp.event("pluto-workspace," .. phase .. "," .. swipe.workspace .. "," .. swipe.monitor .. "," .. tostring(value or 0)))
end
hl.gesture({ fingers = 3, direction = "horizontal", action = {
    start = function(event)
        local workspace = hl.get_active_workspace()
        local monitor = hl.get_active_monitor()
        swipe.workspace = workspace and workspace.id or 1
        swipe.monitor = monitor and monitor.name or ""
        swipe.distance = event.delta and event.delta.x or 0
        swipe_event("start", 0)
        swipe_event("update", swipe.distance / 300)
    end,
    update = function(event)
        swipe.distance = math.max(-300, math.min(300, swipe.distance + event.delta.x))
        swipe_event("update", swipe.distance / 300)
    end,
    finish = function(event)
        local commit = not event.cancelled and math.abs(swipe.distance) >= 90
        local target = swipe.workspace
        if commit then
            target = ((swipe.workspace - 1 + (swipe.distance < 0 and 1 or -1)) % 10) + 1
        end
        swipe_event("finish", commit and (swipe.distance < 0 and -1 or 1) or 0)
        if commit then hl.dispatch(hl.dsp.focus({ workspace = target })) end
    end,
} })
-- Shell gestures are functional settings shared by Neon and Classic.
hl.gesture({ fingers = 3, direction = "up", disable_inhibit = true, action = function()
    hl.exec_cmd("qs ipc --newest call shellGestures up")
end })
hl.gesture({ fingers = 3, direction = "down", disable_inhibit = true, action = function()
    hl.exec_cmd("qs ipc --newest call shellGestures down")
end })

local mod = "ALT"
local function bind(keys, action, flags)
	hl.bind(mod .. " + " .. keys, action, flags)
end

bind("Return", hl.dsp.exec_cmd("alacritty"))
bind("SHIFT + Return", hl.dsp.exec_cmd("alacritty --class pluto-floating-terminal"))
bind("Q", hl.dsp.window.close())
bind("SPACE", hl.dsp.exec_cmd("~/.config/hypr/scripts/toggle-launcher.sh"))
bind("SHIFT + V", hl.dsp.exec_cmd("qs ipc --newest call clipboard toggle"))
bind("SHIFT + F", hl.dsp.exec_cmd("/home/boon/.config/hypr/scripts/launch-yazi.sh"), {
	dont_inhibit = true,
	allow_input_capture = true,
	description = "Open PlutoYazi",
})
local yazi_bind_options = {
	dont_inhibit = true,
	allow_input_capture = true,
	description = "Open PlutoYazi",
}
hl.bind("SUPER + F", hl.dsp.exec_cmd("/home/boon/.config/hypr/scripts/toggle-window-overlay.sh"), {
	transparent = true,
	description = "Toggle transparent always-on-top window",
})
hl.bind("SUPER + SHIFT + F", hl.dsp.exec_cmd("/home/boon/.config/hypr/scripts/launch-yazi.sh"), yazi_bind_options)
hl.bind("SUPER + SHIFT + B", hl.dsp.exec_cmd("/home/boon/.config/hypr/scripts/toggle-window-opacity.sh"), {
	transparent = true,
	description = "Toggle 50 percent window opacity",
})
hl.bind("ALT + SHIFT + B", hl.dsp.exec_cmd("/home/boon/.config/hypr/scripts/toggle-window-opacity.sh"), {
	transparent = true,
	description = "Toggle 50 percent opacity for fullscreen video",
})
hl.bind("SUPER + SHIFT + Return", hl.dsp.exec_cmd("/home/boon/.config/hypr/scripts/toggle-terminal-overlay.sh"))
hl.bind("SUPER_L", hl.dsp.exec_cmd("qs ipc call cockpit toggle"), { release = true })
-- Prefer the newest shell: during a refresh, an older Quickshell instance may
-- still be alive briefly and may not have the launcher IPC target yet.
hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("qs ipc --newest call launcher toggle"), {
	description = "Open the native Pluto application launcher",
})
hl.bind("SUPER + CTRL + SPACE", hl.dsp.exec_cmd("qs ipc call power toggle"))
hl.bind("SUPER + CTRL + X", hl.dsp.exec_cmd("qs ipc call codex toggle"))

hl.bind("ALT + P", hl.dsp.exec_cmd("qs ipc --newest call joplin toggle"), { description = "Toggle Joplin notes" })

local directions = { J = "l", K = "d", L = "u", semicolon = "r" }
for key, direction in pairs(directions) do
	bind(key, hl.dsp.focus({ direction = direction }))
	bind("SHIFT + " .. key, hl.dsp.window.move({ direction = direction, group_aware = true }))
end
local arrows = {
	left = { direction = "l", x = -20, y = 0 },
	down = { direction = "d", x = 0, y = 20 },
	up = { direction = "u", x = 0, y = -20 },
	right = { direction = "r", x = 20, y = 0 },
}
for key, move in pairs(arrows) do
	bind(key, hl.dsp.focus({ direction = move.direction }))
	-- Tiled movement must use layout directions; pixel deltas only move floating windows.
	bind("SHIFT + " .. key, function()
		local window = hl.get_active_window()
		if not window then return end
		if window.floating then
			hl.dispatch(hl.dsp.window.move({ x = move.x, y = move.y, relative = true }))
		else
			hl.dispatch(hl.dsp.window.move({ direction = move.direction, group_aware = true }))
		end
	end, { repeating = true, description = "Move tiled window or nudge floating window" })
end

bind("H", hl.dsp.layout("preselect l"))
bind("V", hl.dsp.layout("preselect d"))
bind("F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
bind("S", hl.dsp.group.toggle())
bind("W", hl.dsp.group.next())
bind("E", hl.dsp.layout("togglesplit"))
bind("SHIFT + SPACE", hl.dsp.window.float({ action = "toggle" }))
bind("CTRL + SPACE", hl.dsp.window.cycle_next({ floating = true }))
bind("A", hl.dsp.group.prev())

for i = 1, 10 do
	local key = i % 10
	bind(tostring(key), hl.dsp.focus({ workspace = i }))
	bind("SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

bind("SHIFT + C", hl.dsp.exec_cmd("hyprctl reload"))
bind("SHIFT + R", hl.dsp.exec_cmd("qs kill && qs"))
bind("SHIFT + E", hl.dsp.exec_cmd("qs ipc call power toggle"))
bind("SHIFT + H", hl.dsp.exec_cmd("qs ipc call help toggle"))
bind("R", hl.dsp.submap("resize"))

hl.define_submap("resize", function()
	local resize = {
		J = { -10, 0 },
		K = { 0, 10 },
		L = { 0, -10 },
		semicolon = { 10, 0 },
		left = { -10, 0 },
		down = { 0, 10 },
		up = { 0, -10 },
		right = { 10, 0 },
	}
	for key, delta in pairs(resize) do
		hl.bind(key, hl.dsp.window.resize({ x = delta[1], y = delta[2], relative = true }), { repeating = true })
	end
	hl.bind("Return", hl.dsp.submap("reset"))
	hl.bind("escape", hl.dsp.submap("reset"))
	hl.bind(mod .. " + R", hl.dsp.submap("reset"))
end)

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 10%+"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 10%-"),
	{ locked = true, repeating = true }
)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { locked = true, repeating = true })
hl.bind("Print", hl.dsp.exec_cmd("flameshot gui"))

local planets = { "Mercury", "Venus", "Earth", "Mars", "Jupiter", "Saturn", "Uranus", "Neptune", "Pluto", "Sol" }
for i, name in ipairs(planets) do
	hl.workspace_rule({ workspace = tostring(i), default_name = name })
end

local wallpaper_files = { "mercury", "venus", "earth", "mars", "jupiter", "saturn", "uranus", "neptune", "pluto" }
hl.on("workspace.active", function(workspace)
	local planet = wallpaper_files[workspace.id]
	if planet then
		hl.exec_cmd(
			"hyprctl hyprpaper wallpaper ', "
				.. os.getenv("HOME")
				.. "/Pictures/plutode/rendered/"
				.. planet
				.. ".png, cover'"
		)
	end
end)

hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({
	name = "floating-terminal",
	match = { class = "^pluto-floating-terminal$" },
	float = true,
	center = true,
})
hl.window_rule({ name = "opaque-fullscreen", match = { fullscreen = true }, opacity = "1.0 1.0" })
hl.window_rule({
	name = "terminal-overlay",
	match = { class = "^pluto-terminal-overlay$" },
	workspace = "special:terminal silent",
	float = true,
	fullscreen = true,
	opacity = "0.68 0.68",
	no_anim = true,
})
hl.bind("SUPER + SHIFT + Up", hl.dsp.exec_cmd("/home/boon/.config/hypr/scripts/toggle-window-opacity.sh increase"))

hl.bind("SUPER + SHIFT + Down", hl.dsp.exec_cmd("/home/boon/.config/hypr/scripts/toggle-window-opacity.sh decrease"))

hl.bind("SUPER + SHIFT + O", hl.dsp.exec_cmd("/home/boon/.config/hypr/scripts/toggle-window-opacity.sh reset"))

hl.window_rule({
	name = "compact-bluetooth",
	match = { class = "^(blueman-manager|Blueman-manager)$" },
	float = true,
	center = true,
	size = "520 420",
})
hl.window_rule({
	name = "compact-wifi",
	match = { class = "^(nm-connection-editor|Nm-connection-editor)$" },
	float = true,
	center = true,
	size = "560 420",
})
hl.window_rule({
	name = "compact-clipboard",
	match = { class = "^(copyq|CopyQ)$" },
	float = true,
	center = true,
	size = "540 420",
})
hl.window_rule({ name = "float-audio-settings", match = { class = "^(pavucontrol)$" }, float = true, center = true })
hl.window_rule({
	name = "float-quickshell-windows",
	match = { class = "^(quickshell)$" },
	float = true,
	center = true,
})

-- Joplin is a normal Quickshell toplevel, managed by the compositor.
hl.window_rule({
    name = "floating-joplin-notes",
    match = { class = "^org[.]quickshell$", title = "^Pluto Joplin$" },
    float = true,
    center = true,
    size = "900 620",
})
