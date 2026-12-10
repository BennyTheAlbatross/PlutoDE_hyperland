# Deployment and source of truth

[Overview](../README.md) · [Files](FILES.md) · [Troubleshooting](TROUBLESHOOTING.md) · [Audit](AUDIT.md) · [Roadmap](ROADMAP.md)

## Current repository and live state

The canonical Pluto checkout is `/home/boon/plutoDE-hyprland`, branch `main`, at Phase II commit `c6df08f` on `origin/main`; Phase III changes described here are uncommitted. Phase I documentation work was preserved and included in that commit.

Live Hyprland and Quickshell files under `~/.config` are independent copies, not symlinks to this repository. After Phase II deployment, `./pluto status` reports all 16,824 manifest-owned files and links equal. The current transaction is `20261208-220125-eb40da6f`; its private snapshots and journal are under `~/.local/state/pluto`. Editing `config/...` changes repository source only; editing `~/.config/...` changes live input only. Use `pluto import` or `pluto deploy` with an exact reviewed plan to move changes between them.

Phase III source work is not deployed. `./pluto status` reports seven repository changes and two conflicts caused by moving the Rofi desktop entries from the nonstandard `~/.config/rofi/applications` directory into the XDG user application directory at `~/.local/share/applications/plutode`. The old copies are left in place; no deletion is planned. Rofi `drun` consumes desktop entries from XDG application locations, so the former config subdirectory did not make those pinned entries discoverable. The exact nine-operation Phase III plan is `/tmp/pluto-phase3-deploy-plan-final.json`; `--reconcile` is required for the two new XDG paths because their managed target changed. The plan has no deletes and has not been applied.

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

`~/src/dotfiles/push_files.sh` and `pull_files.sh` exist in a **different Git repository**. Phase II commit `eacd7e9` was pushed to `origin/master` over SSH. The local `origin/master` tracking ref may still point at `02eba42` because the final push used the remote URL directly; the unrelated README, Starship, Bash, install helper and Neovim work remains in the working tree and was not included.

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

The Phase II plan `/tmp/pluto-phase2-deploy-plan-v3.json` had 19 operations, 10 creates, 9 replacements and no deletions. It is applied as `20261208-220125-eb40da6f`; do not reapply that stale plan. To roll it back, plan `./pluto rollback 20261208-220125-eb40da6f --plan /tmp/pluto-phase2-rollback-plan.json`, review the diff, then apply with `./pluto rollback --apply /tmp/pluto-phase2-rollback-plan.json`.

Phase III plan/apply will cover only the native launcher QML/state, the Super+Space binding, the corrected Rofi actions and the XDG desktop-entry destination. The source can be reviewed without deployment. After approval, create/review the exact plan, apply it, reload Hyprland, and allow Quickshell's watched `shell.qml`/QML to reload; verify `qs ipc show`, active bindings, and launcher behavior. A deploy transaction rollback reverses the selected file operations but does not reload services. Do not remove the preserved old `~/.config/rofi/applications` copies during this work.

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

Restored vertical three-finger gestures: up calls the launcher, down calls the overview. `SolarOverview` is instantiated by `shell.qml` and exposes `overview open/close/toggle` IPC; popup state changes also close its animation. These functional settings are shared across themes. Deploy only `hyprland.lua`, `shell.qml`, and `SolarOverview.qml`; reload Hyprland and let Quickshell watch reload. Revert using the resulting Pluto transaction rollback.

Swipe up uses the restored full-screen PROGRAMS grid (`FullscreenLauncher.qml`, IPC `fullscreenLauncher`); Super+Space retains compact search. The full-screen grid has independent popup state and the original categories.

Pluto Neon cursors: GPL-3.0 Bibata Modern Ice 2.0.7 derivative, rebuilt by `scripts/build_neon_cursors.py` from the retained release archive. The complete Xcursor theme is managed at `assets/cursors/Pluto-Neon` -> `~/.local/share/icons/Pluto-Neon`. Normal size is 28; `config/hypr/cursor-shake.lua` samples cursor position every 40 ms and requires four reversals plus 240 px of travel within 600 ms. A shake enlarges to 84 for 1.2 seconds, then restores 28; ordinary sweeps and large warps do not trigger it. No plugin or extra daemon. Cursor env, appearance startup script, GSettings and `hyprctl setcursor` agree. Reload Hyprland after deploying the Lua files and theme; existing client apps may need reopening to pick up their client-side theme. Roll back the exact Pluto transaction, restore the former GSettings theme/size and run `hyprctl setcursor Chicago95_Standard_Cursors_Black 24`.

