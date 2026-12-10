# Desktop architecture

[Overview](../README.md) · [Files](FILES.md) · [Visual layers](VISUAL_LAYERS.md) · [Audit](AUDIT.md)

Baseline: 2026-12-06, one running Hyprland 0.57.2 session and one Quickshell 0.3.2 instance. “Observed” means runtime inspection; “configured” describes inspected source without triggering an action. This is the Hyprland project; the older i3 desktop is separate.

## Component map

| Component | Responsibility and launch | Communication / dependencies |
|---|---|---|
| Ly (`ly@tty2.service`) | Observed login manager; starts selected session through `/etc/ly/setup.sh` | PAM, systemd-logind, `/usr/share/wayland-sessions/hyprland.desktop` |
| `start-hyprland` → Hyprland | Observed compositor, tiling, input, workspaces, monitors, window effects | Lua config, `hyprctl` sockets, Wayland/Xwayland |
| Quickshell (`qs`) | Hyprland startup callback launches the live `shell.qml` | Hyprland QML IPC model; shell IPC targets; Qt Quick, Wayland layer-shell |
| Hyprpaper | Startup callback; static rendered planet fallback | `hyprpaper.conf`; Hyprland workspace callback sends wallpaper IPC |
| `Background.qml` / `Starfield.qml` | Animated desktop and per-monitor planet overlay | Lua-to-JSON configuration subprocess, PNG assets, Hyprland workspace model |
| `Bar.qml`, `Dock.qml` | Top bar with focused-app controls in the center cluster, plus cockpit-dependent empty-workspace dock | `UiState`, Hyprland focused toplevel, shell widgets, application executables |
| Cockpit and menus | Network/audio/brightness/media/system UI; calendar, help, Tailscale and Codex panels | Shell IPC, subprocesses and Qt signals; see below |
| Rofi | Alt+Space and Start invoke `toggle-launcher.sh` | `drun` remains immediate application search; the existing Run mode remains available. Two pinned desktop actions open Config and Web; the command-centre script opens repository sources or URL-encodes a configured search query |
| Native Quickshell launcher | Live Quickshell component; Super+Space invokes the newest shell's `launcher` IPC target | `AppLauncher.qml` searches XDG desktop entries, shows recent windows/launches, and offers searchable Config entries; files open in Neovim through Alacritty, directories in Yazi; guarded against Super-release cockpit toggle |
| Mako | Observed active user service; notification bus activation is configured | `org.freedesktop.Notifications`; generated appearance-only `config/mako/config` supplies shared font/colors |
| CopyQ | Startup callback launches clipboard server | `copyq toggle`; live private settings/history outside repository |
| Flameshot | Startup callback; Print invokes region capture | Wayland desktop portal and live settings |
| PipeWire / WirePlumber / PipeWire Pulse | Observed user services; audio graph and PulseAudio compatibility | `wpctl`, `pactl`, MPRIS through `playerctl` |
| Cava / AudioVisualizer | QML starts Cava and consumes semicolon-separated ASCII levels | `config/quickshell/AudioVisualizer.qml`, `config/cava/quickshell.conf`; surface is active, worker health remains unverified |
| NetworkManager / nm-applet | System service and compositor-started applet observed | `nmcli`, connection editor, cockpit telemetry |
| BlueZ / Blueman | System service, compositor-started applet, OBEX user service observed | `bluetoothctl`, `blueman-manager` |
| Tailscale | Observed system `tailscaled`; UI queries peers and requests actions | `tailscale`, `wl-copy`, `notify-send`; authorization is machine-specific |
| UPower | Battery information for bar and cockpit | Quickshell UPower module and system D-Bus service |
| Hyprpolkitagent | Startup requests user service; observed active | Polkit authentication for privileged GUI actions |
| Desktop portals | Observed portal broker, Hyprland and GTK backends | Screenshots/screencasts, file picker and application integration |
| Hypridle | Installed; live config exists, service disabled and no process observed | DPMS after 300 s, suspend after 600 s **only if started** |
| Lock screen | No active locker or Hyprland lock binding found | `hyprlock` and `swaylock` absent; suspend configuration contains no lock command |
| Night Light | Button calls `night-light.sh`; script has 3500 K and 18:00–06:00 schedule mode | `hyprsunset` absent; no schedule caller found |
| Appearance | Startup runs `appearance.sh` | GSettings/dconf, MIME defaults, cursor IPC; GTK and icon assets |
| Optional SDDM | Theme files installed, service inactive/disabled | Separate root installer and backups; not part of current session startup |

