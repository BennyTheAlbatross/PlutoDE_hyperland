> Recovery status, 2026-12-10: the runtime load caused a compositor reload loop. It was rolled back with transaction `20261210-220523-515263bc`. The live and canonical Hyprland/Background files match their exact pre-bridge snapshots, the installed binary was removed, and its deployment-manifest entry was removed. A clean Hyprland session was started and reported no config errors and no loaded plugins. Do not deploy or load this candidate without a separate fix and isolated compositor testing. The prior wallpaper-only drag remains active.

# Shared window and planet dragging — DISABLED after failed runtime load

The existing Lua swipe drives planet wallpapers while real windows wait for release. This bridge also applies that normalized position to real workspace render offsets. It previews the adjacent workspace, including empty numbered orbits and the 10/1 boundary. Neither window geometry nor tiling is changed. The 180ms release animation broadcasts its position through compositor IPC, so the wallpaper and windows use one clock.

Only three Lua callbacks are exposed: begin, update and finish. The bridge checks the compositor ABI hash, checks session-lock and monitor/workspace validity, restores preview state on cancellation/unload, and refuses to pull another monitor's workspace into a preview. It does not patch compositor functions or spawn per-frame processes. Pinned windows retain the compositor's pinned-window behavior.

Build: `bash plugins/workspace-drag/build.sh`. This runs pure motion tests and builds against the currently installed Hyprland headers. Build products are ignored in Git. Required dependencies: C++23 compiler, pkg-config, matching Hyprland development headers and Lua headers. Rebuild after a Hyprland upgrade; mismatched builds are rejected and the existing wallpaper-only fallback remains available.

Prepared deployment plan: `/tmp/pluto-window-drag-plan-v2.json`, selecting the bridge binary, `hyprland.lua` and `Background.qml` only. No plugin has been loaded. The live desktop is unchanged by this preparation. Loading a new native compositor plugin requires the approval specified in the repository's AGENTS.md.

After approval: review/regenerate the exact plan if needed, apply it, reload Hyprland to load/register the bridge, and restart Quickshell to load the completion event handler. Verify dragging in both directions, cancellation, release, empty workspaces and wraparound; compositor gesture feel requires a physical trackpad check. Build and symbol checks cannot establish runtime compositor behavior.

Recovery: roll back the resulting three-file transaction through a reviewed Pluto rollback plan, reload Hyprland, unload the plugin with `hyprctl plugin unload ~/.local/lib/plutode/pluto-workspace-drag.so`, then restart Quickshell. Keep the binary until unload completes if manually restoring files. The pre-existing wallpaper-only callback is the fallback; unrelated desktop files are untouched.
