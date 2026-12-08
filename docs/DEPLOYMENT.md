# Deployment and source of truth

[Overview](../README.md) · [Files](FILES.md) · [Troubleshooting](TROUBLESHOOTING.md) · [Audit](AUDIT.md) · [Roadmap](ROADMAP.md)

## Current repository and live state

The canonical Pluto checkout is `/home/boon/plutoDE-hyprland`, branch `main`, at `8ae9e99` (`Reconcile PlutoDE live configuration`). It already contained uncommitted documentation work from Phase I when Phase II began; those edits were preserved. The local `origin/main` was fetched before the Phase II commit and remains at `74df05f`.

Live Hyprland and Quickshell files under `~/.config` are independent copies, not symlinks to this repository. After Phase II deployment, `./pluto status` reports all 16,824 manifest-owned files and links equal. The current transaction is `20261208-220125-eb40da6f`; its private snapshots and journal are under `~/.local/state/pluto`. Editing `config/...` changes repository source only; editing `~/.config/...` changes live input only. Use `pluto import` or `pluto deploy` with an exact reviewed plan to move changes between them.

## Which scripts copy configuration?

### Pluto DE repository

There is **no** `push_files.sh` or `pull_files.sh` in this repository. The current repository includes:

| Tool | Scope and behaviour | Safety/recovery |
|---|---|---|
| `./pluto deploy` | Copies explicitly managed files/links from this checkout to live paths. Writes a plan first; apply requires that plan and unchanged preconditions | Per-file atomic replacement, private snapshots and a transaction journal. No automatic reload. Multi-file operation is not atomic; rollback applies to completed deploy transactions |
| `./pluto import` | Copies selected live files into their repository paths from an explicit plan | Refuses implicit deletion and checks both sides against the plan. It does not have a dedicated import rollback command; saved copies remain in the private object store |
| `./pluto status`, `diff`, `doctor` | Read-only state, differences and checks | Desktop bus/socket checks may report unknown outside the active session |
| `install.sh` | Legacy whole-root installation for fresh targets; handles 11 roots from hard-coded calls, not by reading the manifest | Has `--dry-run`, and backs up each existing target before removing and replacing the entire target. No transaction or built-in rollback; regeneration can alter tracked wallpaper outputs |

`./pluto` reads `manifests/deployment.json`; the legacy installer instead uses its hard-coded calls and `manifests/files.tsv` is descriptive only for that installer. The two mechanisms must not be treated as interchangeable.

### Separate dotfiles repository

`~/src/dotfiles/push_files.sh` and `pull_files.sh` exist in a **different Git repository**. It was `master` two commits ahead of its local `origin/master` tracking ref, with user edits to README/scripts/starship and untracked Bash, install helper and Neovim configuration. Those changes were preserved; Phase II added targeted theme and Alacritty integration files and edited tmux/push/pull scripts.

The scripts accept `all`, individual groups (`nvim`, `yazi`, `starship`, `bash`, `zsh`, `tmux`, `alacritty`) or `theme`. The default mode is `--dry-run`; `--apply` writes only when a target is absent or identical, and stops on a differing existing config. `--force` is available for reviewed push replacements and snapshots old files/directories under `~/.local/state/dotfiles/backups/`. Pull snapshots the repository destination and refuses to write a Git-dirty target. Both merge directories without deleting stale destination files. Pull excludes generated `yazi/theme.toml` and does not copy installed helpers from `~/.local/bin` back to `yazi/scripts`.

Both scripts pass `bash -n`. Only dry-run and syntax validation were used; no live dotfiles deployment or import was performed. Push has per-target conflict refusal and optional snapshot-backed force; pull checks each destination for Git dirt and snapshots before copying. The scripts are not multi-file transactions: an error can occur after an earlier group was copied. Review each dry-run and target-specific Git diff before `--apply`; use the timestamped snapshot directory for manual recovery. Missing sources warn and skip.

### Theme source and adapter workflow

Pluto appearance source: `themes/pluto.toml`. Validate and render repository adapters:

```bash
python3 scripts/pluto_theme.py validate
python3 scripts/pluto_theme.py render
python3 scripts/pluto_theme.py render --check
```

To draft another theme, copy `themes/pluto.toml` to `themes/<name>.toml`, set `name`, then edit semantic tokens. A palette value may refer to another token as `"$primary"`; ANSI slots can also reference `$primary` or `$accent`. Validate and render the candidate with `--source themes/<name>.toml`, inspect the generated diff, then switch back by rendering `themes/pluto.toml`. Each replaced generated file is saved under `~/.local/state/pluto-theme/render-backups/<timestamp>/` first. New theme experiences are not included.

For Pluto deployment, create a plan for the exact generated/source files shown by `./pluto status`, inspect it and its diff, then apply the reviewed plan. Include `config/hypr/hyprland.lua` whenever changing which generated theme values it consumes. The manager refuses to import paths listed in `manifests/deployment.json` as generated outputs. It does not reload any desktop process.

The Phase II plan `/tmp/pluto-phase2-deploy-plan-v3.json` had 19 operations, 10 creates, 9 replacements and no deletions. It is now applied as `20261208-220125-eb40da6f`; do not reapply the stale plan. To roll it back, plan `./pluto rollback 20261208-220125-eb40da6f --plan /tmp/pluto-phase2-rollback-plan.json`, review the diff, then apply with `./pluto rollback --apply /tmp/pluto-phase2-rollback-plan.json`.