## Architecture diagram

```mermaid
flowchart TD
  system[systemd system services] --> ly[Ly on tty2]
  ly --> profile[setup.sh and login profile]
  profile --> start[start-hyprland]
  start --> hypr[Hyprland / live hyprland.lua]
  hypr --> qs[Quickshell / live shell.qml]
  hypr --> paper[Hyprpaper static fallback]
  hypr --> apps[nm-applet / blueman-applet / CopyQ / Flameshot]
  hypr --> appearance[appearance.sh / GSettings and MIME defaults]
  hypr --> polkit[hyprpolkitagent user service]
  qs --> background[Background / Starfield / planet PNGs]
  qs --> shell[Bar / Dock / cockpit / menus]
  qs --> viz[AudioVisualizer / Cava subprocess]
  hypr --> rofi[Rofi Apps / Config / Web]
  hypr --> qlauncher[Quickshell native app launcher]
  rofi --> configs[Pluto and optional dotfiles sources]
  qlauncher --> desktopEntries[XDG DesktopEntries model]
  rofi --> browser[Default browser via xdg-open]
  shell --> scripts[Hypr scripts and command-line clients]
  scripts --> system
  scripts --> audio[PipeWire / WirePlumber]
  scripts --> hypr
  userbus[systemd user and D-Bus activation] --> mako[Mako notifications]
  userbus --> portals[Portal broker / Hyprland and GTK backends]
  userbus --> audio
  system --> network[NetworkManager / BlueZ / Tailscale / UPower]
  shell --> network
```

The arrows show ownership or communication, not strict completion ordering. Hyprland's startup callback launches commands asynchronously; it does not wait for each service before launching the next. User/system D-Bus and socket activation run alongside compositor startup.

## Complete configured session startup

