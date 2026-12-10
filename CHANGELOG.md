# Changelog

## 2026-12-10 — Desktop applets and embedded Neovim

- Added a themed Joplin notebook/note browser in a normal floating window, toggled by Alt+P and managed by standard compositor movement/fullscreen controls.
- Embedded a real Neovim process with the user configuration, native editing/commands, Joplin API-backed create/update, revision checks and save-failure protection. Ctrl+Alt+H/L/W handles outer pane focus; Ctrl+W stays native to Neovim.
- Added a themed CopyQ-backed clipboard applet and changed the Start button to open the full-screen app grid. Empty solar-overview positions stay blank.
- Reduced cursor sizes to 20/60 px (normal/shake) and aligned startup settings.
- Enabled battery-only suspend after 15 idle minutes, a large 5% warning and a 2% shutdown policy; documented the separate UPower system setting.
- Added Neon/Classic theme adapters, launcher and cursor sources/assets, dependencies, and deployment/recovery documentation from the accumulated desktop work.
- Rolled back the experimental native workspace-drag bridge after a reload-loop failure. Its source is marked disabled, build products are ignored, and it has no deployment entry or autoload hook.


## Unreleased — Phase III native command centre

### Added

- Activated the registered Quickshell `AppLauncher` in the repository shell source with desktop-entry search, icons, keyboard/mouse selection and launch behavior. Super+Space calls its IPC target; a bounded guard preserves the existing Super-release cockpit action.
- Added a searchable Config mode with direct repository, dotfiles, application-configuration, documentation and deployment-script entries.
- Added a three-item recent-app area, seeded from Hyprland focus history and persisted launcher selections in Quickshell's per-shell state.

### Fixed

- Moved the Pluto Config/Web desktop-entry deployment target to the XDG user application directory so Rofi `drun` can discover the entries. Corrected their portable launch commands and enabled sorting for the numbered top entries.
- Fixed the launcher `search` field scope error that prevented its `open()` handler from showing the interface.

### Changed

- Reshaped the native launcher into a compact top-centred search bar. The recent-app list appears by default; Config exposes searchable entries below the same bar.
- Tightened desktop spacing further: the Quickshell bar is 24 px, Hyprland gaps are 6 px inside/3 px outside, and command-centre frames, padding and control spacing are slimmer.

### Validation and deployment

- Initial source checks and isolated launcher tests are recorded above; interactive Rofi ordering remains unverified. On 2026-12-08/09, reviewed `pluto` plans deployed the launcher binding and Quickshell component in targeted transactions `20261208-232621-512f8952`, `20261208-234052-8d8eb4df`, `20261208-234628-78aaed1b` and `20261208-235931-9cda0d75`. Hyprland was reloaded for the binding; Quickshell hot-reloaded the QML. The launcher IPC target opened successfully after the QML scope fix, and the latest log showed `Configuration Loaded` without a launcher QML error. The native desktop could not be visually inspected through the computer-control surface.

## Unreleased — Phase II theme, dotfiles and command centre

### Added

- Versioned `themes/pluto.toml` and a standard-library validator/renderer for Quickshell, Hyprland, Rofi, GTK and the optional JSON theme handoff.
- Optional dotfiles theme fallback and adapters for Yazi, Alacritty, tmux and Neovim. tmux retains Ctrl+B, adds vi copy selection and conditional Wayland clipboard output, and keeps mouse/pane/split/resize behavior.
- Pinned Rofi Config and Web actions while preserving direct application search. Config opens repository sources in Neovim/terminal; Web submits one URL-encoded Brave search.
- Targeted dotfiles push/pull dry-run, conflict refusal, snapshot and generated-Yazi-theme exclusion behavior.

### Changed

- Appearance colors in the connected components now derive from the theme source. Functional keybindings and desktop behavior remain separate.
- Added menu and tmux navigation to the hotkey references.

### Validation and deployment

- Syntax and generated-output checks passed, and the 19-file plan deployed under transaction `20261208-220125-eb40da6f`; Hyprland reloaded successfully. Rofi opened through the installed Wayland backend. Dotfiles adapters remain source-only. The Git commit/push is pending.

Record user-visible behaviour, architecture, dependencies, deployment and recovery implications. Use dated entries with Added/Changed/Fixed/Removed sections as needed. Link detailed findings; state validation and whether deployment occurred. Never describe a proposal as an implemented fix. Intentional feature removal requires an explicit entry and authorization.

## Unreleased — post-audit reconciliation

### Changed

- Imported reviewed portable live Quickshell/Hyprland changes and live-only idle, launcher, overview, Cava and drawer files into Git; caches, bookmarks and local overrides remain excluded.
- Alt+Shift+arrow now moves tiled windows directionally and nudges floating windows by 20 pixels. The three-finger horizontal workspace gesture is preserved.
- Capped starfield planet overlays to screen-aware limits in `starfield.lua` and `Background.qml`.
- Moved focused-app controls from the left bar group into the centered cluster.
- Repaired logout actions to use Hyprland's exit dispatch and corrected Brave's desktop ID.
- Added the initial `pluto` plan/apply interface and updated deployment documentation.
- Added `.gitignore` protections for local overrides, environment files, private key containers and Python caches.

