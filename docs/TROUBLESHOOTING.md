# Diagnostics, validation and recovery

[Overview](../README.md) · [Deployment](DEPLOYMENT.md) · [Audit](AUDIT.md) · [Hotkeys](HOTKEYS.md)

## Read-only desktop diagnostics

Run these in the actual desktop user's session. Sandbox/SSH bus failures can be access-context failures rather than broken services. Do not copy entire environment or journal output into public issues; it can contain network names, addresses, tokens or application data.

```bash
git status --short --branch
hyprctl version
hyprctl configerrors
hyprctl -j binds
hyprctl -j layers
hyprctl -j monitors
qs list
qs ipc show
qs log --no-color --tail 80
systemctl --user --failed --no-pager
systemctl --user list-units --type=service --all --no-pager
systemctl status ly@tty2.service --no-pager
```

`qs ipc show` lists targets without toggling anything. `hyprctl configerrors` reports the currently loaded state; it does not validate an arbitrary repository file. For individual service problems use `systemctl --user status <unit>` and a bounded `journalctl --user -b -u <unit> -n 50`; inspect locally and redact. Some desktop processes are direct Hyprland children, so an empty failed-service list does not prove that Cava, Rofi or shell subprocesses work.

## Before deployment

For theme work, run `python3 scripts/pluto_theme.py validate` then `render --check`. If check reports a stale adapter, regenerate from TOML, inspect the exact generated-file diff and create a reviewed file-level Pluto plan. Never import generated adapter files from live; `pluto import` refuses the manifest-declared generated paths. Optional dotfiles checks are `python3 ~/src/dotfiles/scripts/apply_theme.py` (preview) and `--check` after a reviewed apply. `--check` does not write.

1. **Preserve and compare.** Read Git status, diff and the current file map. Compare both content and symlink identity against the previous deployed baseline. Check live-only files and the affected permissions. Never use `rsync --delete` or the whole-directory installer to clear drift.
2. **Parse source without launching it.** Run `bash -n` on changed shell scripts, `luac -p` on Lua files, and `ast.parse` on Python source rather than executing imports or creating bytecode in live directories. Do not source shell scripts to check them.
3. **Use the installed Hyprland validator.** The audited binary provides explicit verification mode:

   ```bash
   Hyprland --verify-config -c "$PWD/config/hypr/hyprland.lua"
   ```

   This reported `config ok` for both repository and live configurations. It also emitted a socket-2 bind diagnostic in verification mode; the existing compositor continued running. Check the parsing result and exit status, not just the presence of the word “error”. Lua config can contain side effects outside registered callbacks: review top-level code before using any validator. The audited configs put startup execution inside callbacks.
4. **Lint QML with available type information.** For example:

   ```bash
   qmllint -I /usr/lib/qt6/qml -I config/quickshell config/quickshell/Background.qml
   ```

   Run against each changed file. This audit got successful results for many components, but silent exit 255 for Help, PowerMenu, CommandCenter and CodexMenu in both trees, and SDDM Main.qml. Do not count those as passes or equate them with a proven runtime syntax failure. Running `qs -p` is not a harmless linter: it can launch processes, map panels and duplicate IPC targets. Use an isolated test session for runtime validation after approval.
5. **Check dependencies and assets.** Resolve every command in the actual compositor/shell PATH, script executability, QML type file, referenced icon, planet asset, desktop ID and CSS import. Python helpers invoked via `python3` need not themselves be executable. Trace shell branches, not just manifest packages. A missing optional executable should be reported with the affected button/feature.
6. **Check input and feature preservation.** Expand loops and submaps; normalize key case, modifier masks, keycode, press/release and mouse flags. Compare against `hyprctl -j binds`. `./pluto doctor` compares active binding identities with the sanitized runtime baseline and checks inventoried feature source files. Runtime Lua dispatcher `arg` values are opaque IDs, not shell command text; source is needed for action comparison. Count alone is insufficient. Review added identities and report removed actions, changed targets and changed flags even when the shortcut remains.
7. **Check services and drift again.** Look for broken links, missing targets, failed user services and missing direct-child processes. Recheck destination hashes before apply to prevent overwriting edits made since review.
8. **Prepare the review.** Include exact file operations, validation failures/unknowns, intentional behaviour changes, required reloads and a verified rollback snapshot. Apply/reload only after the deployment approval required by [AGENTS.md](../AGENTS.md).