1. System boot starts `ly@tty2.service` (not `ly.service` or `display-manager.service` on this machine), NetworkManager, Bluetooth, Tailscale and other system services. Touchegg's system daemon also exists, but no desktop client was observed.
2. Ly's `/etc/ly/config.ini` selects `/etc/ly/startup.sh` (comments only) and `/etc/ly/setup.sh`. The latter runs login environment setup. For the user's Bash shell, it sources `/etc/profile` and `~/.bash_profile`.
3. `/etc/profile` adds executable paths and sources `/etc/profile.d/*.sh`. `~/.bash_profile` sources `~/.bashrc`; that file immediately returns for noninteractive shells. Its interactive-only Starship, Yazi wrapper and NVM initialization do not constitute desktop autostart.
4. Ly executes the selected `/usr/share/wayland-sessions/hyprland.desktop` command, `/usr/bin/start-hyprland`. The observed child is `Hyprland --watchdog-fd 5`, with no alternate config argument. XDG_CONFIG_HOME is unset. The default live configuration is `~/.config/hypr/hyprland.lua`; its binding identities match runtime exactly.
5. The Lua file configures automatic monitor selection/scaling, environment, decoration/layout/input, horizontal three-finger workspace gestures, normal and resize-submap bindings, workspace names, window rules and callbacks. It loads only the generated appearance table `pluto-theme.lua` via `dofile`; `starfield.lua` is consumed separately by Quickshell through its JSON reader, not sourced by Hyprland.
6. On `hyprland.start`, commands are submitted in this order: D-Bus activation environment import (`WAYLAND_DISPLAY`, `XDG_CURRENT_DESKTOP`); `systemctl --user start hyprpolkitagent`; `nm-applet --indicator`; `blueman-applet`; `copyq --start-server`; `appearance.sh`; `flameshot`; `hyprpaper`; `qs`. Completion order is not guaranteed. A config reload is not a new session-start event.
7. `appearance.sh` sets Chicago95 theme/icons/cursor and prefer-dark, MIME defaults, then the compositor cursor. Current defaults choose Nautilus and `brave-browser.desktop`.
8. Hyprpaper reads `hyprpaper.conf`, initially Mercury. Every configured `workspace.active` event for 1–9 sends a static wallpaper command with an empty monitor selector. Workspace 10 sends none. This is independent of Quickshell's per-monitor planet rendering.
9. The deployed `qs` shell instantiates Background, Dock, Bar, TailscaleMenu, VolumeMenu, CommandCenter, CodexMenu, CalendarMenu, PowerMenu, Help, AudioVisualizer and AppLauncher. `qmldir` registers types/singletons; SolarOverview remains dormant.
10. Background starts the Lua reader once; each screen gets its star canvas and planet crossfade. Bar polls media every two seconds (the returned bar media text is currently not displayed). Cockpit fetches telemetry once, then every two seconds while open, and media every second while open. Volume polls every 500 ms while open; Tailscale every three seconds while open. Codex usage starts on load and every 15 minutes. AudioVisualizer requests a persistent Cava process.
11. Mako's installed D-Bus service activates `mako.service` when notification ownership is requested; the exact first client was not established. PipeWire services and portals are activated through the installed user/session infrastructure. There are no custom units in `~/.config/systemd/user` and none in this repository. Generated XDG autostart units exist, but generated does not mean started. Observed nm/Blueman parents are Hyprland.
12. Rofi is not a startup process. Alt+Space/Start opens `drun` Apps mode; the two Pluto entries are mapped to the XDG user applications directory. Config uses curated source paths and Alacritty/Neovim/Yazi; Web reads the configured URL template and hands it to `xdg-open`. Super+Space calls `qs ipc --newest call launcher toggle`; the Quickshell overlay opens on the focused monitor and owns keyboard focus while visible. Apps is the default mode, showing up to three recent apps; Config opens a searchable list of repository settings and documentation. Recent launcher choices are stored in Quickshell state, with current Hyprland focus history used to seed the list. Its IPC open sets a short-lived guard consumed by the Super-release cockpit handler.

`~/.config/autostart/xfce-autostart-wm.desktop` is restricted to XFCE. Legacy i3, KDE shortcut files, Picom and Plank configurations are not evidence of active Hyprland components. No dex autostart runner, Waybar, swaybg/swww, Dunst, xbindkeys or sxhkd was observed.

## Communication and configuration ownership

Hyprland shortcuts execute scripts or call four verified shell IPC targets: `cockpit`, `power`, `codex`, `help`. `power.toggle` delegates to `UiState.togglePower()`, which now opens the cockpit; it does not set `powerOpen`. The older PowerMenu widget consequently has no normal opening path.

Quickshell's `UiState.qml` singleton coordinates visibility through signals, without persistent configuration storage. The cockpit is always mapped but has an empty input region and no keyboard focus when closed. Scripts query compositor JSON and dispatch changes; opacity and overlay scripts maintain independent per-window state under `$XDG_RUNTIME_DIR`. They are not a shared window-state transaction.

`cockpit-status.py` reads `/proc`, NetworkManager, BlueZ, Tailscale, PulseAudio and WirePlumber. It returns JSON; individual subprocess calls time out after 1.5 seconds. `codex-usage.py` reads local Codex usage event files and communicates with a subprocess over JSON-RPC; do not import its private input data. The Codex prompt button launches an explicit user-provided prompt in a terminal. No such action was invoked during this audit.

## Dependencies

