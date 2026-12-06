# Deployment and source of truth

[Overview](../README.md) · [Files](FILES.md) · [Troubleshooting](TROUBLESHOOTING.md) · [Audit](AUDIT.md)

## Verified current state

The project checkout is `/home/boon/plutoDE-hyprland`, branch `main`, commit `74df05f1f83cbfc2af485fb7be67456e7272048e`. It was clean before this documentation audit. The sole local remote is `git@github.com:BennyTheAlbatross/PlutoDE_hyperland.git`; local `origin/main` points to the same commit. No fetch/push was performed, so remote freshness is not asserted. There are no additional local branches, historical reflog revisions or unreachable Git objects found by the audit.

Live `~/.config/hypr`, `quickshell`, `rofi`, `gtk-3.0`, `gtk-4.0`, deployed wallpaper directories and theme/icon/cursor roots are regular directories/files, not links to this checkout. Matching files and dated backups are consistent with copy-mode installation, followed by independent edits; the exact last command was not recorded. There is no import/synchronization tool in this project. The running shell explicitly reports the live `~/.config/quickshell/shell.qml` path.

An agent editing `config/...` changes repository source only. An agent editing `~/.config/...` changes live input, often watched by the compositor/shell, without recording it in this Git repository. This explains how a clean repository can coexist with newer live features. [FILES](FILES.md) gives the complete mapping and drift list.

`~/src/dotfiles` has its own import/export scripts and modified/untracked work. They cover Yazi and other CLI tools, not Hyprland/Quickshell. `~/plutoDE-i3` is a separate modified repository. `~/PlutoYazi` is another project directory without a detected Git root. These are dependencies or historical evidence, not alternative authoritative copies of this desktop.

## What the current installer actually does

`install.sh` hard-codes eleven source/destination deployments matching `manifests/files.tsv`; it does not parse that TSV. In default copy mode it:

1. Parses options and validates only that target home is an absolute non-root path.
2. Requests confirmation unless dry-run/noninteractive.
3. Runs `scripts/render-wallpapers.sh` in the repository, except in dry-run. This changes tracked output images even for an alternate target home.
4. For each existing destination, creates a timestamped backup path and uses `cp -a`, then **`rm -rf` on the entire destination**.
5. Creates the destination parent and either copies the repository tree or symlinks it (`--symlink`).
6. Runs the deployed `appearance.sh` when installing to the current `$HOME`; this writes GSettings, MIME defaults and cursor state.
7. Prints suggested Hyprland/Quickshell reload commands; it does not itself execute those reloads. Filesystem watchers may still react to changed live files.

Backups reduce risk but do not make replacement a merge. Live-only idle config, scripts, QML, Python cache and GTK bookmarks would disappear from their live paths. Cava configuration is outside its manifest and would be left behind while its shell component is removed. Reinstalling this snapshot would also remove three opacity bindings, revert launcher mode and change file-manager preference.

There is no transaction across targets, rollback command, drift refusal, feature comparison, secret filter, dependency validation or explicit inventory of file ownership. A failure can leave a partly installed desktop. Backing up a previously symlinked destination with `cp -a` preserves the link, not an immutable snapshot of the linked repository content. `--non-interactive` does not mean safe, and the dry-run does not check that actual regeneration/deployment succeeds.

## Backups and recovery sources

| Mechanism | Observed location and limitation |
|---|---|
| Installer copies | `~/.local/state/PlutoDE-Hyprland/backups/`; ten generations dated 20260828: 191144, 191635, 193758, 195845, 200907, 201837, 202540, 202758, 202953, 203420. They predate recent live changes |
| SDDM installer | `/var/lib/plutode/backups/sddm/20261204-163015`; separate theme/config snapshots |
| Manual desktop backup | `~/boon_BACKUPS/{hypr,quickshell,kitty,sway}`; older Super-based desktop |
| Git | One initial Hyprland snapshot; six commits in the separate i3 repository. Does not recover uncommitted live evolution |
| Runtime script state | `/run/user/<uid>/pluto-window-opacity-v2`, older opacity directory and `pluto-window-overlay`; transient per-window state, **not backups** |

