# Visual layers and edit guide

[Overview](../README.md) · [Architecture](ARCHITECTURE.md) · [Files](FILES.md) · [Audit](AUDIT.md)

## Observed rendering stack

The 2026-12-06 runtime snapshot had one `eDP-1` monitor: 1920×1080 at scale 1.5, giving 1280×720 logical coordinates. `hyprctl -j layers` reported Hyprpaper in level 0, two Quickshell surfaces in level 1, the 32-pixel bar in level 2, and the cockpit's 1280×688 surface in level 3. No menus or notification surface were opened for inspection.

```mermaid
flowchart BT
  paper[Background layer 0: Hyprpaper static planet]
  bottom[Bottom layer 1: Quickshell black background, stars, planet; audio visualizer]
  windows[Ordinary tiled / floating application windows]
  top[Top layer 2: bar, mapped menus, conditional dock, Mako defaults]
  overlay[Overlay layer 3: cockpit and help; bar while cockpit open]
  paper --> bottom --> windows --> top --> overlay
```

This is a layer-order model, not an unconditional ordering above fullscreen. Hyprland applies separate fullscreen policy; see below. Ordering of two surfaces in the same layer is not determined by QML `z`. QML `z` orders siblings inside one surface.

| Surface | Process, file and layer | Geometry/input and activation |
|---|---|---|
| Static fallback wallpaper | `hyprpaper`, `hyprpaper.conf`, Background/0 (observed) | Whole monitor; initial Mercury, then workspace callback |
| Animated wallpaper | `qs`, `Background.qml`, Bottom/1 (observed; `aboveWindows: false`) | One full-screen black surface per monitor, ignores reserved zones |
| Starfield and planet | `Starfield.qml` and two `Image` items inside Background | Canvas/clouds first, images above it; image opacity crossfade 550 ms |
| Audio spectrum | `qs`, live-only `AudioVisualizer.qml`, explicit Bottom/1 (observed) | Bottom 140 logical pixels, transparent, empty input mask; no keyboard; one default-screen instance |
| Top bar | `Bar.qml`, explicit Top/2, switches to Overlay/3 with cockpit | One per screen, now 24 logical pixels, reserves 24 pixels; hide/remap on cockpit state change |
| Dock | `Dock.qml`, `aboveWindows: true` (Top by PanelWindow mapping; not mapped at snapshot) | 166×54 at bottom centre per screen, no reserved zone; only while cockpit open and focused workspace has zero windows |
| Cockpit | `CommandCenter.qml`, explicit Overlay/3 (observed even when closed) | Focused monitor, top margin 32, no exclusion; empty input mask while closed, exclusive keyboard focus while open |
| Help | `Help.qml`, explicit Overlay/3 | Focused monitor, full-screen input region when open; non-focusable; click outside/Close/Alt+Shift+H dismisses |
| Volume, calendar, Tailscale, Codex | Corresponding `*Menu.qml`, `aboveWindows: true` | Configured top-level panels on focused monitor, no exclusion, focusable; map only when their UiState flag is true |
| PowerMenu | `PowerMenu.qml`, top panel | Configured but its `powerOpen` flag is never opened by the normal toggle path |
| Notifications | `mako`, installed default `layer=top` | No user/system Mako config found; no notification mapped in snapshot; default documented by installed `mako(5)` |
| Rofi | Separate launcher process; not mapped during audit | Live script explicitly supplies `plutode.rasi`; exact mapped layer/fullscreen behaviour not measured |
| AppLauncher | `AppLauncher.qml`, explicit Overlay | Active compact bar on the focused monitor; exclusive keyboard focus while open; Apps shows recent launches/windows, Config shows searchable repository entries |
| SolarOverview | Live-only QML, explicit Overlay | Dormant: not instantiated. Type registration does not create surfaces |
| Terminal/window overlays | Alacritty/selected application, not layer-shell | Special workspace or floating/pinned window; compositor rules and scripts determine opacity/stacking |
| SDDM starfield | Separate greeter Qt scene | Inactive; not a layer in the user's Hyprland session |

All Quickshell `PanelWindow` instances here use Wayland layer-shell in this session. Controls, canvases, images and tooltips inside them are not independent compositor layers. Tailscale's native file picker may be a separate application/portal dialog; it was not opened.

## Wallpaper ownership and precedence

Two processes render desktop backgrounds, but on different layers. Hyprpaper renders `~/Pictures/plutode/rendered/<planet>.png` on Background. Quickshell's opaque black Bottom surface covers it and renders procedural stars/clouds plus `~/Pictures/plutode/overlays/<planet>.png`. Therefore changing Hyprpaper alone normally does not change the visible animated desktop. It becomes visible if the Quickshell background is absent.

