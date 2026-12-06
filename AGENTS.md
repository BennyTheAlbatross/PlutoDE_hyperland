# Pluto DE development rules

## Read before editing

Read [README.md](README.md), [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md), [docs/FILES.md](docs/FILES.md) and [docs/AUDIT.md](docs/AUDIT.md). Read [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/VISUAL_LAYERS.md](docs/VISUAL_LAYERS.md) for affected components; read [docs/HOTKEYS.md](docs/HOTKEYS.md) before touching input handling.

The canonical project checkout on the audited machine is `/home/boon/plutoDE-hyprland`. Live configurations under `~/.config/hypr` and `~/.config/quickshell` are independent copies managed file-by-file through `./pluto` and `manifests/deployment.json`. Determine current drift before editing. Files in `~/src/dotfiles`, `~/PlutoYazi` and `~/plutoDE-i3` belong to separate projects; do not overwrite or import them wholesale.

## Mandatory preservation rules

- Check Git status and the affected diff before changes. Preserve uncommitted and untracked work, including work in adjacent repositories.
- Identify the canonical configuration file and the actual live consumer. Never assume a repository edit changes the running desktop, or that a live edit is recorded in Git.
- Inspect existing functionality, callers, startup paths, scripts and configuration before implementing new functionality.
- A feature request is not permission to remove unrelated functionality. Never silently remove, replace or disable existing features.
- Never overwrite unrelated configuration sections. Prefer small, targeted changes and preserve user customizations.
- Check all relevant submaps, modifiers, key/mouse flags, shell shortcuts and the running `hyprctl -j binds` inventory before adding or modifying bindings. Do not automatically restore historical shortcuts.
- Do not edit generated files directly unless explicitly required. Change their source and review regeneration separately. Wallpaper regeneration changes tracked assets; caches, state and logs are not sources.
- Validate syntax, dependencies, assets, links, feature preservation and live drift before deployment. Follow [the validation procedure](docs/TROUBLESHOOTING.md#before-deployment); a parser pass alone does not establish functionality.
- Update architecture, dependencies, deployment and behaviour documentation when those change. Update `docs/HOTKEYS.md` whenever bindings change, and reconcile the separately maintained `Help.qml` text.
- Record intentional feature removals explicitly, with user authorization and their effects. Do not silently regenerate an inventory to hide removals.
- Explain how each change can be reverted, including which repository revision, live snapshot and component-specific reload are needed. Do not use blanket resets or directory replacement as routine recovery.
- Obtain approval before destructive operations, major architectural changes or dependency replacements. Do not push without explicit authorization.
- Obtain approval before applying repository changes to the live runtime unless the user has explicitly requested deployment. Preparing plans, diffs, documentation and read-only checks does not require deployment approval.
- Never run `install.sh`, wallpaper regeneration, `appearance.sh`, SDDM installation, reloads or component restarts as a validation shortcut. `install.sh` removes whole target directories after backup; it can erase live-only functionality.
- Do not commit credentials, clipboard contents, session transcripts, network identities, machine-specific mounts, generated runtime state or backup archives. Inspect file names and sanitized results instead of exposing secret contents.

## Scope of the audit baseline

The initial December 2026 audit recorded 84 repository bindings and 87 live bindings. Reconciliation has since imported the opacity controls and live audio visualizer; the deployed compositor still reports 87 binding identities. The machine-readable inventory under `docs/inventory/` is a historical regression baseline, not an installer manifest or permission to replace files. Do not silently regenerate it to hide removals.

The `./pluto status/diff/deploy/import/rollback/doctor` interface is implemented. Its file-level ownership and limitations are documented in [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md); do not use the legacy whole-directory installer for routine updates.
