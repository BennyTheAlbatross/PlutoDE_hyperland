# Pluto DE roadmap

## Current status

| Workstream | Status | Current boundary |
|---|---|---|
| Pluto spaceship desktop | Implemented and active | Existing desktop remains the default; Phase II configuration is deployed |
| Universal theme | Implemented and deployed | `themes/pluto.toml` renders Hyprland, Quickshell, Rofi, GTK, Mako and a JSON handoff. Pluto reports no managed drift after transaction `20261208-220125-eb40da6f`. |
| Dotfiles integration | Optional and partially implemented | Separate `~/src/dotfiles` has its own fallback; generated adapters for tmux, Yazi and Alacritty; Neovim consumes optional JSON. GTK graphical file explorers receive GTK selection tokens. |
| Rofi command centre | Deployed | Apps remains direct default; Config and Web entries are available as XDG desktop actions. Interactive ordering remains a separate verification item. |
| Quickshell launcher | Deployed and active | Super+Space opens Apps with up to three recent apps; Config switches to a searchable repository/configuration list. Rofi remains Alt+Space. |
| Phylogenetic environment | Proposed | No visualisation, dataset or lifecycle implemented |
| Tron-inspired world | Proposed | No renderer, scene or lifecycle implemented |
| Solar overview | Partial, dormant | Existing QML is not activated |

## Phase II completion and limits

1. Theme source and deterministic generated adapters are in place. The TOML palette preserves the original application-specific Pluto values where they were found. Terminal ANSI colors are newly defined because no prior Alacritty config existed. Semantic references connect accent/selection/border and terminal ANSI tokens.
2. Dotfiles remains an independent repo and can fall back to its own TOML. Script operations default to dry-run. The dotfiles adapters are not yet pushed to live.
3. Rofi opens in `drun`; users can type app names immediately. Phase III places Config/Web entries under XDG's user application directory. Submenu script routes have isolated tests; on-session row order and keyboard interaction remain unverified.
4. tmux retains Ctrl+B, vi pane navigation, splitting, resizing, mouse support and vi copy mode; clipboard copy uses `wl-copy` when available and falls back to the tmux buffer.

## Safest next task

Verify Rofi's Apps/Config/Web order and the native launcher's application/config opening paths in the desktop session. The compact launcher now loads live; the computer-control surface cannot capture the native desktop for visual confirmation.

The Pluto JSON export and Quickshell launcher are live. The dotfiles working tree contains unrelated user changes; keep it separate and do not stage those files.

## Future direction

- Expand adapters only when a real application consumer exists; keep platform-specific tokens explicit.
- Consider GTK application styling, notifications and terminal palette after validating in representative apps.
- Prototype additional desktop experiences in isolated opt-in renderers with bounded GPU use and a clear return path to Pluto. Do not activate Phylogeny/Tron as part of routine theme work.