For new functionality, preserve a list of existing feature IDs, entry points and dependencies. [The baseline](inventory/baseline.json) demonstrates this for current bindings/features. A future validator should compare semantic actions and report removed features for explicit review, rather than automatically blessing a newly generated baseline. Maintain a small human-readable checklist alongside generated data; generated registration tests cannot establish that an action succeeds.

## Symptoms and checks

| Symptom | Likely explanation / first check |
|---|---|
| Repository edit does nothing | Live files are copies; compare the exact live path and `qs list` |
| A shortcut disappears after installation | Installer replaces whole directories; inspect pre-install backup and the three live-only opacity binds |
| Alt+Space shows windows instead of apps | Repository toggle script uses `window`; live script uses `drun,run` |
| Hotkey appears registered but action fails | Resolve command/script and IPC target; distinguish shortcut dispatch from action success |
| “Power menu” opens the cockpit | Current `UiState.togglePower()` explicitly routes there |
| Log off button does nothing | Current button calls `hyprctl dispatch exit`; inspect compositor socket access and shell logs |
| Night Light does nothing / never schedules | `hyprsunset` absent, and no caller of script's schedule mode |
| Browser dock button fails | Current dock invokes `gtk-launch brave-browser`; check `brave-browser.desktop` is installed |
| Yazi opens but file opener/Tailscale actions fail | Bare `plutoyazi-*` helpers are in ~/.local/bin, absent from observed session PATH; inspect the actual Yazi environment |
| No idle suspend or screen lock | Hypridle isn't started; no selected Wayland locker or lock action |
| Spectrum never moves | Surface is mapped but no Cava worker was observed; inspect Cava input/config/startup errors without restarting the shell |
| Wallpaper change seems ignored | Quickshell Bottom background covers Hyprpaper; edit the correct renderer |
| Rofi Config/Web entries are missing | Check `~/.local/share/applications/plutode/*.desktop` exists and validates; Rofi `drun` does not read entries from `~/.config/rofi/applications` |
| Rofi Config/Web rows are not first | Check the numbered desktop entry names and the launcher's `-sort` flag; confirm their actual order in Rofi with an empty query |
| A theme change appears only in some apps | Verify generated outputs with `render --check`, deploy the JSON to `~/.config/plutode/theme.json`, then apply `~/src/dotfiles/scripts/apply_theme.py`; apps may need reopening or a tmux config reload |
| Panel not visible over fullscreen | Check Top vs Overlay and `allow_new_top_layers_over_existing_fullscreen` |
| Help text differs from a shortcut | Help.qml and [HOTKEYS.md](HOTKEYS.md) are manual references; update both with binding changes |
| Applet icons missing | Current bar has no SystemTray renderer despite applets running |
| Shell crashes or behaves inconsistently after updates | Read Qt build/runtime mismatch warning; plan compatible package maintenance separately |
| Main desktop works but second monitor behaves oddly | Dock uses globally focused workspace; visualizer has one default-screen instance; fallback wallpaper is not per-monitor |

## Recovery without discarding work

No recovery action was performed in this audit. For a future failure:

1. Use an existing terminal or a TTY if the shell is unusable. Avoid restarting the compositor: it closes the user's graphical session.
2. Save the current affected live files **and** repository changes to a new private location. Record hashes, links and modes. Preserve the broken version too; it may contain newer customizations.
3. Choose an exact known-good snapshot/revision. Compare only the affected files against it. Old August backups lack December functionality; they are evidence, not automatically good complete restores.
4. Restore the smallest reviewed set of files, preserving unrelated and live-only files. For links, decide whether to restore the link itself or a content snapshot. Do not use blanket `git reset --hard`, `git clean`, `rm -rf` or full configuration replacement.
5. Validate the candidate before applying it. If only a repository edit is being reverted, review an inverse patch; no live reload is needed until a live deployment occurs.
6. With approval, apply the exact files and perform only the needed component action. Hyprland changes normally require a config reload, not a session restart. Quickshell may auto-reload watched QML; a deliberate shell restart can be needed to re-read startup-only external Lua/Cava settings. GTK changes may require restarting affected applications. Never include these operations in a read-only diagnostic command batch.
7. Check compositor errors, bindings, shell IPC targets and relevant service state again. Verify key features manually in a controlled session; do not test poweroff, logout, network disconnect or file-transfer controls on the live desktop as regression tests.

Installer backups live under `~/.local/state/PlutoDE-Hyprland/backups/<timestamp>/` with original relative destination paths. SDDM recovery uses `/var/lib/plutode/backups/sddm/<timestamp>/`; current login is Ly, so editing/restarting SDDM is not a repair for this session. Keep recovery instructions specific to the subsystem actually in use.
