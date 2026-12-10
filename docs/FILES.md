# Configuration and file map

[Overview](../README.md) · [Architecture](ARCHITECTURE.md) · [Visual guide](VISUAL_LAYERS.md) · [Deployment](DEPLOYMENT.md)

Baseline observations are dated 2026-12-06; this mapping was reconciled afterward. Repository root is `/home/boon/plutoDE-hyprland`; `$HOME` is `/home/boon`. Live files remain independent copies, with the repository as the canonical authored source for manifest-owned paths. At the 2026-12-08 review, `./pluto status` showed no managed drift. Check again before editing or deployment.

## Deployment roots

| Repository path | Live destination | Audited relationship |
|---|---|---|
| `config/hypr` | `$HOME/.config/hypr` | Independent copy; 4 live-only, 5 different, 11 same |
| `config/quickshell` | `$HOME/.config/quickshell` | Independent copy; 3 live-only, 33 same, 3 different |
| `config/rofi/plutode.rasi`, `theme.rasi`, `scripts/` | `$HOME/.config/rofi/...` | Rofi's style and menu-action scripts |
| `config/rofi/applications/` | `$HOME/.local/share/applications/plutode/` | XDG application entries consumed by Rofi `drun` |
| `config/gtk/gtk-3.0` | `$HOME/.config/gtk-3.0` | Independent copy; 27 same, 1 live-only |
| `config/gtk/gtk-4.0` | `$HOME/.config/gtk-4.0` | Independent copy; 1 live-only, 3 same |
| `wallpapers/rendered` | `$HOME/Pictures/plutode/rendered` | Independent copy; 9 same |
| `wallpapers/overlays` | `$HOME/Pictures/plutode/overlays` | Independent copy; 9 same |
| `wallpapers/starfield.png` | `$HOME/Pictures/plutode/starfield.png` | Independent copy; 1 same |
| `assets/themes/Chicago95` | `$HOME/.themes/Chicago95` | Independent copy; 714 same |
| `assets/icons/Chicago95` | `$HOME/.local/share/icons/Chicago95` | Independent copy; 15764 same |
| `assets/cursors/Chicago95_Standard_Cursors_Black` | `$HOME/.local/share/icons/Chicago95_Standard_Cursors_Black` | Independent copy; 226 same |
| `config/sddm/themes/plutode-starfield/` | `/usr/share/sddm/themes/plutode-starfield/` | Separate root installer; four files match; SDDM inactive |
| `config/cava/quickshell.conf` | `$HOME/.config/cava/quickshell.conf` | Imported live Quickshell spectrum configuration; independent copy |
| `config/nwg-drawer/drawer.css` | `$HOME/.config/nwg-drawer/drawer.css` | Imported live drawer styling; independent copy |
| No source file; produced by SDDM installer | `/etc/sddm.conf.d/90-plutode-theme.conf` | Installer-generated theme selector; conflicts with external `kde_settings.conf` |

The relationship counts in this table describe the **initial** audit, before reconciliation. The later manager manifest covers the eleven listed installer roots plus the two Cava/drawer paths; see the status above for current drift.

All eleven normal deployment roots are regular directories/files, not repository symlinks. There are 11,808 symlinks inside theme/icon/cursor assets; relative alias targets match on both sides and no broken target was found. Example: `assets/themes/Chicago95/gtk-3.22` → `gtk-3.0`. The [complete TSV](inventory/managed-files.tsv) records **every** mapped file/link and target, so asset aliases are not collapsed into a vague “same directory” claim.

The initial audit inventory above predates reconciliation. Current `pluto status` verifies **16,824 managed files/links with no drift** after the selected deployment. The manager manifest also covers the two imported Cava and nwg-drawer files listed above. The TSV remains a dated audit baseline rather than a continually regenerated inventory.

