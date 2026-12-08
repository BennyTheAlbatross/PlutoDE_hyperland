# Changelog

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
