# PlutoDE Hyprland

Pluto DE is a personal Hyprland and Quickshell desktop derived from the interaction design of PlutoDE i3. It combines Alt-based window controls, ten planetary workspaces, a procedural starfield, a retro grey/teal shell, and Chicago95 application styling.

**Deployment status:** repository and live configurations have been reconciled into Git, and the requested keybinding, planet sizing and bar placement updates are managed as reviewed file-level changes. Live files remain independent copies. `pluto` provides a plan/apply interface and stores its baseline and recovery journal under `~/.local/state/pluto`.

## Desktop

- Hyprland uses Lua configuration and the dwindle layout; the live machine runs 0.57.2.
- Quickshell 0.3.2 renders the animated starfield, workspace planets, a 32-pixel top bar, a conditional dock, and the cockpit, calendar, audio, Tailscale, Codex and help interfaces.
- Workspaces 1–9 are Mercury, Venus, Earth, Mars, Jupiter, Saturn, Uranus, Neptune and Pluto; 10 is Sol. Sol shows the procedural background without a planet.
- Alt controls navigation, movement, workspaces, fullscreen, floating, resizing, clipboard history and screenshots. See the [hotkey reference](docs/HOTKEYS.md).
- The shell palette remains `#a8a8a8`, `#ffffff`, `#808080`, `#000000`, `#008080`, `#909090`, `#d0d0d0` and `#800000`, with square raised/sunken controls. Rofi, GTK and cockpit-specific colours have separate definitions.
- Quickshell draws transparent planet assets over a procedural starfield. Hyprpaper runs underneath as a static fallback. Original photographs and generated overlays/renderings are retained.
- The cockpit groups network, Bluetooth, sound, brightness, media, battery and system actions. Logout uses Hyprland's built-in exit dispatch. Night Light still calls `hyprsunset`, which is not installed; no dependency was added.
- The deployed dock and file-manager MIME defaults select Nautilus. PlutoYazi opens through separate hotkeys. The optional SDDM theme is installed but inactive: this machine logs in through Ly.

## Installation

Read [deployment and recovery](docs/DEPLOYMENT.md) first. The historical dependency manifests are useful starting points, but are incomplete; consult the [dependency audit](docs/ARCHITECTURE.md#dependencies). The advertised baseline is Hyprland 0.56+ and Quickshell 0.3.1+; validate the actual installed versions before deployment.

The legacy installer is retained for fresh installations, but it replaces whole roots and is not the update path for this existing desktop. For managed file-level work use `pluto`:

```bash
./install.sh --dry-run --non-interactive
```

`./pluto status` and `./pluto diff` are read-only. `deploy` and `import` first write a plan; review it and its diff, then apply with `--apply`. Managed files/links are handled individually, concurrent changes are refused, snapshots are retained in private state, and `rollback` accepts a completed deployment transaction ID. No command reloads the desktop, installs packages, commits or pushes.

The `pluto` manager is an initial implementation: generated assets and machine override layering are not handled yet. See [deployment documentation](docs/DEPLOYMENT.md) for its workflow and limits.

The optional `scripts/install-sddm-theme.sh` requires root and replaces SDDM theme/config paths after backups. It does not switch the active display-manager service. Theme source attribution and licenses remain in [third_party/Chicago95](third_party/Chicago95/README.md).

## Everyday development

1. Read [AGENTS.md](AGENTS.md), then the relevant architecture/file documentation.
2. Check `git status --short --branch` and `./pluto status`; review source/live differences. Keep machine state and credentials out of Git.
3. Make a small repository change that preserves existing features. Import intentional live-only customizations through a reviewed `pluto import` plan.
4. Run `./pluto doctor` and review [non-disruptive checks](docs/TROUBLESHOOTING.md#before-deployment). Update documentation, changelog and hotkey reference as applicable.
5. Generate a `pluto deploy --plan /tmp/pluto-plan.json` plan for selected paths, inspect `pluto diff`, then explicitly apply the reviewed plan. The manager does not reload services or push commits.

## Documentation

| Document | Use |
|---|---|
| [Architecture](docs/ARCHITECTURE.md) | Components, startup, communication and dependencies |
| [Hotkeys](docs/HOTKEYS.md) | Concise desktop and configured application shortcuts |
| [Files](docs/FILES.md) | Repository/live mapping, ownership, generated files and reload requirements |
| [Visual layers](docs/VISUAL_LAYERS.md) | Rendering order and which file changes each visual |
| [Deployment](docs/DEPLOYMENT.md) | Legacy installer, file-level `pluto` workflow, backups and recovery |
| [Troubleshooting](docs/TROUBLESHOOTING.md) | Read-only diagnostics, validation and recovery |
| [Audit](docs/AUDIT.md) | Severity-ranked findings, history, uncertainty and audit scope |
| [Changelog](CHANGELOG.md) | Reviewed project changes and conventions |

The audit documentation distinguishes observed runtime state, source-derived behaviour and proposals from this implementation.