The TSV has repository path, live path, state, and two signatures. A regular file signature is SHA-256; a symlink signature is `symlink:<literal target>` and must not be interpreted as a file hash. Empty signature means that side is absent. Live-only rows use a **prospective** repository path, not an existing file. Directory metadata is not captured; use a real snapshot for recovery. The TSV covers the eleven normal installer roots only, not SDDM or all home files.

## Important authored files

In the tables below, H means `config/hypr` → `~/.config/hypr`; Q means `config/quickshell` → `~/.config/quickshell`. Append the listed relative file on both sides. “Next call” means a script is read on execution. The initial December audit was read-only; the current requested source changes are applied with the file-level manager. QML is generally watched by the running shell; treat live edits as potentially immediate. Startup-only external inputs need a deliberate shell restart.

### Hyprland and scripts

| Repository path / corresponding live path | Reader, purpose and active use | Dependencies | Authorship / apply requirement |
|---|---|---|---|
| H/`hyprland.lua` | Hyprland; monitor, input, 87 runtime identities at the initial audit, rules, startup and wallpaper callbacks; active | Hyprland Lua API, listed commands/assets | Manual; currently equal to live by managed-file hash; config reload after reviewed deployment; start callback only at session start |
| H/`hyprpaper.conf` | Hyprpaper; initial Mercury static wallpaper; active | Rendered PNGs, Hyprpaper IPC | Manual, same; apply via supported wallpaper IPC or deliberate process restart |
| H/`starfield.lua` | Background Lua reader; procedural settings and planet sizes; active | read-starfield-config.lua, Lua | Manual, same; read at shell component startup |
| H/`scripts/appearance.sh` | Hyprland start/installer; theme, cursor and MIME defaults; active startup path | gsettings, xdg-mime, hyprctl, theme assets, desktop IDs | Manual; currently equal to live; next explicit invocation changes user settings; GTK apps may need restart |
| H/`scripts/cockpit-status.py` | CommandCenter; system/audio/network JSON telemetry; active caller | Python stdlib, nmcli, bluetoothctl, pactl, wpctl, tailscale, brightnessctl, procps, /proc | Manual, same; next poll; invoked through python3 so no executable bit required |
| H/`scripts/codex-prompt.sh` | CodexMenu; run an explicit prompt in terminal; action not exercised | codex, Bash, alacritty caller | Manual, same; next invocation |
| H/`scripts/codex-usage.py` | CodexMenu; periodic local usage/account summary; active caller | Python stdlib, codex subprocess, private local session data | Manual, drift; next 15-minute poll or UI refresh; private inputs excluded |
| H/`scripts/launch-yazi.sh` | Two hotkeys; launch Yazi in Alacritty; registered | alacritty, /usr/bin/yazi, external Yazi config/plugins | Manual, same; next invocation |
| H/`scripts/night-light.sh` | Cockpit button; manual/scheduled temperature; configured but missing dependency | hyprsunset, procps, date; schedule has no caller | Manual, same; next invocation after separately approved dependency repair |
| H/`scripts/read-starfield-config.lua` | Background startup; execute trusted return table and encode JSON | Lua, starfield.lua | Manual, same; next Background startup |
| H/`scripts/tailscale-action.sh` | TailscaleMenu/cockpit; copy, send, connect/disconnect | tailscale, wl-copy, notify-send, machine permissions | Manual, same; next invocation |
| H/`scripts/toggle-bluetooth.sh` | No caller in active Pluto config/shell; toggle Blueman manager | blueman-manager, procps | Manual, same; dormant; next invocation |
| H/`scripts/toggle-launcher.sh` | Alt+Space/Start; toggle Rofi; active entry point | rofi, procps, plutode.rasi | Manual, drift; repo window vs live drun/run; next invocation |
| H/`scripts/toggle-terminal-overlay.sh` | Super+Shift+Enter; reveal/create special terminal | hyprctl, jq, alacritty, terminal window rule | Manual, same; next invocation |
| H/`scripts/toggle-window-opacity.sh` | Opacity hotkeys; per-window override state | hyprctl, jq, awk, runtime state directory | Manual, drift; next invocation; new algorithm does not restore defaults |
| H/`scripts/toggle-window-overlay.sh` | Super+F; float/pin/raise and restore window | hyprctl, jq, runtime state; legacy opacity-string form | Manual, same; next invocation; behaviour untested |
| No repository file → `~/.config/hypr/hypridle.conf` | Hypridle; 300 s DPMS, 600 s suspend; not running | hyprctl, systemctl, hypridle | Manual live-only; requires deliberate activation/restart; no lock command |
| No repository file → `~/.config/hypr/scripts/open-browser.sh` | Default-browser helper; no active caller found | xdg-settings, gtk-launch, notify-send | Manual live-only; next invocation |
| No repository file → `~/.config/hypr/scripts/open-drawer.sh` | nwg-drawer toggle; no active caller found | nwg-drawer, procps, external drawer.css | Manual live-only; next invocation |
| No repository file → `~/.config/hypr/scripts/__pycache__/codex-usage.cpython-314.pyc` | Python bytecode cache; not canonical source | Python | Generated, exclude; never edit directly |