`Background.qml` has fallback settings. Its startup Process runs `read-starfield-config.lua` against `~/.config/hypr/starfield.lua`; the returned table is merged over the defaults with `Object.assign`. A failed parse leaves defaults and a warning. A nested `planet_sizes` table is replaced as a whole by that shallow merge, with per-planet/default fallbacks in `planetSize()`. The reader executes the Lua return-table file; it is trusted code, not an inert data parser.

`Starfield.qml` uses a Qt Canvas timer and time-based movement. The tuning is 90 stars, speed 0.018, brightness 0.64 and 30 frames/second, with three subtle clouds. `enabled=false` disables that procedural drawing; it does not remove Background's black surface or reveal Hyprpaper. Planet images are centered and capped to 80% of the smaller logical screen dimension (with 32 pixels reserved vertically). Current configured maximums are 480 logical pixels by default, 640 for Mercury and Saturn, and 560 for Jupiter. These replace the audited live values of 852/1280/1024/1280.

Each Background uses its own monitor's active workspace. IDs 1–9 select planets; 10 and special/out-of-range workspaces have no planet image. Hyprpaper's separate `workspace.active` callback has an empty output selector and no workspace-10 update. Multi-monitor fallback consistency is therefore unverified and structurally different from Quickshell's per-monitor implementation.

`scripts/render-wallpapers.sh` generates transparent overlays and static composites from `wallpapers/source/*.jpg` plus the existing `wallpapers/starfield.png`. It does **not** generate that static starfield itself. It writes tracked output files and is called by non-dry-run installation. The Qt procedural animation is unrelated to the static PNG generation.

## Window effects and fullscreen

`config/hypr/hyprland.lua` defines square corners, 2-pixel borders, 6-pixel inner/3-pixel outer gaps, active opacity 0.95, inactive 0.85 and fullscreen 1.0. Blur and compositor animations are disabled. Shadows are enabled with range 8, render power 3, colour `0x40000000`, offset −5/−5. Application alpha can multiply with compositor opacity; the defaults are not necessarily the final perceived transparency.

The `opaque-fullscreen` window rule sets `1.0 1.0`; the later class-specific terminal-overlay rule sets 0.68, floating/fullscreen and `special:terminal silent`. The terminal overlay is shown/hidden through `togglespecialworkspace`. The ordinary window-overlay script floats and pins a window, raises its z-order and requests 0.8 override opacity. It is not a true layer-shell always-on-top surface and cannot promise to appear above all compositor overlays.

The live opacity script independently sets active, inactive and fullscreen properties with override flags. Its toggle moves between 50% and 100%; increase/decrease use 10-point steps, bounded to 10–100. Reset means explicit 100%, **not** restoration of configured 95/85 defaults. Its state directory differs from the older repository script. The other overlay script still uses an older combined opacity-string form; API behaviour and interaction with the new script were not exercised. Treat their independent saved states as a conflict risk.

`layers.allow_new_top_layers_over_existing_fullscreen=false` is explicit. Newly mapped Top panels may consequently be suppressed over existing fullscreen applications. Cockpit uses Overlay and remains mapped with drawing/input toggled; Help explicitly uses Overlay. The bar moves to Overlay with the cockpit, then back to Top. `direct_scanout=0` is configured. Do not equate compositor animations being off with all desktop animation being off: Quickshell canvas timers, planet crossfades and spectrum animations remain active.

## Monitor and focus behaviour

The compositor uses `output=""`, preferred mode, automatic position and automatic scale; no connector-specific monitor rule exists. The bar and background instantiate per monitor. The bar lists that monitor's active workspaces; focused application controls only show on the focused monitor. Menus follow the focused monitor.

The dock is duplicated per monitor but tests `Hyprland.focusedWorkspace`, so its visibility can depend on a different monitor. AudioVisualizer has no screen loop or screen assignment. These limitations were identified in source; only one monitor was available, so multi-monitor interaction was not tested.

## Theme ownership

`themes/pluto.toml` is the authoritative Pluto palette and typography source. `scripts/pluto_theme.py` validates and generates Quickshell `Theme.qml`, Hyprland Lua theme values, the Rofi palette, GTK CSS, Mako config and a JSON contract for optional dotfiles adapters. Edit TOML and render; generated adapters are outputs, not sources. `$primary` references let related values such as active borders, selection and ANSI cyan follow the common accent while preserving explicit per-app overrides. The vendored Chicago95 assets retain their upstream files and metadata.