Joplin dropdown: `config/quickshell/JoplinMenu.qml` uses `python3 config/hypr/scripts/joplin-notes.py` to read `~/.config/joplin-desktop/database.sqlite` in SQLite read-only mode. No server credentials or network access are needed. It shows the last locally synced, decrypted, non-deleted notes; keep Joplin synced for current content. Bodies display as Markdown source. `xdg-open` delegates editing to Joplin’s registered URI handler. Deploy the menu, helper, Bar, UiState, shell, qmldir, Help and Hyprland binding together. Shared Theme tokens supply all colors and fonts. Roll back the resulting file-level Pluto transaction and reload Hyprland.

Joplin deployment transaction: `20261210-204322-cc2226d3` (eight selected file operations). Hyprland reloaded and Quickshell restarted to register the new IPC target. Roll back with a reviewed `./pluto rollback 20261210-204322-cc2226d3 --plan /tmp/joplin-rollback.json`, then apply that plan and reload the affected components.

Notebook tab update: transaction `20261210-204959-11a02d28` changes only JoplinMenu.qml and joplin-notes.py. Restore through a reviewed Pluto rollback plan for that transaction, then restart Quickshell. Tabs use all local decrypted, non-deleted folders, including empty ones.

Desktop refinements deployed as transaction `20261210-211035-d39262eb` (18 selected files); the clipboard stdin transport follow-up is transaction `20261210-211221-6a99ffaa`. Both user services (`hypridle`, `pluto-power-policy`) were enabled and started; Hyprland was reloaded and Quickshell restarted. The new note API was authenticated, note creation exercised against a local test endpoint without adding a real note, and battery branches tested without suspending or powering off. Live logind reports suspend and poweroff allowed. UPower now reports `PowerOff` as its critical action, with 5% critical / 2% action thresholds. The live `/etc/UPower/UPower.conf` was backed up at `/etc/UPower/UPower.conf.pluto-backup-20261210-210232`; this system configuration is not owned by the home deployment manifest.

Recovery: stop and disable `hypridle.service` and `pluto-power-policy.service` before rolling back their configs. Review and apply a Pluto rollback plan for the clipboard follow-up first, then `20261210-211035-d39262eb`; reload Hyprland and restart Quickshell. Restore GSettings cursor size to 28. Restore the exact UPower backup with privileged file copy and restart upower to undo the system policy separately. To undo Joplin API enabling, restore only the original `clipperServer.autoStart` setting (private settings snapshot at `~/.local/state/pluto/joplin-clipper-before.json`), then restart Joplin. Its malformed desktop URI handler quoting was also corrected; a private copy of that desktop entry is saved at `~/.local/state/pluto/joplin-desktop-entry-before.desktop`. Do not replace whole configuration directories or overwrite unrelated newer Joplin settings.