The installed versions establish this baseline, not a fully locked build: Hyprland 0.57.2-2, Quickshell 0.3.2-1, Lua 5.5.1-1, Rofi 2.1.2-1, Mako 1.11.0-1, Cava 1.0.0-2, Hypridle 0.1.8-2, Ly 1.4.1-1 and Yazi 26.9.1-2. Quickshell reports it was built against Qt 6.12.0 but is running with 6.12.1. Package compatibility requires a separate maintenance decision.

| Capability | Executables/assets needed | Audit state |
|---|---|---|
| Core compositor/shell | Hyprland, qs, Qt Quick/Controls/Wayland, Lua, JetBrains Mono | Installed; Qt mismatch warning |
| Launcher/terminal/files | rofi, alacritty, yazi, Nautilus, GTK launcher and Brave desktop ID | Executables and desktop ID present after reconciliation |
| Scripts | Bash/coreutils/procps, jq, awk, Python 3, Lua | Present; Python stdlib only for inspected helpers |
| Sound/media | wpctl, pactl, PipeWire, WirePlumber, playerctl, pavucontrol | Present; pavucontrol optional in manifest but exposed in UI |
| Network/Bluetooth | nmcli, nm-applet, nm-connection-editor, bluetoothctl, blueman-applet/manager | Present; services active |
| Clipboard/notifications | copyq, wl-copy, notify-send, mako | Present; Mako appearance config is generated by the theme adapter |
| Capture/portals | flameshot, portal broker, Hyprland/GTK portal backends | Present and running; capture not triggered |
| Wallpaper generation | magick, original JPGs, static starfield PNG | Present; generator not executed |
| Visualizer | cava and live-only `quickshell.conf` | Installed; no worker observed, root cause unresolved |
| Night Light/logout | hyprsunset; logout uses Hyprland exit dispatch | `hyprsunset` absent; logout no longer needs `hyprshutdown` |
| Idle/locking | hypridle and a selected Wayland locker | Idle disabled/not launched; no locker found |
| Optional integrations | tailscale, codex, chatgpt, nwg-drawer; Yazi plugins and helper scripts | Present; helpers/host data largely outside this repository |

`manifests/packages.arch.txt` and `packages.txt` omit direct capabilities such as jq, Lua, Python, Tailscale, wl-clipboard, libnotify, Mako, Cava, Yazi, the live Nautilus selection and the logout helper. Some arrive transitively on this machine; that is not a reproducibility guarantee. They still list hyprsunset, which is absent. No dependencies were installed or replaced during the audit.

## Dormant or duplicated components

Keep these until their intended role is decided: Hyprpaper beneath the animated background; AppLauncher/SolarOverview and their missing UiState/event integration; PowerMenu's unreachable panel; unused browser/drawer/Bluetooth toggle helpers; bar media polling without display; system-tray applets without a shell tray renderer; SDDM beside the active Ly manager; GTK XFCE/Breeze remnants; legacy i3/Touchegg/KDE configurations. Details and severity are in [AUDIT](AUDIT.md).

## Desktop experience status

| Experience | Status | Evidence |
|---|---|---|
| Original Pluto spaceship desktop | **Implemented and active** | Hyprland workspaces named for planets, per-screen starfield/planet surfaces, Quickshell bar/cockpit, Hyprpaper fallback, and current Alt-based bindings |
| Phylogenetic visualization environment | **Proposed; no implementation found** | No phylogenetic dataset, renderer, controls or experience selector found in this repository |
| Tron-inspired navigable computational world | **Proposed; no implementation found** | No 3D world/renderer, scene navigation or input model found |
| Planetary overview | **Partial, dormant component** | `SolarOverview.qml` exists and is registered, but is not instantiated and has no complete state/event integration; it is not the phylogenetic or Tron experience |

`shell.qml` currently instantiates one fixed set of components. `UiState.qml` coordinates menus, not a desktop-experience registry. Treat multi-experience selection and lifecycle as future architecture work; do not make a new component active by type registration alone.

## Optional terminal dotfiles