### Quickshell

All Q entries are authored QML/type-registration text. Normal apply is shell file-watch reload or a deliberate scoped shell restart; no compositor restart is required. Dependencies below add to Qt Quick/Quickshell and the local `Theme`/`UiState` types. Dormant files must not be instantiated automatically.

| Repository / live file | Purpose and active use | Dependencies / notes |
|---|---|---|
| Q/`shell.qml` | ShellRoot component list; active entry point, differs live | All instantiated component files; live adds AudioVisualizer |
| Q/`qmldir` | Local types/singletons; active registration, differs live | Files listed here; registration is not instantiation |
| Q/`Theme.qml` | Shared palette/font singleton; active | JetBrains Mono; not a theme generator |
| Q/`UiState.qml` | Repository now contains native launcher state and Super-tap chord guard; live state remains Phase II until deployment | Quickshell IPC surfaces |
| Q/`Background.qml` | Per-screen Bottom background, planet switching and crossfade; active | Starfield, Lua reader/config, planet overlays, Hyprland model |
| Q/`Starfield.qml` | Procedural canvas stars/clouds; active child | config values and Timer; no external wallpaper process |
| Q/`Bar.qml` | 24px per-screen bar, centered focused-app controls, workspace buttons, clock and menu buttons; active | Hyprland, UPower, scripts, playerctl polling; no SystemTray renderer |
| Q/`Dock.qml` | Cockpit/empty-workspace dock; instantiated and conditionally visible | DockButton, Chicago95 icons, alacritty, Brave desktop ID and Nautilus |
| Q/`PlutoButton.qml` | Beveled shared button; active child | Qt Controls.Basic, local icons/Theme |
| Q/`DockButton.qml` | Dock icon button and tooltip; active child | Qt Controls.Basic, Theme and icon path |
| Q/`CockpitPanel.qml` | Slim one-pixel framed cockpit panel; active child | Theme |
| Q/`CockpitLabel.qml` | Cockpit text styling; active child | Theme |
| Q/`CockpitToggle.qml` | Checkbox/toggle styling; active child | CockpitLabel, Qt Controls.Basic |
| Q/`CommandCenter.qml` | Always-mapped Overlay cockpit with slimmer panels, IPC and telemetry controls; active | cockpit-status.py, network/audio/power commands, UPower, media, scripts |
| Q/`VolumeMenu.qml` | Volume slider/mute popup; instantiated | wpctl; 500ms poll while open |
| Q/`CalendarMenu.qml` | Month view and navigation; instantiated | SystemClock, focused-monitor selection |
| Q/`TailscaleMenu.qml` | Device list, copy address and file picker; instantiated | tailscale, tailscale-action.sh, Qt Dialogs/portal |
| Q/`CodexMenu.qml` | Prompt, usage and app buttons; instantiated; IPC active | codex-usage.py, codex-prompt.sh, alacritty, codex, chatgpt |
| Q/`PowerMenu.qml` | Old visual panel unreachable via normal toggles | UiState; systemctl and Hyprland exit dispatch |
| Q/`Help.qml` | Hotkey guide overlay; instantiated; IPC active | Manual text duplicates bindings; update together with `docs/HOTKEYS.md` |
| Q/`icons/*.svg` | SVG artwork used by shell; all local references checked | Source assets, no generation step; all mapped copies match |
| Q/`AudioVisualizer.qml` | Instantiated Bottom surface; imported from live | Cava, `config/cava/quickshell.conf`; worker remains unverified; startup Process |
| Q/`AppLauncher.qml` | Active native Apps/Config launcher; compact search bar, three recent apps, searchable repository/documentation options | Quickshell DesktopEntries and state file, Hyprland client focus history, Alacritty/Neovim/Yazi; Super+Space IPC binding |
| Q/`SolarOverview.qml` | Registered but not instantiated; dormant | Hyprland/planet icons, missing UiState/event integration |