Idle rules follow [Hypridle's conditional timeout API](https://wiki.hypr.land/hypr-ecosystem/user/hypridle/), and live wallpaper dragging uses [Hyprland live Lua gesture callbacks](https://wiki.hypr.land/configuring/core/binds/gestures/). New-note creation uses the [Joplin Data API](https://joplinapp.org/help/api/references/rest_api/).

Prepared, not deployed: `plugins/workspace-drag/` adds a version-checked native bridge for real window presentation to follow the same gesture position as planet wallpapers. The candidate modifies only hyprland.lua, Background.qml and a generated local bridge binary. See the plugin README for build, runtime limitations and recovery. `/tmp/pluto-window-drag-plan-v2.json` is the pending three-file plan. Requires approval before loading a new compositor plugin under AGENTS.md; no plugin has been loaded. Pure motion tests, build, exported/required symbol resolution, Lua parsing and isolated QML loading passed. Runtime interaction is unverified until approval and physical trackpad testing.

Recovery, 2026-12-10: the approved workspace bridge load failed with a compositor reload loop. Deployment `20261210-212327-99e18baf` was reversed by rollback `20261210-220523-515263bc`, restoring only Hyprland and Background from their pre-bridge snapshots and removing the installed plugin binary. The same snapshots were restored to canonical source and the binary’s deployment ownership was removed, preventing an ordinary deploy from reinstalling it. Other desktop changes remain intact. After finding no compositor running in the new TTY session, the restored Hyprland was started successfully: command IPC responded, configerrors was empty, one monitor was active and no plugins were loaded. The bridge candidate is disabled and retained only for investigation; do not re-enable it without isolated runtime testing.

Joplin fullscreen toggle deployed as `20261210-220905-980934db` (JoplinMenu.qml only). Quickshell watch reload was triggered by touching shell.qml without changing its contents. No compositor reload or plugin changes. Runtime layer geometry verified fullscreen at 1280×720 and restored dropdown at 900×620. Size restoration follow-up: `20261210-221108-2d42ef79`. Both fullscreen and restored dropdown geometry passed runtime verification. Revert the follow-up first, then the original transaction through reviewed Pluto rollback plans, and trigger a Quickshell watch reload.

Joplin normal-window conversion: transaction `20261210-221338-2314e8e2` changes JoplinMenu.qml and UiState.qml; `20261210-221440-504f4da6` adds the specific floating-window rule. The rule was registered with a single live Lua evaluation, without reloading the compositor. Native fullscreen and hide/show were checked; the org.quickshell toplevel is floating. Vim-style editing is deployed in `20261210-222105-7acc7b2a` (menu, JoplinVim.js and the two API/read helpers). Quickshell watch reload completed successfully. Caps mapping is caps:escape. QML interaction checks covered insert/normal transitions, word motion, deletion/undo, dirty-buffer :q protection and :wq save/hide against a fake helper. Create/PUT requests and stale/deleted-note protection were tested against a local test endpoint without changing real notes.

Recovery: roll back the Vim transaction first through a reviewed Pluto rollback plan and trigger the Quickshell watch reload. To revert normal-window mode too, reverse the floating-rule and normal-window transactions, then remove the registered live floating-joplin-notes rule (or reload the restored compositor config) and reload Quickshell. No compositor plugin is part of this feature. Hidden/closed buffers are retained in memory; a Quickshell process restart/reload is not a persistent draft store.

Real Neovim embedded UI deployed in `20261210-225146-81b8cbd9` (five files: menu, NvimEditor, qmldir, Python RPC bridge and Lua note integration). python-msgpack 1.1.2 was installed as the small required transport dependency; Neovim 0.12.7 and the existing user configuration are used unchanged. The notebook and note sections remain in the same floating window. Verification included native yank/put, undo, Ex commands, successful :wq, rejected-save :wq protection against a fake writer, actual user-config startup, a rendered fixture UI and pane-focus routing. No real notes were written during testing. The former emulation module remains on disk but is unused.

Pane modifier refinement: `20261210-230548-f09af55a` removes the Ctrl+W host remaps and adds app-local Ctrl+Alt+H/L/W window shortcuts. Native Ctrl+W is reserved entirely for Neovim. The active unsaved buffer was captured privately before the applet reload at `~/.local/state/pluto/joplin-nvim-before-shortcuts.json`, with an undo sidecar; only in-memory buffer state was restored afterward, without an API save. Quickshell watch reload required re-opening the applet to initialize its new embedded process.

Recovery: roll back the pane-shortcut refinement first, then the five-file real-Neovim transaction through reviewed Pluto rollback plans, and trigger Quickshell's watch reload. Hide/show (Alt+P) retains Neovim and its buffers; configuration reload/restart is a process-lifecycle boundary, so save or preserve unsaved buffers before a reload. The package addition is independent of file rollback and may remain installed. No Hyprland/compositor restart or plugin is needed.

Focus-target refinement `20261210-231830-179581fc`: the navigator has its own focused Item, the applet reload initializes notes when already visible, and Ctrl+Alt pane keys have a direct frontend fallback before the Neovim input transport. `joplin editorState` exposes readiness/focus/modified flags without note content for diagnostics. A private loaded-buffer snapshot and undo sidecar at `~/.local/state/pluto/joplin-nvim-before-focus-fix.json` were used to preserve in-memory edits across this update; text and modified state matched exactly afterward. Roll back this refinement before the earlier pane shortcut and embedded-editor transactions if reverting the feature, and preserve unsaved Neovim state before a configuration reload.
