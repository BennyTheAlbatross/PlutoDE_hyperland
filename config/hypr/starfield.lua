-- PlutoDE procedural starfield settings.
-- Quickshell reloads this file when the shell starts.
return {
    enabled = true,

    -- Classic flying-through-space effect. Lower speed is calmer.
    star_count = 90,
    speed = 0.018,
    trail_length = 0.008,
    brightness = 0.64,
    frames_per_second = 30,

    -- Stars are picked from this restrained palette.
    star_color_primary = "#dcecff",
    star_color_secondary = "#fff0cf",
    star_color_accent = "#c9d1ff",
    accent_chance = 0.16,

    -- Barely visible color clouds slowly breathe behind the stars.
    clouds_enabled = true,
    cloud_count = 3,
    cloud_opacity = 0.032,
    cloud_cycle_seconds = 48,
    cloud_color_primary = "#063d52",
    cloud_color_secondary = "#25184d",

    -- Star spread and subtle movement of the vanishing point.
    spawn_radius = 0.62,
    center_drift = 0.025,

    -- Logical pixels, capped to the usable monitor area so scaled laptop displays
    -- keep the full planet visible. These are independent of fallback PNG size.
    planet_max_screen_fraction = 0.80,
    -- Maximum bounding-box size for each transparent planet overlay.
    planet_sizes = {
        default = 480,
        mercury = 640,
        jupiter = 560,
        saturn = 640,
    },
}