Optional dotfiles adapters read `~/.config/plutode/theme.json`; without it, their default comes from `~/src/dotfiles/themes/default.toml`:

```bash
cd ~/src/dotfiles
./push_files.sh theme                 # preview
./push_files.sh theme --apply         # write generated app theme adapters
python3 scripts/apply_theme.py --check
```

Deploy dotfiles components only after reviewing their individual previews. The new tmux source differs from the live copy, so after review it needs `./push_files.sh tmux --force`; this stores a backup. The Alacritty entry point can use `./push_files.sh alacritty --apply` if its target is absent. Review Yazi and Neovim differences independently before choosing `--apply` or `--force`.

Dotfiles rollback is separate from Pluto's transaction journal. `python3 scripts/apply_theme.py --rollback` restores the latest adapter generation if those files were not subsequently changed. For push copies, restore the exact paths from the timestamped `~/.local/state/dotfiles/backups/` directory. Generated `yazi/theme.toml` is deliberately excluded from pull; edit the Pluto TOML or dotfiles fallback source, not that live output. The Alacritty dotfiles entry point imports its generated palette. Theme application does not restart Alacritty, tmux, Yazi or Neovim; new launches/source reloads consume the new files. Hyprland needs `hyprctl reload` after a reviewed Lua deploy; GTK apps need reopening; Mako supports `makoctl reload`. No reload was performed.

### Legacy Pluto installer details

`install.sh` validates a non-root absolute target, asks for confirmation unless dry-run or noninteractive, runs the wallpaper generator outside dry-run, then backs up each existing destination with `cp -a`, removes that entire destination with `rm -rf`, and copies or symlinks the repository root. For the current home it then runs `appearance.sh`, changing GSettings, MIME defaults and cursor state. It prints reload suggestions but does not execute them. The backup is useful evidence, not a transactional rollback. Whole-directory symlink mode makes live files respond directly to repository changes.

The separate privileged SDDM installer also backs up then replaces its theme root and writes an SDDM selector. It does not change the active Ly login manager. Do not use either legacy installer for routine updates to this live desktop.

## Backups and recovery

| Mechanism | Location | Limits |
|---|---|---|
| `pluto` state | `~/.local/state/pluto/` | Mode-restricted baseline, content objects and transaction journals. Rollback accepts completed deployment transactions, not dotfiles-script copies |
| Audit preservation snapshot | `~/.local/state/PlutoDE-Hyprland/backups/implementation-20261206-172051/` | Repository and managed live snapshot from before the requested changes |
| Legacy installer copies | `~/.local/state/PlutoDE-Hyprland/backups/<timestamp>/` | Per-root copies; a copied symlink may preserve a link rather than a resolved content snapshot |
| Older desktop backups | `~/boon_BACKUPS/{hypr,quickshell,kitty,sway}` | Historical configs; not necessarily compatible with the current desktop |
| Separate dotfiles Git | `~/src/dotfiles` | Independent history; preserve pre-existing uncommitted/untracked work. Push/pull snapshots under `~/.local/state/dotfiles/backups/` |

For Pluto-managed files, plan rollback with `./pluto rollback <transaction-id> --plan /tmp/rollback.json`, inspect the exact reverse operations, then explicitly apply that plan. Save the current version before recovery; do not assume an old complete-directory backup is newer or more complete.

## Safe optional integration with dotfiles

Keep the repositories separate and make integration opt-in. Pluto currently depends on Alacritty and the Yazi executable for its Yazi hotkeys; its deployment manifest does not own `~/.config/yazi`, Neovim, tmux, Starship or shell startup files. The Yazi configuration and helper sources are owned by `~/src/dotfiles` today.

For a future integration, give the dotfiles repository its own explicit ownership manifest and expose only selected groups such as `yazi` or `nvim` through a Pluto adapter. The adapter should call neither repository's broad `all` operation implicitly. It should show a per-file plan and diff, check both Git worktrees, snapshot destinations, refuse conflicts, and offer a reverse plan. Do not make desktop startup, a theme switch, or a Pluto deployment silently write into the separate repository. Preserve its current modifications and untracked files.

Shared appearance should cross the repository boundary through a versioned theme-token contract and generated application outputs, not by copying entire repos or sourcing arbitrary shell configuration. See [visual/theme architecture](VISUAL_LAYERS.md#theme-ownership) and the [roadmap](ROADMAP.md).

## Current `pluto` workflow

```bash
./pluto status
./pluto diff --select config/quickshell/Bar.qml
./pluto deploy --select config/quickshell/Bar.qml --plan /tmp/pluto-plan.json
# Review the plan and diff before applying:
./pluto deploy --apply /tmp/pluto-plan.json
```

`deploy` and `import` do not reload services, run appearance scripts, regenerate wallpapers, install dependencies, commit or push. Plan/apply protects the named file operations from intervening edits but does not provide whole-release atomicity. Review each script, generated asset and runtime action separately. Use the [pre-deployment checklist](TROUBLESHOOTING.md#before-deployment).