The separate `~/src/dotfiles` repository owns Neovim, Yazi, Starship, shell, tmux and Alacritty configuration plus Yazi helpers. Pluto exports a JSON theme adapter to `~/.config/plutode/theme.json`; the dotfiles theme generator consumes it when present and falls back to `themes/default.toml` when Pluto is absent. Neovim reads the export optionally; the generator produces Yazi, tmux and Alacritty theme files. Neither repository owns the other's application configuration. Details and limits are in [deployment](DEPLOYMENT.md#separate-dotfiles-repository).

## Appearance pipeline

`themes/pluto.toml` is the Pluto theme source. `scripts/pluto_theme.py` validates it and renders QML, Lua, Rasi, GTK CSS and JSON adapters. The Hyprland Lua config imports generated borders and opacity; the starfield reader applies generated star/cloud colors while motion settings remain in `starfield.lua`. The dotfiles adapter consumes only the JSON contract and has its own fallback. Theme generation is a file operation; deployment and application reloads remain separate, reviewed actions.

Restored vertical three-finger gestures: up calls the launcher, down calls the overview. `SolarOverview` is instantiated by `shell.qml` and exposes `overview open/close/toggle` IPC; popup state changes also close its animation. These functional settings are shared across themes. Deploy only `hyprland.lua`, `shell.qml`, and `SolarOverview.qml`; reload Hyprland and let Quickshell watch reload. Revert using the resulting Pluto transaction rollback.

Swipe up uses the restored full-screen PROGRAMS grid (`FullscreenLauncher.qml`, IPC `fullscreenLauncher`); Super+Space retains compact search. The full-screen grid has independent popup state and the original categories.

Vertical gestures reverse to dismiss: swipe down closes the full-screen app grid; swipe up closes the overview. With neither open, up opens the grid and down opens the overview. Repeating the opening direction keeps that view open.

Pluto Neon cursors: GPL-3.0 Bibata Modern Ice 2.0.7 derivative, rebuilt by `scripts/build_neon_cursors.py` from the retained release archive. The complete Xcursor theme is managed at `assets/cursors/Pluto-Neon` -> `~/.local/share/icons/Pluto-Neon`. Normal size is 28; `config/hypr/cursor-shake.lua` samples cursor position every 40 ms and requires four reversals plus 240 px of travel within 600 ms. A shake enlarges to 84 for 1.2 seconds, then restores 28; ordinary sweeps and large warps do not trigger it. No plugin or extra daemon. Cursor env, appearance startup script, GSettings and `hyprctl setcursor` agree. Reload Hyprland after deploying the Lua files and theme; existing client apps may need reopening to pick up their client-side theme. Roll back the exact Pluto transaction, restore the former GSettings theme/size and run `hyprctl setcursor Chicago95_Standard_Cursors_Black 24`.

Three-finger horizontal swipes now slide one numbered workspace per swipe: left advances, right goes back, including empty workspaces, wrapping 10 to 1 and 1 to 10. Only workspace compositor animations are enabled. The top overview slides down to open/up to close; the bottom app grid slides up to open/down to close. Vertical gestures bypass shortcut inhibitors.

Joplin dropdown: `config/quickshell/JoplinMenu.qml` uses `python3 config/hypr/scripts/joplin-notes.py` to read `~/.config/joplin-desktop/database.sqlite` in SQLite read-only mode. No server credentials or network access are needed. It shows the last locally synced, decrypted, non-deleted notes; keep Joplin synced for current content. Bodies display as Markdown source. `xdg-open` delegates editing to Joplin’s registered URI handler. Deploy the menu, helper, Bar, UiState, shell, qmldir, Help and Hyprland binding together. Shared Theme tokens supply all colors and fonts. Roll back the resulting file-level Pluto transaction and reload Hyprland.

