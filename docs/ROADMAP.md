# Pluto DE roadmap

## Current status

| Workstream | Status | Current boundary |
|---|---|---|
| Pluto spaceship desktop | Implemented and active | Existing desktop remains the default; Phase II configuration is deployed |
| Universal theme | Implemented and deployed | `themes/pluto.toml` renders Hyprland, Quickshell, Rofi, GTK, Mako and a JSON handoff. Pluto reports no managed drift after transaction `20261208-220125-eb40da6f`. |
| Dotfiles integration | Optional and partially implemented | Separate `~/src/dotfiles` has its own fallback; generated adapters for tmux, Yazi and Alacritty; Neovim consumes optional JSON. GTK graphical file explorers receive GTK selection tokens. |
| Rofi command centre | Deployed; visual inspection underway | Apps remains the direct default. Numbered Config/Web desktop entries expose searchable submenus. Rofi is open; exact Down-arrow selection still needs confirmation. |
| Quickshell launcher | Proposed next task | Native menu could match shell styling/animation more closely; retain Rofi `drun` until behavior and fallback are verified. |
| Phylogenetic environment | Proposed | No visualisation, dataset or lifecycle implemented |
| Tron-inspired world | Proposed | No renderer, scene or lifecycle implemented |
| Solar overview | Partial, dormant | Existing QML is not activated |

## Phase II completion and limits

1. Theme source and deterministic generated adapters are in place. The TOML palette preserves the original application-specific Pluto values where they were found. Terminal ANSI colors are newly defined because no prior Alacritty config existed. Semantic references connect accent/selection/border and terminal ANSI tokens.
2. Dotfiles remains an independent repo and can fall back to its own TOML. Script operations default to dry-run. The dotfiles adapters are not yet pushed to live.
3. Rofi opens in `drun`; users can type app names immediately. Config and Web appear as pinned desktop entries. Rofi was launched in the session; inspect Down-arrow selection and submenu behavior before further polishing.
4. tmux retains Ctrl+B, vi pane navigation, splitting, resizing, mouse support and vi copy mode; clipboard copy uses `wl-copy` when available and falls back to the tmux buffer.

## Safest next task

Inspect the open Rofi menu and verify Config/Web navigation. If styling or effects remain mismatched, build a native Quickshell launcher additively and keep Rofi as the app-search fallback until the new path is validated.

The Pluto JSON export is live. The new Rofi launcher is open for inspection. After confirming its navigation, the next optional feature task is an additive Quickshell launcher prototype that keeps Rofi as the immediate-search fallback. Review the dotfiles working tree and run a target-specific `push_files.sh theme` preview before applying dotfiles adapters. Keep both histories separate and do not stage pre-existing unrelated dirty/untracked user files.

## Future direction

- Expand adapters only when a real application consumer exists; keep platform-specific tokens explicit.
- Consider GTK application styling, notifications and terminal palette after validating in representative apps.
- Prototype additional desktop experiences in isolated opt-in renderers with bounded GPU use and a clear return path to Pluto. Do not activate Phylogeny/Tron as part of routine theme work.