Backup names and contents were inspected, but a full restoration was not attempted. Retention and creation are manual/installer-driven; no scheduled desktop backup job was established. See [recovery procedure](TROUBLESHOOTING.md#recovery-without-discarding-work).

## Git-canonical workflow and implementation

This checkout is the canonical source for portable files listed in `manifests/deployment.json`. Live destinations remain independent copies. The `pluto` interface implements file-level status, diff, import, deploy, rollback and doctor commands. Machine override layering and generated-asset management remain future work. Whole-directory symlink mode remains only in the legacy installer and is not used for updates.

1. Keep private state and snapshots under `~/.local/state/pluto`; never add them to Git.
2. Use `./pluto status` to see repository/live differences and unmanaged live files. Use `./pluto import --select <repo/path> --plan /tmp/import.json` for selected live-only changes. Review `./pluto diff`, then apply with `./pluto import --apply /tmp/import.json`. Imports never delete source files.
3. `manifests/deployment.json` owns explicit repository roots and target roots. It excludes caches, bookmarks and local overrides. Unmanaged live siblings are reported and preserved. A source-absent/live-present path can be imported; source deletion never implies live deletion.
4. Keep portable source in `config/`; introduce a documented, ignored machine override file/directory for monitors, scaling, devices, preferred apps, hosts and mounts. The loader/precedence for such overrides must be implemented and documented in a later change; no override loader exists today.
5. Run `./pluto diff` and `./pluto doctor`. The doctor checks shell/Lua/Python syntax where supported, links, runtime binding duplicates, compositor errors, Quickshell IPC, user services and drift.
6. Plan an exact deploy: `./pluto deploy --select config/quickshell/Bar.qml --plan /tmp/deploy.json`. Review the plan and source/live diff before `./pluto deploy --apply /tmp/deploy.json`. Divergent unbased files require explicit `--reconcile`; the plan lists exact operations and destination preconditions.
7. Each operation is atomic per file, with snapshots and a journal. A multi-file deployment can be interrupted between files; inspect the transaction record and rerun status before proceeding. No desktop reload/restart occurs automatically.
8. Use `./pluto rollback <transaction-id> --plan /tmp/rollback.json` to review rollback, then apply the plan. Rollback refuses files changed since deployment unless `--reconcile` is explicitly supplied.

This first version uses Python 3, Git and standard system tools; no additional package was installed. `pluto` does not commit, push, reload, run appearance scripts, generate wallpapers or install dependencies.

## Command contract and limitations

| Command | Required behaviour before it can be trusted |
|---|---|
| `pluto status` | Read-only Git state, managed drift, last deployment baseline and unmanaged live files |
| `pluto diff` | Text/JSON diff for managed source and live files, optionally including deployed-base-to-live with `--base` |
| `pluto deploy` | Plan first; optional selected paths; explicit apply; precondition checks, snapshots and journal |
| `pluto import` | Plan selected live files into repository paths; refuses deletion; preserves edits through conflict checks |
| `pluto rollback` | Plan/apply a named completed deployment reversal; refuses unexpected live edits unless reconciled |
| `pluto doctor` | Read-only syntax, links, runtime errors/bindings, services and drift checks; no auto-repair |

Commands provide machine-readable JSON as well as readable summaries. Runtime checks can report unknown when run in SSH or a sandbox without desktop sockets. The CLI must not execute every shortcut to test it: some power off, suspend, transfer files or invoke agents. Rollback and import are file-level operations; review their plans before applying.

## Private and machine-specific data

`.gitignore` excludes Python caches, environment files, private key containers, and designated local override/secret paths. Manager state remains outside the repository. Do not copy `.codex` authentication/session files, `.ssh`, `.aws`, browser profiles, keyrings, NetworkManager connection secrets, `/var/lib/tailscale`, CopyQ history/keys, backups, logs, personal bookmarks or Yazi network credentials into this repository.

Hard-coded `/home/boon/.config/hypr/scripts/...` bindings, `/usr/bin/yazi`, fixed GTK DPI, preferred browser/file-manager IDs and external mount/network configuration limit portability. Treat them separately from reusable theme and keybinding intent. No private input data was imported into the audit evidence; the credential pattern scan found no matching private keys/tokens in tracked files, but it is not a comprehensive secret-scan guarantee.