Desktop refinements: cursor normal/shake sizes are 20/60, with env/GSettings/startup values aligned. Bar start opens fullscreenLauncher; empty overview positions are transparent and disabled. ClipboardMenu.qml reads the existing CopyQ history via clipboard-history.py, supports search and checked selection, and retains no disk cache. BatteryWarning.qml displays a dismissible, slowly flashing themed overlay at <=5% on battery. `pluto-power-policy.service` independently polls sysfs every five seconds and requests logind poweroff at <=2% while discharging; `hypridle` calls the same helper with --idle after 900 seconds to suspend only on battery, respecting idle inhibitors. Unit source is config/systemd/user/pluto-power-policy.service. Dependencies: Python standard library, CopyQ, hypridle, systemd/logind, UPower and notify-send.

Live wallpaper gesture: Hyprland Lua start/update/finish callbacks emit custom pluto-workspace events directly via hl.dsp.event, avoiding a subprocess for each frame. Background.qml moves the current and adjacent planet images with the normalized gesture; commit/cancel settles in 180ms. The starfield remains stationary. Windows slide on committed workspace changes. Joplin note creation uses joplin-create.py and authenticated loopback POST /notes; it validates the destination notebook via the API, reads the token only from the local profile, and never writes SQLite. Desktop Web Clipper must be enabled.

Prepared, not deployed: `plugins/workspace-drag/` adds a version-checked native bridge for real window presentation to follow the same gesture position as planet wallpapers. The candidate modifies only hyprland.lua, Background.qml and a generated local bridge binary. See the plugin README for build, runtime limitations and recovery. `/tmp/pluto-window-drag-plan-v2.json` is the pending three-file plan. Requires approval before loading a new compositor plugin under AGENTS.md; no plugin has been loaded. Pure motion tests, build, exported/required symbol resolution, Lua parsing and isolated QML loading passed. Runtime interaction is unverified until approval and physical trackpad testing.

The workspace-drag plugin candidate was rolled back after a failed runtime load. It is not installed or loaded, and has no deployment-manifest entry. The active implementation remains wallpaper-only live dragging with application-window transitions on release.

Current Joplin implementation: a normal FloatingWindow titled Pluto Joplin, matched by a narrow floating/center/900×620 Hyprland rule. UiState.closePopups does not dismiss it. The former layer-shell fullscreen implementation is superseded; compositor commands handle movement, resize and fullscreen. JoplinVim.js supplies line/word motions, and JoplinMenu.qml handles normal/insert/command modes and in-memory edit buffers. joplin-notes.py includes updatedTime; joplin-create.py validates the destination and checks the current note revision before an existing-note PUT. Save/quit closes only on success. No native compositor plugin or embedded terminal is involved.

Actual embedded Neovim (current): JoplinMenu.qml retains the notebook/search/note UI; NvimEditor.qml renders Neovim's ext_linegrid UI in its right pane and forwards keyboard, mouse, paste, resize and focus over a JSON-lines Python bridge. joplin-nvim.py runs `nvim --embed` with the user's configuration and communicates via MessagePack RPC (python-msgpack). joplin-nvim.lua creates acwrite Markdown buffers, routes writes through the existing authenticated/revision-checked Joplin API helper, and exposes focus to the host pane shortcuts. A Vimscript abort/throw wrapper ensures a failed API write aborts :wq on Neovim 0.12; a Lua autocmd error alone is insufficient. Ctrl+Alt+H/L/W are app-local Qt shortcuts intercepted before Neovim; native Ctrl+W is not remapped. Real engine/registers/visual modes/splits/commands replace the earlier emulation; JoplinVim.js is retired and no longer imported. Hidden windows retain their embedded process; actual Neovim quit closes that process and hides the same Joplin window. Theme colors are applied through Neovim highlight groups and its rendered grid. No compositor/plugin changes or separate terminal window are used.

Dependencies: Neovim 0.12+ (tested installed 0.12.7), Python 3 and python-msgpack (installed 1.1.2). The native UI and RPC integration follow the [Neovim UI protocol](https://neovim.io/doc/user/api-ui-events.html) and [API](https://neovim.io/doc/user/api.html). Save-abort handling accounts for the [Lua autocmd error behavior](https://github.com/neovim/neovim/pull/42662).