### Recovery and validation

- The pre-implementation full managed snapshot remains at `/home/boon/.local/state/PlutoDE-Hyprland/backups/implementation-20261206-172051`; `pluto` also snapshots each applied file transactionally under `~/.local/state/pluto`.
- No packages were installed and no changes were pushed. Component reloads are scoped to validated configuration changes.
- Hyprland reload returned successfully; Quickshell was restored and logged `Configuration Loaded`. The current shell still emits its existing Qt 6.12.0/6.12.1 compatibility warning.

## Unreleased — next-phase audit, 2026-12-08

### Added

- Roadmap distinguishing the active Pluto desktop, partial integrations and proposed theme, Rofi and multi-experience work.
- Audit of the separate dotfiles push/pull scripts and a cross-repository integration proposal.
- Theme ownership map identifying the Quickshell-only palette and the independent GTK, Rofi, Hyprland, wallpaper and SDDM appearance sources.

### Validation and deployment

- Read-only source review and `bash -n` on the separate dotfiles scripts. Neither script was run. No live configuration, dependency, runtime or adjacent repository was changed; no deployment or commit was made.

## Unreleased — 2026-12-06 architectural audit

### Added

- Architecture, visual-layer, file-map, hotkey, deployment, troubleshooting and audit documentation.
- Root coding-agent preservation rules and machine-readable audit evidence.
- Proposed Git-canonical deployment and six-command management contract, pending review.

### Changed

- README corrected to distinguish repository defaults from the live installation, incomplete dependencies, inactive components and the installer's whole-directory replacement semantics.

### Validation and deployment

- Both Hyprland configurations passed the installed compositor's verification mode. Live compositor reported no configuration errors; all 87 live binding identities matched the runtime inventory, without duplicates.
- Shell/Lua/Python syntax checks passed for the inspected first-party scripts. QML linting was partly inconclusive; see [AUDIT](docs/AUDIT.md).
- Documentation only. No configuration, installer, script, package, service, binding or runtime behaviour changed. No deployment, commit or push was performed.

## 2026-12-04 — existing repository history

- `74df05f1f83cbfc2af485fb7be67456e7272048e` — “Initial PlutoDE Hyprland project.” This is the only commit in the local repository and its reflogs at audit time.
- Earlier evolution survives in dated local installer backups, a separate i3 repository and live files. File modification dates are not a substitute for version history. See [historical findings](docs/AUDIT.md#historical-functionality-and-lost-hotkeys).

## 2026-12-09 — Pluto Neon (prepared)

- Unified navy/cyan/violet palette, opaque defaults, flat shell controls, and generated line icons.
- Expanded GTK3/4 surfaces and state colors; matching Rofi, Mako, starfield and visualizer tokens.
- Prepared independent Yazi/tmux/Alacritty/Starship and Neovim syntax/status adapters.
- Prepared a reviewed file-level deployment plan and a design specimen; no live deployment or reload performed. See Visual Layers for validation limits and recovery.

Restored vertical three-finger gestures: up calls the launcher, down calls the overview. `SolarOverview` is instantiated by `shell.qml` and exposes `overview open/close/toggle` IPC; popup state changes also close its animation. These functional settings are shared across themes. Deploy only `hyprland.lua`, `shell.qml`, and `SolarOverview.qml`; reload Hyprland and let Quickshell watch reload. Revert using the resulting Pluto transaction rollback.

Swipe up uses the restored full-screen PROGRAMS grid (`FullscreenLauncher.qml`, IPC `fullscreenLauncher`); Super+Space retains compact search. The full-screen grid has independent popup state and the original categories.

Vertical gestures reverse to dismiss: swipe down closes the full-screen app grid; swipe up closes the overview. With neither open, up opens the grid and down opens the overview. Repeating the opening direction keeps that view open.

Pluto Neon cursors: GPL-3.0 Bibata Modern Ice 2.0.7 derivative, rebuilt by `scripts/build_neon_cursors.py` from the retained release archive. The complete Xcursor theme is managed at `assets/cursors/Pluto-Neon` -> `~/.local/share/icons/Pluto-Neon`. Normal size is 28; `config/hypr/cursor-shake.lua` samples cursor position every 40 ms and requires four reversals plus 240 px of travel within 600 ms. A shake enlarges to 84 for 1.2 seconds, then restores 28; ordinary sweeps and large warps do not trigger it. No plugin or extra daemon. Cursor env, appearance startup script, GSettings and `hyprctl setcursor` agree. Reload Hyprland after deploying the Lua files and theme; existing client apps may need reopening to pick up their client-side theme. Roll back the exact Pluto transaction, restore the former GSettings theme/size and run `hyprctl setcursor Chicago95_Standard_Cursors_Black 24`.

The pointer hides after five seconds without movement (`cursor.inactive_timeout = 5`) and reappears on pointer movement.

Three-finger horizontal swipes now slide one numbered workspace per swipe: left advances, right goes back, including empty workspaces, wrapping 10 to 1 and 1 to 10. Only workspace compositor animations are enabled. The top overview slides down to open/up to close; the bottom app grid slides up to open/down to close. Vertical gestures bypass shortcut inhibitors.