### Theme, launcher, assets and login

| Repository path | Live path | Reader / purpose / use | Authorship, dependencies and apply requirement |
|---|---|---|---|
| `config/rofi/plutode.rasi` | `~/.config/rofi/plutode.rasi` | Rofi, explicit launcher theme; active caller | Manual; same; next launcher invocation |
| `config/gtk/gtk-3.0/settings.ini` | `~/.config/gtk-3.0/settings.ini` | GTK3 theme, icons, font, DPI | Manual same; GTK/GSettings/application precedence; restart affected app if needed |
| `config/gtk/gtk-4.0/settings.ini` | `~/.config/gtk-4.0/settings.ini` | GTK4 preferences | Manual same; per-app support; restart affected app if needed |
| `config/gtk/gtk-3.0/gtk.css` | `~/.config/gtk-3.0/gtk.css` | GTK3 user overrides, legacy XFCE selectors and colors import | Maintained/copied CSS; same; no generator found; app reload/restart |
| `config/gtk/gtk-4.0/gtk.css` | `~/.config/gtk-4.0/gtk.css` | GTK4 colors import | Manual same; app reload/restart |
| `config/gtk/gtk-{3,4}.0/colors.css` | `~/.config/gtk-{3,4}.0/colors.css` | Breeze colour definitions imported by user CSS | Same; generation provenance unknown, no current generator identified; app reload/restart |
| `config/gtk/gtk-3.0/assets/*.svg` | `~/.config/gtk-3.0/assets/*.svg` | Copied window-control artwork | Same; no active reference found in current user CSS; preserve |
| No repository source | `~/.config/gtk-{3,4}.0/bookmarks` | GTK file-dialog user bookmarks | Personal live-only state; preserve and exclude from default import |
| `assets/themes/Chicago95/` | `~/.themes/Chicago95/` | GTK2/3/4 theme; other DE theme subtrees largely unused in Hyprland | Vendor/manual customizations, notably `gtk-3.0/plutode-dark.css` and `gtk-4.0/plutode-dark.css`; review imports; app restart |
| `assets/icons/Chicago95/` | `~/.local/share/icons/Chicago95/` | GTK/application and shell dock icon lookup | Vendor assets/relative aliases; same; toolkit cache/restart may affect updates |
| `assets/cursors/Chicago95_Standard_Cursors_Black/` | `~/.local/share/icons/Chicago95_Standard_Cursors_Black/` | Cursor theme selected by Hyprland env/appearance/GTK | Vendor built assets plus build sources, same; deliberate cursor apply/app refresh |
| `wallpapers/source/*.jpg` | None managed | Source photos for generation | Source assets; renderer input, not runtime wallpaper paths |
| `wallpapers/overlays/*.png` | `~/Pictures/plutode/overlays/*.png` | Quickshell planet images, active | Generated by render-wallpapers.sh; same; cached images may need shell reload |
| `wallpapers/rendered/*.png` | `~/Pictures/plutode/rendered/*.png` | Hyprpaper fallback, active but covered | Generated from JPG/overlays/starfield; same; wallpaper IPC/restart to refresh |
| `wallpapers/starfield.png` | `~/Pictures/plutode/starfield.png` | Static generation input; live copy not read by active Background | Existing asset, generator provenance unknown; not generated by current renderer |
| `config/sddm/themes/plutode-starfield/Main.qml` | `/usr/share/sddm/themes/plutode-starfield/Main.qml` | SDDM greeter UI, inactive | Manual same; separate privileged deployment; next greeter session |
| `config/sddm/themes/plutode-starfield/Starfield.qml` | `/usr/share/sddm/themes/plutode-starfield/Starfield.qml` | Separate greeter animation, inactive | Manual same; theme.conf controls; next greeter |
| `config/sddm/themes/plutode-starfield/theme.conf` | `/usr/share/sddm/themes/plutode-starfield/theme.conf` | Greeter animation tuning | Manual same; separate from user's starfield.lua; next greeter |
| `config/sddm/themes/plutode-starfield/metadata.desktop` | `/usr/share/sddm/themes/plutode-starfield/metadata.desktop` | Theme metadata, inactive | Manual same; SDDM theme discovery |

