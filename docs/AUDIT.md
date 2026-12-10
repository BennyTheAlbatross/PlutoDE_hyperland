# Pluto DE audit — 2026-12-06

> **Implementation addendum — 2026-12-06:** The requested reconciliation and first-pass fixes have since been applied; the initial read-only observations below describe the audit baseline before those changes. See [the post-audit implementation record](#post-audit-implementation) for current state.

[Overview](../README.md) · [Architecture](ARCHITECTURE.md) · [Deployment](DEPLOYMENT.md) · [File map](FILES.md) · [Hotkeys](HOTKEYS.md)

## Result and evidence

The live desktop is operational but not reproducible from the current Git snapshot. The repository has one initial commit; deployed copies have evolved independently. The principal regression hazard is replacing whole live directories with the older repository version. The recommended first change is a reviewed reconciliation and deployment design, not an installer run.

**Verified:** initial checkout clean; `main` and local `origin/main` at `74df05f`; one commit/reflog revision; no unreachable objects reported. No root/nested AGENTS.md existed in the audited project. Adjacent `~/src/dotfiles` and `~/plutoDE-i3` contained unrelated modified/untracked work, which was preserved. No remote fetch or push occurred.

**Runtime:** Hyprland 0.57.2, Quickshell 0.3.2, one eDP monitor at 1920×1080/1.5 scale; one shell instance using `~/.config/quickshell/shell.qml`. 87 live bindings, matching expanded live source identities; repository contains 84. No duplicate identity and no missing directly bound script found. No running compositor configuration errors; zero failed user units. See [baseline JSON](inventory/baseline.json) and [full managed-path inventory](inventory/managed-files.tsv).

**Scope:** all first-party compositor/shell/installer/helper files, configured GTK/Rofi/SDDM roots, all eleven installer mappings (including asset hashes/link targets), relevant external application/idle/Cava/startup settings, user services, process relationships, current layer inventory, all local Hyprland history, installer backups and relevant i3 binding history. Vendor asset trees were checked structurally and by hashes/links, not individually visually reviewed. Private clipboard content, browser profiles, authentication/session data and system network secrets were not copied or audited as source.

No live files, configurations, scripts, installers, dependencies, services or bindings were changed. No reload/restart or action shortcut was triggered. Configuration rationale is documented here and in the file/visual guides; runtime/configuration comments were left untouched to preserve a byte-comparable baseline.

## Severity-ranked findings

Severity describes impact if triggered, not a claim that every potential failure occurred. **High**: loss of customizations, substantial broken feature or session protection gap. **Medium**: incomplete behaviour, portability/reliability conflict. **Low**: maintainability/documentation debt. No confirmed critical incident was found.

| ID | Severity / evidence | Finding and consequence |
|---|---|---|
| H1 | High, source + hash comparison | **Mitigated:** live customizations were reconciled and `pluto` adds file-level transactions. The legacy installer still replaces whole roots and remains unsafe for updates |
| H2 | High, runtime + source | No active screen locker or lock binding; hypridle exists but isn't launched and its config has no lock command. Automatic display-off/suspend is inactive; secure resume cannot be assumed |
| H3 | High, runtime log | Quickshell was built against Qt 6.12.0 and runs with 6.12.1; its log warns of likely crashes. No rebuild/replacement attempted |
| M1 | Medium, executable resolution | **Resolved:** logout now uses `hyprctl dispatch exit`; dormant PowerMenu uses the same native dispatch |
| M2 | Medium, source + PATH | `hyprsunset` missing; Night Light enable cannot run. Schedule mode exists but has no caller, contrary to old README |
| M3 | Medium, source + application inventory | **Resolved:** dock and MIME defaults use `brave-browser.desktop`; default launch was not manually invoked |
| M4 | Medium, runtime + source; cause unknown | AudioVisualizer Bottom surface exists, Cava package/config exist, but no Cava worker observed. Spectrum functionality is unverified and likely stopped; stderr isn't explicitly captured by its QML Process |
| M5 | Medium, verified initial drift | **Resolved by reconciliation:** the repository now preserves live Rofi app-launch mode and Nautilus selection; the hotkey identity remains unchanged |
| M6 | Medium, source | Live AppLauncher/SolarOverview are registered but never instantiated; expected `UiState.launcherOpen/overviewOpen` and `pluto-launcher` event producer are absent. They cannot work merely by restoring a shortcut |
| M7 | Medium, source/history | SystemTray renderer present in early backups is absent now, while nm/Blueman/CopyQ applets still run. Current controls replace some functions but not a general tray |
| M8 | Medium, source | Opacity scripts independently override the same window and use different state directories/API forms. Reset in live script forces 100%, not original defaults. Old overlay script's combined opacity syntax is unverified |
| M9 | Medium, source | **Partially resolved:** browser desktop ID fixed. Dependency manifests still omit direct runtime capabilities; hard-coded user paths, fixed GTK DPI and external Yazi configuration limit clean-machine reproducibility |
| M10 | Medium, source | **Mitigated for updates:** `pluto` applies selected files transactionally. Legacy installer still regenerates tracked assets, replaces roots nontransactionally and applies MIME/GSettings |
| M11 | Medium, source; multi-monitor untested | Background is per-monitor but Hyprpaper callback isn't explicit per output; dock uses focused workspace globally; spectrum has one default-screen instance |
| M12 | Medium, source | SDDM snippets disagree (`plutode-starfield` vs `elarun`). Theme files match repo, but SDDM inactive; actual login is Ly. Effective SDDM selection requires review before activation |
| M13 | Medium, source + session PATH | Yazi's opener and Tailscale/network actions use bare `plutoyazi-*` commands, but helpers live in `~/.local/bin`, absent from the observed session PATH. `launch-yazi.sh` prepends system paths only. These actions have a command-resolution risk; no application action was invoked |
| L1 | Low, source | `power.toggle` opens cockpit, leaving PowerMenu's panel unreachable. Reboot is in the dormant panel, not cockpit |
| L2 | Low, source | `UiState.closePopups()` omits `codexOpen`; some toggles can leave Codex and another panel open together. Intended exclusivity needs clarification |
| L3 | Low, source | Bar media polls every 2 s but returned text has no visible consumer; helpers `open-browser`, `open-drawer`, `toggle-bluetooth` have no caller in the active shell/config |
| L4 | Low, source | GTK3 retains XFCE/Whisker selectors and GTK3/4 Breeze colours; shell, Rofi, GTK, SDDM and visualizer have independent colour definitions |
| L5 | Low, history | One initial Git commit cannot explain most incremental changes. Dates and backups suggest evolution but cannot attribute lost features to a specific agent |
| L6 | Low, runtime log | Shell logged host-portal application-ID registration warning and repeated “workspace not previously tracked” messages. Impact was not established; no repair attempted |
| L7 | Low, static review | Tailscale file picker strips `file://` without URL decoding; names containing encoded characters may fail. Codex usage subprocess cleanup isn't in a `finally` block; failures may leave subprocesses. Neither was exercised |

Bluetooth system logs included recurring hands-free SDP lookup errors and Tailscale logs included connection timeouts. Core services remained active; these are service-specific observations, not proof of a Pluto configuration defect. Raw network/account logs are excluded from repository evidence.

## Exact repository/live drift

Across eleven managed mappings: **16,798 matching entries, eight differing entries, nine live-only entries, zero repo-only entries**. Entries are regular files or symbolic links, not directories. 11,808 asset symlinks have matching link targets and no broken target in either deployed or repository trees. None of the eleven deployment roots is a symlink to Git. The separate four-file SDDM theme matches its installed counterpart.

| Differing path relative to repository | Difference |
|---|---|
| `config/hypr/hyprland.lua` | Formatting plus live Super+Shift+Up, Down, O opacity bindings |
| `config/hypr/scripts/appearance.sh` | Nemo defaults in repository, Nautilus live |
| `config/hypr/scripts/codex-usage.py` | Refactoring/formatting and unused live `os` import; equivalent intended usage logic, no exhaustive equivalence claim |
| `config/hypr/scripts/toggle-launcher.sh` | Repository Rofi `window`; live `drun,run` |
| `config/hypr/scripts/toggle-window-opacity.sh` | Different override/state algorithm; live supports increase/decrease/reset |
| `config/quickshell/Dock.qml` | Nemo repository vs Nautilus live |
| `config/quickshell/qmldir` | Live registers AppLauncher, SolarOverview, AudioVisualizer |
| `config/quickshell/shell.qml` | Live instantiates AudioVisualizer |

| Live-only file within managed roots | Role / import decision needed |
|---|---|
| `~/.config/hypr/hypridle.conf` | Idle policy, currently inactive; source candidate |
| `~/.config/hypr/scripts/open-browser.sh` | Default-browser helper, no current caller |
| `~/.config/hypr/scripts/open-drawer.sh` | nwg-drawer helper, no current caller |
| `~/.config/hypr/scripts/__pycache__/codex-usage.cpython-314.pyc` | Generated cache; exclude from source |
| `~/.config/quickshell/AppLauncher.qml` | Dormant launcher/gesture interface; preserve for review |
| `~/.config/quickshell/SolarOverview.qml` | Dormant planetary overview; preserve for review |
| `~/.config/quickshell/AudioVisualizer.qml` | Instantiated spectrum component; source candidate |
| `~/.config/gtk-3.0/bookmarks` | Personal state; do not import by default |
| `~/.config/gtk-4.0/bookmarks` | Personal state; do not import by default |

Outside those roots, relevant unmanaged paths include `~/.config/cava/{config,quickshell.conf,shaders/,themes/}`, `~/.config/nwg-drawer/drawer.css`, `~/.config/yazi/`, `~/.local/bin/plutoyazi-*`, `~/.local/lib/plutoyazi/`, `~/.config/{mimeapps.list,flameshot/,copyq/,dconf/}`, Ly settings, system/user package service files and desktop entries. Separate legacy `i3`, Touchegg, KDE and Plank configurations remain. See [FILES](FILES.md) for active/dormant/private distinctions. The nine-entry count deliberately does not pretend to count all of `~/.config`.

Repository-only support material (not expected live configuration) includes README/docs, manifests, install scripts, original wallpaper JPGs, screenshots and vendor attribution. The SDDM theme has a different installer; it must not be misclassified as missing from the normal home deployment.

## Complete hotkey audit

The live source was evaluated in a restricted Lua environment with inert Hyprland API recorders: startup callbacks were not called, and no dispatcher executed. This expands loops/submaps into 87 registrations. They match all 87 runtime identities by submap, modifier mask, case-normalized key, release and mouse flags. The runtime dispatcher arguments are opaque callback IDs, so matching identities does not prove action execution. Source actions are recorded in [baseline JSON](inventory/baseline.json). All five unique directly bound script targets exist; command availability was checked separately.

There are no duplicate current compositor shortcut identities or known missing direct script targets. All 84 repository identities remain live; the only additional live identities are Super+Shift+Up/Down/O. No current source binding is absent from runtime. The `resize` submap intentionally reuses keys; it is not a conflict. Alt+Shift+F and Super+Shift+F are aliases, as are the opacity toggles and cockpit power shortcuts.

Additional inspection covered Quickshell `Shortcut`/`Keys` handlers and mouse actions, Rofi config, CopyQ and Flameshot shortcut settings, Yazi custom keymap/plugins, login-manager function keys, shell startup files, legacy KDE/Touchegg and backup compositor configurations. Cockpit Escape and bar volume-wheel/media-click handling are active source-defined controls. AppLauncher Escape belongs to an inactive component. No custom shortcut section was found in the inspected CopyQ/Flameshot configs and no Alacritty config was found in standard home config paths. Generic built-in application editing shortcuts are application-owned, not global Pluto bindings; the reference lists local Yazi customizations rather than claiming to enumerate every installed application's defaults.

KDE's `kglobalshortcutsrc` includes Alt+Tab, lock and overview shortcuts, but no KDE global-shortcut/WM process was observed; these are not Hyprland bindings. Touchegg config invokes i3 workspace-cycle scripts; a system daemon was present but no desktop client. No extra active compositor source file or binding daemon was found. Ly F1/F2/F5/F6/F7 are configured login-screen controls; F3/F4 commands are null. None was invoked.

Potential interaction risks still requiring controlled testing: left-Super release alongside Super chords; application shortcut inhibition; keyboard layout/key-symbol differences; resize-mode context; fullscreen handling of ordinary Top panels; independent opacity/overlay state. Do not mark a shortcut “working” solely because it is registered.

The old Help.qml omits the three opacity-step/reset controls, describes Super+Shift+F as a Yazi overlay although it calls the same ordinary Yazi launcher, and calls the cockpit route “Power menu.” README previously claimed a tray and automatic Night Light schedule that are absent. [HOTKEYS](HOTKEYS.md) now reflects the live source; Help.qml was not modified or deployed.

## Historical functionality and lost hotkeys

No binding removal can be proven from this Hyprland repository's Git history because it has only one commit. Reflogs and `git fsck --no-reflogs --unreachable` yielded no older revision. The separate i3 history was searched for binding removal hunks in `config/i3/config`; none were found in its relevant committed changes. Its dirty current work was not altered.

| Evidence | Earlier feature / current state | Assessment |
|---|---|---|
| `~/boon_BACKUPS/hypr/hyprland.conf` and installer backup `20260828-191144` | Super+Shift+S Hyprshot region capture; Super+E Nemo; Super+D monitor-specific shell launcher; Super workspaces; Kitty terminal | Replaced by Alt-based design, Print/Flameshot, Yazi and Rofi. Historical alternatives, not automatic restore candidates; Super+F now has a different meaning |
| Backups `20260828-191635`, `193758` | Alt+Space called `qs ipc call launcher toggle`; bar rendered `SystemTray.items` | Launcher IPC no longer exists; tray renderer removed from current shell. Rofi now handles launch; tray is a potential lost feature |
| Live AppLauncher/SolarOverview files | Gesture-driven application drawer and planetary overview | Files survive without instantiation, state properties or event producer. Earlier working status/date unverified |
| `night-light.sh` + old README | Scheduled Night Light, 18:00–06:00 | Schedule branch survives but no wiring found; not proven previously functional |
| `PowerMenu.qml` | Reboot and separate power panel | Widget survives, normal toggle redirected to cockpit, which lacks reboot |
| Separate i3 config | xss-lock/i3lock suspend integration, stacking layout, parent-container focus, Plank/Polybar/Conky | Wayland equivalents are not all present. Dwindle/group actions intentionally differ; locking is a substantive gap |
| Live vs Git | Three opacity controls, updated opacity override implementation, application launcher mode, Nautilus, spectrum | At risk from redeployment; not yet lost in the live desktop |

Most plausible causes of past loss are supported mechanisms rather than attribution: independent copies, whole-directory installer replacement, missing history/import, duplicated documentation, inactive component registrations, script/action changes behind unchanged bindings, and migration from i3 or old Hyprland APIs. There is no evidence sufficient to identify which agent or edit caused each historical change.

## Validation and limitations

- Both configurations: `Hyprland --verify-config -c …` returned `config ok`. Verification emitted a socket-2 bind diagnostic; existing compositor remained available. Runtime `configerrors` was empty.
- 34 inspected shell/Lua/Python source checks passed (`bash -n`, `luac -p`, Python AST), plus installer syntax checked separately. No scripts were executed for functionality.
- Full mapped file/asset hash and link comparison completed; no broken asset links. Referenced Quickshell local icons and dock icons exist. CSS local references were checked separately; external application styling is not fully validated.
- QML lint: root and many individual components passed; Help, PowerMenu, CommandCenter, CodexMenu and SDDM Main returned silent exit 255. This is inconclusive, not a clean lint pass. The live shell reports “Configuration Loaded.”
- Initial executable checks confirmed missing `hyprsunset` and `hyprshutdown`; logout no longer depends on the latter. No dependency was installed. Shellcheck is unavailable; no attempt to install it.
- Targeted private-key/token pattern and credential-filename scan found no matches in tracked files; `.gitignore` is nevertheless too narrow for a future importer. This was not a comprehensive secret audit of the home directory.
- Final preservation check: every mapped live file/link retained its initial signature; original Hyprland, Hyprpaper and Quickshell processes remained running; all 87 runtime binding identities were unchanged, compositor errors stayed empty and no failed user unit appeared. Documentation relative links, heading anchors, table structure and inventory counts passed checks; `git diff --check` passed.
- No destructive, power, network, clipboard, capture, file-transfer, agent-prompt or window-control action was triggered. Fullscreen, multi-monitor, suspend/resume and application-level actions require a separately agreed test session. Cava failure cause, Tailscale permissions and actual locker preference remain unresolved.

## Priorities and decisions

1. **Preserve and reconcile** current live source before deployment — completed for the managed portable files; `pluto` now tracks file-level drift.
2. **Resolve session reliability and protection:** plan Qt/Quickshell compatibility maintenance and decide on lock/idle policy. These require explicit runtime/dependency approval.
3. **Repair confirmed action dependencies:** logout and browser desktop ID are fixed. Night Light/schedule remains unavailable without `hyprsunset`; investigate the Cava worker separately.
4. **Decide which historical functions remain desired:** tray, gesture launcher/overview, reboot panel, i3 behaviours, fallback wallpaper, Nemo vs Nautilus. Do not infer removal permission from a new feature request.
5. **Maintain regression checks:** `pluto doctor` now checks binding identities against the saved runtime baseline, inventoried feature source presence, syntax, links, service state and drift. Runtime dispatcher actions remain opaque, and feature presence does not prove execution.
6. **Improve consistency later:** machine overrides, theme ownership, multi-monitor policy, cleanup of dormant code and documentation generation. No cleanup is authorized by this audit alone.

User input is needed for those design choices, not to complete this documentation baseline. In particular: preferred file manager, whether the dormant gestures/tray/reboot UI should return, lock-on-suspend/idle timings, whether Hyprpaper should remain as fallback, and desired multi-monitor visualizer behaviour. No historical feature was restored automatically.

## Files changed by this audit

During the initial documentation-only audit, only `README.md` was an existing tracked file edited. The post-audit implementation also changes source under `config/hypr` and `config/quickshell`, adds imported live-only configuration, `.gitignore`, the `pluto` wrapper/manager and deployment/dependency manifests. The inventories contain paths, hashes/link targets, sanitized binding/action data and feature status; no credential or personal clipboard/session payloads.

Temporary read-only diagnostic captures and audit-generation helpers were written under `/tmp/pluto-*`. They are working evidence, not runtime files or deployment tools. No unrelated repository changes were staged, committed, discarded or pushed.

## Post-audit implementation

### Changes made

- Imported reviewed portable live configuration into the repository, including `hypridle.conf`, browser/drawer scripts, launcher/overview QML, Cava configuration and drawer CSS. Personal GTK bookmarks, caches and machine-local `local.lua` were excluded.
- Restored tiled movement for Alt+Shift+Left/Down/Up/Right using Hyprland directional moves; floating windows keep their 20-pixel nudge. Existing Alt+Shift+J/K/L/semicolon moves and the three-finger horizontal workspace gesture remain.
- Reduced planet maximum boxes from 852/1280/1024/1280 to 480/640/560/640 and added a screen-area cap.
- Moved focused-app controls to the centered top-bar cluster.
- Changed cockpit logout to `hyprctl dispatch exit`; corrected the Brave desktop ID in the appearance script and dock.
- Added `pluto` commands for status, diff, deploy, import, rollback and doctor with explicit plans, file-level ownership, snapshots, journals and no implicit reload.

### Current status and remaining limits

- Before the selected deployment, nine managed files differed by the requested reviewed changes; after Phase II, `pluto status` reports all 16,824 inventoried files/links matching and no unmanaged live files within the configured ownership roots.
- `hyprsunset` remains missing, so Night Light remains unavailable. No dependencies were installed. Qt/Quickshell version mismatch and lock-screen policy still need a separately reviewed solution.
- Dormant AppLauncher/SolarOverview, tray and PowerMenu registration were preserved; no uncertain gesture/action was reactivated. The reboot option remains dormant.
- Historical shortcut removals remain unprovable from the single-commit Git history. `docs/inventory/baseline.json` remains the sanitized audit baseline and is not silently rewritten.
- The deployment transaction `20261206-215827-67894f76` completed. `hyprctl reload` returned `ok`; Quickshell was restarted and reported `Configuration Loaded`. The restart required recovery after the first launch attempt exited; Quickshell is now running. Its warning about Qt 6.12.0 build vs 6.12.1 runtime remains.
- Post-reload `hyprctl` reported no configuration errors and 87 active binding records; all four Alt+Shift arrow actions are registered as repeating function bindings. The Quickshell log contained one `openedChanged` signal warning and no QML load error.

## Next-phase architecture audit — 2026-12-08

This follow-up is read-only with respect to live configuration and both repositories' configuration contents. Only Pluto documentation was changed. The separate `~/src/dotfiles` repository was already dirty and was left untouched. No push/pull, deployment, reload, dependency installation or commit was performed.

### Findings

| Severity | Finding | State |
|---|---|---|
| **High** | The separate dotfiles `push_files.sh` / `pull_files.sh` scripts overlay files with no dry-run, snapshot, conflict check or rollback. The pull path writes into an already-dirty Git checkout; the push path overwrites live config. | Current working versions pass `bash -n`; not executed. Treat as unsafe for unattended use |
| **Medium** | No universal Pluto theme source or cross-application theme generators exist. `Theme.qml` is shared only inside Quickshell; Hyprland, GTK, Rofi, the wallpaper, Chicago95 and SDDM hold separate values. | Inventory documented; no theme files changed |
| **Medium** | Pluto's own deployment manager does not integrate with the adjacent dotfiles repository. | Optional integration path documented; no copy or submodule added |
| **Medium** | Rofi currently provides Apps/Run only. Config and Web modes do not exist. | Future work |
| **Proposal** | Phylogenetic visualization and Tron-inspired navigable computational world have no implementation found. | Roadmap only |
| **Partial** | `SolarOverview.qml` exists but is dormant and incomplete as an experience. | Preserved; not activated |

The named scripts are in `~/src/dotfiles`, not in the Pluto repository. They support `all`, `nvim`, `yazi`, `starship`, `bash`, `zsh` and `tmux`; push also installs Yazi helper scripts into `~/.local/bin`, while pull does not import edits from that helper directory. Missing source paths are warned and skipped. Earlier copies remain if a later copy fails. The scripts do not remove stale files, so they are overlays rather than exact mirrors.

### Current / partial / proposed boundary

- **Implemented:** active Pluto spaceship desktop, planetary workspaces, procedural starfield and shell, existing Alt-based input, file-level `pluto` management, independent copy deployment.
- **Partial:** Quickshell-local palette; Rofi app/run launcher; Yazi executable integration; SolarOverview/AppLauncher QML; separate dotfiles copy scripts without safe transactional behavior. The Quickshell cockpit is active but is not part of Rofi.
- **Proposed:** universal semantic theme tokens and application generators; optional explicit dotfiles adapter; Rofi Apps/Config/Web command centre; a mode lifecycle for Pluto, phylogenetic and Tron-inspired environments.

The current deployment remains synchronized by the file-level manager: 16,824 owned paths match after Phase II. The previous direct runtime shortcut comparison was on 2026-12-06 (87 bindings); no runtime binding command was queried on 2026-12-08. `docs/HOTKEYS.md` therefore identifies the last runtime-comparison date rather than claiming a new live check.

### Safest next task

Draft a read-only semantic theme-token inventory and schema from the existing files, preserving every current value. Generate only a comparison report. Do not wire generators into active configs or touch the other repository. The detailed sequence and exit criteria are in [ROADMAP](ROADMAP.md).

## Phase II implementation update — 2026-12-08

The audit recommendations above describe the pre-Phase-II state. This implementation adds a theme source and renderers, optional dotfiles adapters, a direct-search Rofi command centre and tmux enhancements. The Pluto and dotfiles repositories remain separate. Existing uncommitted changes in both were preserved; no files were imported from live configuration and no dependencies were installed. Pluto's 19-file reviewed plan was deployed as transaction `20261208-220125-eb40da6f`, followed by a successful Hyprland reload. Rofi is open for visual inspection. Dotfiles application files have not been pushed to live.

### Findings and severity

| Severity | Finding | Status |
|---|---|---|
| **High** | Runtime consumers now depend on generated Pluto theme outputs; deploying only `hyprland.lua` without `pluto-theme.lua` can make configuration load fail. | Deployed in one reviewed plan; manager status reports all 16,824 managed files/links matching. |
| **Medium** | Rofi's pinned Config/Web order depends on desktop-runner ordering in the installed Rofi build. | Numeric names and `-no-sort` are configured; interactive Down behavior remains unverified. |
| **Low** | Rofi generic selection rules were overridden by built-in state-specific colors. | Generated theme now explicitly maps normal/selected/active/urgent colors to Pluto tokens; launcher appearance still needs session review. |
| **Medium** | Pluto and dotfiles deployment are still separate multi-file processes, not one atomic transaction. | Each is independent; Pluto has journaled rollback; dotfiles snapshots require manual restore. |
| **Medium** | GTK/Mako/SDDM/Libadwaita and several custom visual components are not all driven by the universal theme. | Core adapters are implemented; GTK gets selection/checked-state tokens; SDDM and Libadwaita remain separate. |
| **Low** | No dedicated Alacritty configuration existed before Phase II. | Dotfiles now has an optional entry point importing generated colors; live deployment not performed. |

### Validation performed

Theme TOML was validated; adapters were regenerated and compared. Shell, Lua and Python parsers passed for changed scripts. Dotfiles push/pull use preview by default, refuse differing or dirty paths, snapshot reviewed overwrites and exclude generated Yazi theme output from pull. Pluto deployment was applied as documented above, Hyprland reloaded successfully and Rofi was opened for visual inspection. Dotfiles remain source-only. See [Troubleshooting](TROUBLESHOOTING.md) and [Roadmap](ROADMAP.md) for limitations and next steps.

## Phase III native launcher work — 2026-12-08

### Findings and severity

| Severity | Finding | Evidence / state |
|---|---|---|
| **High** | Pluto Config/Web desktop entries were stored under `~/.config/rofi/applications`, which is not an XDG application directory consumed by Rofi `drun`. | Confirmed from the Rofi manual's `drun` source and XDG desktop-entry locations; repository mapping now targets `~/.local/share/applications/plutode`. Not live-deployed. |
| **High** | Desktop entry `Exec` used a shell-escaped `$HOME` literal; the desktop-entry parser preserved the backslash so the shell would not expand it. | Replaced with a portable Python `expanduser` dispatch; `desktop-file-validate` and GIO parsing pass. GUI activation could not be exercised. |
| **Medium** | `-no-sort` plus numeric file names did not guarantee the stated first/second row ordering. | Rofi's `-no-sort` disables match sorting. The launcher now enables sorting and uses numbered display names; actual empty-query row order still needs interactive verification. |
| **Medium** | `AppLauncher.qml` was registered in `qmldir` but not instantiated, and `UiState` lacked the referenced launcher state. Its old gesture handler had no producer found in the repository. | Replaced the non-instantiated, incomplete launcher code with native app search; no active gesture behavior was removed. New singleton state and `launcher` IPC target are implemented in source. |
| **Medium** | Super release toggles the cockpit, so adding Super+Space without coordination could invoke both actions. | New IPC sets a bounded chord guard consumed by the Super-release cockpit handler. The key is free in the last live bind inventory; source binding is not deployed. |
| **Unverified** | Native application search, icons, keyboard focus, per-app launch and Rofi visual navigation have not been tested interactively. | CUA reported no available apps/browser surface; normal shell commands could not connect to Wayland. Quickshell/QML static validation passed. |

Config/Web desktop-entry commands were parsed through GIO and exercised with isolated command stubs: repository/directory selection routed to Yazi, a theme file routed to Neovim, and a query containing spaces, ampersand, plus and quotes was correctly URL-encoded. Rofi keybinding output confirms Return, Escape, Down and Shift+Left/Right bindings; this does not verify UI ordering, app launch or repeat open/close. Lua, shell, desktop-file and Rofi theme parsers passed. QML static tools were inconclusive: `qmllint` returned silent code 255 and `qmlformat` returned silent code 1 for AppLauncher; the pre-existing CommandCenter also returns silent nonzero statuses. An isolated five-second Quickshell instance loaded the launcher with `Configuration Loaded`, no QML error, the existing Qt build/runtime warning and a missing optional icon warning. Hyprland verification reported `config ok` plus the expected Socket2 warning. No live configuration was changed and no live service was reloaded. A nine-operation, no-deletion deploy plan is prepared at `/tmp/pluto-phase3-deploy-plan-final.json`; it has not been applied. See [Deployment](DEPLOYMENT.md) for the exact mapping and approval boundary.
