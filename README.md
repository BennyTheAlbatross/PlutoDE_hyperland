# PlutoDE Hyprland

A clean Hyprland 0.56+ and Quickshell 0.3.1+ recreation of PlutoDE's customized i3 desktop. It is an independent implementation with no inherited shell code, branding, dependencies, or machine-specific monitor settings.

## What was translated

- Alt remains the main modifier and the i3 navigation, movement, workspace, fullscreen, floating, resize, clipboard, screenshot, reload, help and logout bindings are retained.
- Hyprland's smart dwindle layout replaces the i3 IPC autotiling listener.
- Ten named workspaces remain Mercury through Sol. Workspaces 1–9 select their planet.
- Quickshell provides one 32-pixel top shell: Start, active named workspaces, focused application, layout/close buttons, media, audio, Bluetooth, Wi-Fi, clipboard, battery, tray, clock and power.
- The Command Center groups Wi-Fi and Bluetooth toggles and connection details, brightness and volume sliders, battery state, settings shortcuts, and a 3500 K Night Light. Night Light automatically runs from 18:00 until 06:00 and can still be overridden manually until the next boundary.
- Every interactive shell surface uses the square raised/sunken light-and-shadow button treatment requested for PlutoDE.
- The exact Windows-98 teal palette is retained: `#a8a8a8`, `#ffffff`, `#808080`, `#000000`, `#008080`, `#909090`, `#d0d0d0`, and `#800000`.
- The original planetary black fields are converted into transparent PNG overlays. Quickshell places them over a slow, procedural Windows XP-style starfield configured in `~/.config/hypr/starfield.lua`. Static rendered wallpapers remain available as a Hyprpaper fallback.
- The optional `plutode-starfield` SDDM theme carries the same star and cloud atmosphere onto the login screen. Install it with `sudo scripts/install-sddm-theme.sh`; the installer backs up any previous PlutoDE theme/config before switching SDDM.
- Nemo is the default file manager. GTK 3 and GTK 4 use a teal-adjusted Chicago95 theme, the Chicago95 retro icon set, and the crisp black Chicago95 cursor.

## Install

Review the current Arch dependency list in `manifests/packages.arch.txt`, then preview the safe installer:

```bash
./install.sh --dry-run --non-interactive
```

Install in copy mode:

```bash
./install.sh
```

Existing managed paths are backed up under `~/.local/state/PlutoDE-Hyprland/backups/`. Use `--symlink` for dotfile development. The installer does not uninstall packages; the old i3-only packages are simply absent from this project's dependency manifest.

GTK applications that were already open must be restarted after installation. Theme and icon sources and licenses are recorded in `third_party/Chicago95/`.

## Current-version design

`config/hypr/hyprland.lua` deliberately uses the Lua configuration, dispatcher and event APIs introduced as the primary format in Hyprland 0.55. Quickshell uses its native Hyprland, SystemTray, UPower, desktop-entry, process and IPC APIs. No deprecated Hyprland configuration format is included.