| Appearance owner | Current source | Scope and limitation |
|---|---|---|
| Quickshell common/local accents | `themes/pluto.toml` → `config/quickshell/Theme.qml` | Shared palette, cockpit metal/glow and audio visualizer colors |
| Hyprland appearance | `themes/pluto.toml` → `config/hypr/pluto-theme.lua`, consumed in `hyprland.lua` | Active/inactive borders and opacity; layout, shadows and animation policy remain functional configuration |
| Procedural wallpaper palette | `themes/pluto.toml` → `pluto-theme.lua`, merged by `read-starfield-config.lua` | Star/cloud colors; star motion and planet art remain separately configured |
| Rofi | `themes/pluto.toml` → `config/rofi/theme.rasi`; layout in `plutode.rasi` | Generated palette explicitly defines normal, selected, active and urgent states so Rofi built-in colors no longer override Pluto tokens; its darker surface remains |
| GTK preferences | `config/gtk/gtk-{3,4}.0/gtk.css` imports generated `plutode-theme.css` after `colors.css` | Generated semantic colors supplement Chicago95, whose upstream files and settings remain |
| Chicago95 theme assets | `assets/themes/Chicago95/` | Vendored multi-toolkit theme with its own CSS, palettes, assets and upstream theme metadata; not generated from a Pluto token source |
| GTK/icon/cursor selection | `config/hypr/scripts/appearance.sh` | Writes GNOME settings and MIME defaults; selects Chicago95, matching icons/cursor and dark preference |
| SDDM theme | `config/sddm/themes/plutode-starfield/theme.conf` and QML | Separate greeter configuration; Ly is the active login manager, so this is not the live desktop theme |

The optional `~/src/dotfiles/scripts/apply_theme.py` consumes generated `~/.config/plutode/theme.json`, or its standalone default when Pluto is unavailable. It generates Yazi, tmux and Alacritty palette files; Neovim reads the JSON optionally. Alacritty must use the dotfiles-owned entry point. SDDM and Libadwaita are not currently driven by the Pluto palette.

`appearance.sh` writes GNOME interface settings and cursor selection. GTK `settings.ini` files select Chicago95, JetBrains Mono 11 and a fixed `gtk-xft-dpi=122880` (120 DPI); that value remains machine-specific. GTK3/4 theme CSS and `plutode-dark.css` come from Chicago95; generated Pluto CSS is imported afterward. Application CSS/provider precedence still applies; SDDM/Libadwaita are outside this first adapter set.

The SDDM theme separately reads `theme.conf`, not the user's `starfield.lua`. `/etc/sddm.conf.d/90-plutode-theme.conf` and `kde_settings.conf` name different themes. Because SDDM is inactive, no effective greeter theme was observed; resolve that conflict before switching display managers.

## Where to edit

Paths below are repository paths unless explicitly live-only. Check drift with `./pluto status`; repository edits do not affect runtime until a reviewed file-level `./pluto deploy` apply.

| Desired change | Exact source |
|---|---|
| Star count/speed/clouds/planet sizing | `config/hypr/starfield.lua` (caps and screen fraction); `config/quickshell/Background.qml` (screen-aware clamp) |
| Star shapes, animation algorithm, cloud painting | `config/quickshell/Starfield.qml` |
| Planet selection, monitor mapping, crossfade, black background | `config/quickshell/Background.qml` |
| Original planet artwork | `wallpapers/source/*.jpg`; then review generator outputs |
| Static fallback and workspace update behaviour | `config/hypr/hyprpaper.conf` and workspace callback in `config/hypr/hyprland.lua` |
| Bar contents, size, clock, workspace buttons, centered focused-app controls, layering | `config/quickshell/Bar.qml` |
| Dock entries and empty-workspace visibility | `config/quickshell/Dock.qml` (live selects Nautilus) |
| Cockpit geometry, telemetry/control layout | `config/quickshell/CommandCenter.qml`; telemetry in `config/hypr/scripts/cockpit-status.py` |
| Shell menu visibility and mutual exclusion | `config/quickshell/UiState.qml` |
| Shared colours/font/bevels | `Theme.qml`, `PlutoButton.qml`, `DockButton.qml`, `CockpitPanel.qml`, `CockpitLabel.qml`, `CockpitToggle.qml` under `config/quickshell/` |
| Individual popups | `CalendarMenu.qml`, `VolumeMenu.qml`, `TailscaleMenu.qml`, `CodexMenu.qml`, `Help.qml`, `PowerMenu.qml` under `config/quickshell/` |
| Spectrum visuals/input | `config/quickshell/AudioVisualizer.qml` and `config/cava/quickshell.conf`; imported into Git, worker still requires diagnosis |
| Launcher appearance/action | `config/rofi/plutode.rasi` and `config/hypr/scripts/toggle-launcher.sh` (drift) |
| Window opacity, blur, shadows, gaps, rules | `config/hypr/hyprland.lua`; runtime override scripts under `config/hypr/scripts/` |
| GTK styling and cursor/icons | `config/gtk/`, `assets/themes/Chicago95/`, `assets/icons/Chicago95/`, `assets/cursors/Chicago95_Standard_Cursors_Black/` |
| Login screen | `config/sddm/themes/plutode-starfield/` only for SDDM; current Ly uses external `/etc/ly/config.ini` |
| Notifications | No project source yet; future managed Mako config needs explicit adoption |