## Colour and appearance ownership

`themes/pluto.toml` is the Pluto theme source. The generated Quickshell, Hyprland, Rofi, GTK and Mako adapters are listed below. The dotfiles repository consumes the generated JSON only as an optional input. See [visual/theme architecture](VISUAL_LAYERS.md#theme-ownership).

| Source | Appearance settings it owns | Consumer |
|---|---|---|
| `themes/pluto.toml` → `config/quickshell/Theme.qml` | Grey/teal/state, visualizer, spaceship and font tokens | Quickshell surfaces that reference Theme |
| `themes/pluto.toml` → `config/hypr/pluto-theme.lua` | Borders and active/inactive/fullscreen opacity | Hyprland and starfield reader; layouts and effects stay in `hyprland.lua` |
| `themes/pluto.toml` → `config/rofi/theme.rasi` | Rofi colors preserving its darker gray/teal surface | `plutode.rasi` imports it; Apps/Config/Web command centre |
| `themes/pluto.toml` → `config/gtk/gtk-{3,4}.0/plutode-theme.css` | Selection/checked-state colors | GTK CSS imported after `colors.css`; Chicago95 remains selected |
| `themes/pluto.toml` → `config/mako/config` | Notification font/background/text/accent | Mako notification styling |
| `themes/pluto.toml` → `config/plutode/theme.json` | Versioned app-theme handoff and 16-color ANSI palette | Optional dotfiles adapter; manager blocks importing generated content |
| `config/gtk/gtk-3.0/settings.ini`, `gtk-4.0/settings.ini` | GTK theme/icon/cursor names, font, dark preference and fixed DPI | GTK settings; `appearance.sh` separately writes GNOME interface settings |
| `config/gtk/gtk-{3,4}.0/gtk.css`, `colors.css` | Local CSS selectors and a Breeze-named color set | User GTK CSS; additional Chicago95 theme CSS supplies toolkit styling |
| `assets/themes/Chicago95/` | Vendored GTK and other toolkit theme definitions/assets | Applications selecting Chicago95; not generated from Pluto's QML palette |
| `config/hypr/scripts/appearance.sh` | Selects Chicago95 theme/icons/cursor and `prefer-dark`; sets MIME defaults | GSettings/dconf and desktop launch behavior |
| `config/sddm/themes/plutode-starfield/theme.conf`, `Main.qml` | Greeter-specific stars, clouds and UI literals | Optional SDDM theme; current login uses Ly |

## External active inputs and state

These have **no deployment ownership in this repository**. “Used” can mean used by an on-demand application; it does not mean every application was running during inspection.

| Path | Consumer and role | Source/state policy and apply scope |
|---|---|---|
| `~/.config/cava/quickshell.conf` | AudioVisualizer Cava input/raw ASCII output | Manual live-only source; referenced at worker start; no worker observed |
| `~/.config/cava/config`, `shaders/`, `themes/` | Standalone Cava defaults/assets | Not selected by visualizer's `-p` argument; preserve pending ownership decision |
| `~/.config/nwg-drawer/drawer.css` | Dormant open-drawer helper | Manual live-only style; next drawer invocation |
| `~/.config/yazi/{keymap.toml,yazi.toml,theme.toml,init.lua,package.toml,plugins/}` | PlutoYazi launched by desktop hotkeys | External project/dotfiles; imported by Yazi startup; do not overwrite here |
| `~/.config/yazi/network.toml` | Yazi network integration | Machine/private input; inspect/redact before any source adoption |
| `~/.local/bin/plutoyazi-*` | Yazi plugins and shortcuts | Separate helper copies; session PATH lacks ~/.local/bin, so bare helper resolution needs review |
| `~/.local/lib/plutoyazi/{tailscale-send.sh,network-discovery.sh}` | External PlutoYazi helper implementations | Present and executable; helper-specific dependencies/machine paths remain outside desktop deployment |
| `~/.config/mimeapps.list`, `~/.config/dconf/user` | Desktop MIME/theme preferences | Generated/user state; appearance.sh writes values; never copy dconf binary into source |
| `~/.config/flameshot/flameshot.ini` | Capture preferences | User-owned; no custom shortcut section observed; do not overwrite |
| `~/.config/copyq/` | Clipboard configuration/history/locks/keys | Private state, never import wholesale; no custom shortcut settings observed |
| `/usr/lib/systemd/user/*.service`, `/usr/share/dbus-1/services/` | Mako, audio, portals, Polkit and related service activation | Package-owned; no custom ~/.config/systemd/user tree found; review service changes separately |
| `/usr/share/wayland-sessions/hyprland.desktop` | Ly session command | Package-owned Exec=/usr/bin/start-hyprland |
| `/etc/ly/{config.ini,setup.sh,startup.sh}` | Active login settings/environment | External system config; not versioned here; login-manager changes require approval |
| `/etc/profile`, `/etc/profile.d/*.sh`, `~/.bash_profile`, `~/.bashrc` | Login/terminal environment | External authored/package inputs; no desktop autostart in user profile; interactive shell has its own tools |
| `/usr/share/applications/`, `~/.local/share/applications/`, Flatpak export application dirs | Rofi/GTK desktop IDs | Package/user integration; expected com.brave.Browser ID missing in checked locations |
| `/etc/sddm.conf.d/kde_settings.conf` | Inactive alternative theme selection | External system configuration; conflicts with generated Pluto selector |
| `/run/user/<uid>/pluto-window-*` | Opacity/overlay state | Generated, transient, never commit; not a recovery backup |
| `~/.codex/sessions`, `~/.codex/archived_sessions`, Codex account configuration | Usage widget inputs | Private state read by helper; never import into desktop source |

`~/.config/autostart/xfce-autostart-wm.desktop` is XFCE-only. `~/.config/kglobalshortcutsrc`, Touchegg/i3 and Plank configurations are legacy/different-session inputs; no active KDE/Plank/i3 process was observed. Do not treat their shortcuts as currently registered Hyprland bindings. The Touchegg system daemon alone does not establish that its i3 gestures work on Wayland.

## Repository tools and non-runtime files

### Phase II theme and menu additions

| Repository path | Live/deployment path | Reader and role | Source/generated | Reload/limitations |
|---|---|---|---|---|
| `themes/pluto.toml` | Repository only | Authoritative Pluto palette, typography, opacity, terminal ANSI and visual tokens | Hand-maintained source; semantic aliases supported | Run `python3 scripts/pluto_theme.py render`; does not deploy |
| `scripts/pluto_theme.py` | Repository tool | Validates TOML and renders appearance adapters | Hand-maintained generator | Python 3.11+ standard library (`tomllib`); `render --check` detects stale outputs |
| `config/quickshell/Theme.qml` | `~/.config/quickshell/Theme.qml` | Quickshell widget palette | Generated | Shell hot reload behavior; no restart was triggered |
| `config/hypr/pluto-theme.lua` | `~/.config/hypr/pluto-theme.lua` | Generated palette/opacity table imported by Hyprland and starfield config reader | Generated | Hyprland config reload; starfield rereads when its consumer runs |
| `config/rofi/theme.rasi` | `~/.config/rofi/theme.rasi` | Colors imported by `plutode.rasi` | Generated | Next Rofi launch |
| `config/gtk/gtk-{3,4}.0/plutode-theme.css` | Corresponding `~/.config/gtk-*` paths | Shared semantic GTK tokens imported after Chicago95 `colors.css` | Generated | Reopen GTK apps; Libadwaita may differ |
| `config/mako/config` | `~/.config/mako/config` | Notification font, background, text and accent border | Generated appearance-only file | Mako reload/restart needed after deployment; not performed |
| `config/plutode/theme.json` | `~/.config/plutode/theme.json` | Optional cross-repository JSON theme contract | Generated; import is refused | Dotfiles adapters read on application; this file is the only Pluto-owned handoff |
| `config/rofi/scripts/command-centre.sh` | `~/.config/rofi/scripts/command-centre.sh` | Config/Web search action handlers | Hand-maintained | Next invocation; Config directories open in Yazi, files in Neovim, Web query is URL-encoded |
| `config/rofi/applications/*.desktop` | `~/.local/share/applications/plutode/*.desktop` | XDG desktop entries discoverable by Rofi `drun` | Hand-maintained | Separate app-data destination; a reviewed plan is required to deploy |
| `~/src/dotfiles/themes/default.toml` | Dotfiles repository | Standalone dotfiles theme fallback | Hand-maintained | Independent from Pluto; consumed when export is absent |
| `~/src/dotfiles/scripts/apply_theme.py` | Dotfiles repository tool | Generates Alacritty, tmux and Yazi theme files; Neovim Lua adapter reads Pluto JSON | Hand-maintained generator | Not part of Pluto manifest; see deployment instructions |
| `~/src/dotfiles/alacritty/alacritty.toml`, `.tmux.conf`, `nvim/lua/plugins/pluto-theme.lua` | Dotfiles push targets/Neovim tree | Terminal theme import, tmux behavior and optional Neovim palette | Hand-maintained | Dotfiles repository owns these app configs |

| File/tree | Purpose and effects |
|---|---|
| `install.sh` | Authored whole-directory installer; generates images, backs up/replaces targets, applies appearance; **not safe as a merge/update tool** |
| `scripts/render-wallpapers.sh` | Authored generation script; ImageMagick 7; overwrites tracked overlay/rendered PNGs; not run during audit |
| `scripts/install-sddm-theme.sh` | Authored root installer; replaces theme/selector after backup; does not activate SDDM service |
| `manifests/files.tsv` | Documentation mapping; matches installer roots but is not parsed by installer |
| `manifests/packages.arch.txt`, `packages.txt` | Historical dependency lists, incomplete; no lockfile |
| `third_party/Chicago95/` | Upstream attribution, source and license documentation; preserve |
| `screenshots/` | Historical screenshots; not proof of today's running state |
| `.gitignore` | Only logs and .DS_Store excluded; importer needs additional reviewed rules |
| `docs/inventory/managed-files.tsv` | Generated audit evidence; complete mapped file/link signatures, no file payloads |
| `docs/inventory/baseline.json` | Generated audit evidence; source/runtime bindings, features and test status; not a desired-state enforcement tool |

## File ownership and future edits

Do not directly edit rendered planet PNGs, generated theme adapters or bytecode as source. Theme edits begin in `themes/pluto.toml`; the independent dotfiles fallback begins in its own `themes/default.toml`. Vendor compiled cursor assets should be regenerated only through their reviewed source/build process. Pluto and dotfiles own separate application config paths; JSON is the only shared theme contract.

Pluto Neon cursors: GPL-3.0 Bibata Modern Ice 2.0.7 derivative, rebuilt by `scripts/build_neon_cursors.py` from the retained release archive. The complete Xcursor theme is managed at `assets/cursors/Pluto-Neon` -> `~/.local/share/icons/Pluto-Neon`. Normal size is 28; `config/hypr/cursor-shake.lua` samples cursor position every 40 ms and requires four reversals plus 240 px of travel within 600 ms. A shake enlarges to 84 for 1.2 seconds, then restores 28; ordinary sweeps and large warps do not trigger it. No plugin or extra daemon. Cursor env, appearance startup script, GSettings and `hyprctl setcursor` agree. Reload Hyprland after deploying the Lua files and theme; existing client apps may need reopening to pick up their client-side theme. Roll back the exact Pluto transaction, restore the former GSettings theme/size and run `hyprctl setcursor Chicago95_Standard_Cursors_Black 24`.

Joplin dropdown: `config/quickshell/JoplinMenu.qml` uses `python3 config/hypr/scripts/joplin-notes.py` to read `~/.config/joplin-desktop/database.sqlite` in SQLite read-only mode. No server credentials or network access are needed. It shows the last locally synced, decrypted, non-deleted notes; keep Joplin synced for current content. Bodies display as Markdown source. `xdg-open` delegates editing to Joplin’s registered URI handler. Deploy the menu, helper, Bar, UiState, shell, qmldir, Help and Hyprland binding together. Shared Theme tokens supply all colors and fonts. Roll back the resulting file-level Pluto transaction and reload Hyprland.

Desktop refinements: cursor normal/shake sizes are 20/60, with env/GSettings/startup values aligned. Bar start opens fullscreenLauncher; empty overview positions are transparent and disabled. ClipboardMenu.qml reads the existing CopyQ history via clipboard-history.py, supports search and checked selection, and retains no disk cache. BatteryWarning.qml displays a dismissible, slowly flashing themed overlay at <=5% on battery. `pluto-power-policy.service` independently polls sysfs every five seconds and requests logind poweroff at <=2% while discharging; `hypridle` calls the same helper with --idle after 900 seconds to suspend only on battery, respecting idle inhibitors. Unit source is config/systemd/user/pluto-power-policy.service. Dependencies: Python standard library, CopyQ, hypridle, systemd/logind, UPower and notify-send.

JoplinMenu.qml owns its local fullscreen state: F11 or Fullscreen/Restore changes PanelWindow anchors, margins and layer. It stretches to the focused monitor on Overlay while fullscreen, retaining existing notebook/search/draft state.

JoplinMenu.qml now uses FloatingWindow, with a specific org.quickshell + Pluto Joplin title rule in hyprland.lua. Its fullscreen state belongs to Hyprland. Editing motions live in JoplinVim.js; API create/update is in joplin-create.py and revision data comes from joplin-notes.py.

Current editor files: NvimEditor.qml draws the real Neovim grid; joplin-nvim.py owns the embedded process/RPC transport and joplin-nvim.lua owns Joplin buffers/write hooks/pane mappings. Deploy these with JoplinMenu.qml and qmldir. JoplinVim.js is no longer consumed.