## Future visual work — proposal

Extend the existing Background/Starfield composition for animated wallpapers instead of adding another opaque background process. Keep a single owner of the visible desktop surface and make the fallback explicit. Place desktop visualisations on a Bottom surface with a deliberate empty input mask, bounded frame rate and per-monitor policy; the live AudioVisualizer is a starting point only after its lifecycle failure and source ownership are resolved.

Add new shell interfaces as QML components under `config/quickshell`, register needed types in `qmldir`, instantiate them in `shell.qml`, define their `UiState` lifecycle and IPC targets, and choose layer/keyboard/exclusion policy explicitly. Reusing the dormant launcher/overview requires restoring the missing state properties and event producer together; simply adding their names to `shell.qml` is incomplete. The three proposed experiences need an explicit lifecycle and shared chrome policy before their renderer is chosen. Test fullscreen, empty workspaces and multiple-monitor focus before approving deployment. No experience switcher or new experience was implemented in this audit.


## Pluto Neon theme — prepared 2026-12-09

The authored `themes/pluto.toml` now defines **Pluto Neon**: navy surfaces, cyan focus and line icons, violet secondary accents, mint success, amber warning and pink error. Selection is a deep cyan surface with pale text; bright cyan is reserved for indicators. Normal text contrast against the four main surfaces ranges from 7.22:1 to 15.21:1. Default compositor opacity is 1.0 for active/inactive/fullscreen windows to keep colors stable; the existing opacity controls remain available.

The generator also owns the sixteen `config/quickshell/icons/*.svg` glyphs; they are listed as generated sources in the deployment manifest. Shared buttons and panels use flat, one-pixel borders. QML text uses `Theme.foreground`, not the former black ink token. GTK3/4 adapters now cover backgrounds, headers, views, inputs, selection, progress, menus and common Libadwaita named colors. Vendored Chicago95 files and icon/cursor selections are preserved. App-specific CSS and sandboxed applications can override user CSS; browser pages, Electron content, Qt apps, login greeters and third-party icon artwork are not guaranteed to follow GTK tokens. The dormant SolarOverview retains some legacy art. This is coverage of the configured desktop and supported adapters, not a claim that arbitrary applications are fully themed.

Independent dotfiles sources were updated only in `scripts/apply_theme.py` and `nvim/lua/plugins/pluto-theme.lua`. Yazi selection, tmux pane/status/mode colors, Alacritty ANSI/cursor/selection, Starship's existing color roles and Neovim surfaces/syntax/diagnostics/Lualine now use the same contract. The Starship renderer preserves the source prompt layout and maps its six existing hexadecimal color roles; new custom colors require an explicit adapter update. Neovim still keeps its normal standalone behavior when the optional Pluto contract is absent.

**Prepared, not deployed.** The 41-file Pluto plan is `/tmp/pluto-neon-deploy-plan.json`. Companion app outputs and a file-level entrypoint plan are under `/tmp/pluto-neon-apps/`; inspect `deployment.json`. Alacritty needs its missing entrypoint, Neovim needs only the new plugin adapter, and the live tmux entrypoint needs its optional theme source line. Preserve all other live settings and snapshot each target; do not copy complete dotfiles directories or run broad push scripts. Applying theme changes is a separate approval step. The SVG in `screenshots/pluto-neon-preview.svg` is a design specimen, not a running-desktop screenshot.

Validation: theme validation and regeneration check passed; GTK3/4 CSS providers reported no parsing errors; generated SVG/XML, Lua and app TOML parsed; text contrast checks passed. QML lint passed for 14 changed components; Help, AppLauncher, PowerMenu and CodexMenu returned silent exit 255 both before and after the theme edits. Doctor reports the existing missing `hyprsunset`, expected undeployed drift, and unavailable desktop IPC/bus access. No runtime visual verification or reload has occurred.

Recovery: pre-theme authored QML/icons, Rofi layout, theme and generator are preserved under `~/.local/state/pluto-theme/neon-before/`; the two independent dotfiles adapter sources are in its `dotfiles/` subdirectory. Restore only reviewed affected paths from that snapshot to preserve the earlier uncommitted work; generated adapters also have per-file render backups. For any later live deployment, record its transaction ID and use `pluto rollback <id>` through a reviewed reverse plan. Separate app output writes need their own per-file snapshots. Reload Hyprland after Lua restoration, allow watched QML to reload, reload Mako, and reopen affected GTK/terminal/editor apps as appropriate; no session restart is needed.

The Joplin bar button uses a notebook SVG from the shared glyph generator (primary theme stroke, matching line weight); Classic supplies its own notebook artwork in `themes/classic-icons/joplin.svg`. Regenerate it with the other theme adapters.
