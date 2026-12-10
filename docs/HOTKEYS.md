# Hotkeys

This reference covers configured Pluto bindings and launcher navigation. The last live runtime inventory before Phase III contained 87 Hyprland identities; Super+Space is active in the deployed configuration.

## Applications and menus

| Shortcut | Action |
|---|---|
| Alt+Enter | Open terminal |
| Alt+Shift+Enter | Open floating terminal |
| Alt+Space | Open/toggle Rofi Apps search |
| Super+Space | Open/toggle the native Quickshell application launcher |
| Rofi Apps: type | Search and launch applications immediately |
| Quickshell launcher: Up / Down | Select the previous / next application |
| Quickshell launcher: Enter | Launch the selected application |
| Quickshell launcher: Config button / Tab | Switch between Apps and Config |
| Quickshell launcher: Apps, empty search | Show up to three recent applications |
| Quickshell launcher: Config, type | Filter configuration entries |
| Quickshell launcher: Enter in Config | Open files in Neovim or directories in Yazi |
| Quickshell launcher: Escape in Config | Clear search, then return to Apps |
| Quickshell launcher: Escape in Apps | Clear search, then close |
| Rofi: Shift+Right / Shift+Left | Next/previous Rofi mode; Run remains available |
| Rofi Apps: Down, when search is empty | Select the Pluto Config entry when ordered first |
| Rofi Apps: Down, Down, when search is empty | Select Web Search when ordered second |
| Rofi: Enter | Open selected app or menu action |
| Rofi Config/Web submenu: Escape | Return to application search |
| Rofi Apps: Escape | Close Rofi |
| Alt+Shift+F / Super+Shift+F | Open PlutoYazi |
| Alt+Shift+V | Toggle clipboard history |
| Super (left, release) | Toggle cockpit |
| Alt+Shift+E / Super+Ctrl+Space | Toggle cockpit with power controls |
| Super+Ctrl+X | Toggle Codex menu |
| Alt+Shift+H | Toggle hotkey help |
| Escape, in cockpit | Close cockpit |
| Print | Capture a screen region |

## Windows and layout

| Shortcut | Action |
|---|---|
| Alt+Q | Close focused window |
| Alt+F | Toggle fullscreen |
| Alt+Shift+Space | Toggle floating/tiled |
| Alt+Left / Alt+J | Focus left |
| Alt+Down / Alt+K | Focus down |
| Alt+Up / Alt+L | Focus up |
| Alt+Right / Alt+; | Focus right |
| Alt+Shift+J | Move window left in layout |
| Alt+Shift+K | Move window down in layout |
| Alt+Shift+L | Move window up in layout |
| Alt+Shift+; | Move window right in layout |
| Alt+Shift+Left/Down/Up/Right | Move tiled window in that direction; nudge floating window 20 pixels |
| Alt+H | Preselect left split |
| Alt+V | Preselect downward split |
| Alt+E | Toggle split direction |
| Alt+S | Toggle window group |
| Alt+W | Next group member |
| Alt+A | Previous group member |
| Alt+Ctrl+Space | Cycle floating windows |
| Alt+left mouse drag | Move window |
| Alt+right mouse drag | Resize window |
| Drag window border | Resize window |

## Workspaces

| Shortcut | Action |
|---|---|
| Alt+1 | Mercury |
| Alt+2 | Venus |
| Alt+3 | Earth |
| Alt+4 | Mars |
| Alt+5 | Jupiter |
| Alt+6 | Saturn |
| Alt+7 | Uranus |
| Alt+8 | Neptune |
| Alt+9 | Pluto |
| Alt+0 | Sol |
| Alt+Shift+1…9 | Send window to workspace 1…9 |
| Alt+Shift+0 | Send window to Sol |
| Three-finger horizontal swipe | Switch workspace |

## Resize mode

| Shortcut | Action |
|---|---|
| Alt+R | Enter resize mode |
| Left / J | Shrink width by 10 pixels |
| Down / K | Grow height by 10 pixels |
| Up / L | Shrink height by 10 pixels |
| Right / ; | Grow width by 10 pixels |
| Enter / Escape / Alt+R | Leave resize mode |

## Overlays and opacity

| Shortcut | Action |
|---|---|
| Super+Shift+Enter | Toggle terminal special workspace |
| Super+F | Toggle floating/pinned transparent window overlay |
| Super+Shift+B / Alt+Shift+B | Toggle focused window between 50% and 100% opacity |
| Super+Shift+Up | Increase opacity by 10 percentage points |
| Super+Shift+Down | Decrease opacity by 10 percentage points |
| Super+Shift+O | Set opacity to 100% |

## Audio, brightness and reloads

| Shortcut | Action |
|---|---|
| Volume up / down | Adjust volume by 10 percentage points |
| Speaker mute | Toggle output mute |
| Microphone mute | Toggle input mute |
| Brightness up / down | Adjust brightness by 5 percentage points |
| Wheel over bar volume button | Adjust volume by 5 percentage points |
| Click cockpit Now Playing | Toggle media playback |
| Alt+Shift+C | Reload Hyprland configuration |
| Alt+Shift+R | Restart Quickshell |

## PlutoYazi custom shortcuts

| Shortcut | Action |
|---|---|
| Enter | Open file or enter directory |
| Shift+Enter / e | Edit in terminal |
| Shift+O | Open with application chooser |
| Space | Select and move down |
| y | Copy |
| x | Cut |
| p | Smart paste |
| r | Rename |
| a | Create |
| d | Move to trash |
| . | Toggle hidden files |
| Shift+T | Tailscale devices |
| Shift+M / g then m | Mount manager |
| Shift+F | Send with Taildrop |
| Shift+P | Maximize preview |
| Shift+B | Places and storage sidebar |

## tmux (dotfiles repository)

| Shortcut | Action |
|---|---|
| Ctrl+B, h/j/k/l | Move between panes |
| Ctrl+B, `\|` | Split left/right |
| Ctrl+B, - | Split top/bottom |
| Ctrl+B, Shift+H/J/K/L | Resize pane, repeatable |
| Ctrl+B, [ then h/j/k/l | Move through scrollback in vi copy mode |
| Ctrl+B, [ then v | Begin selection |
| Ctrl+B, [ then y | Copy selection; send to Wayland clipboard when `wl-copy` is available |
| Escape / Caps Lock, in copy mode | Exit copy mode |
| Mouse click | Select pane/window |
| Mouse wheel / drag | Scroll and select text in copy mode |
| Ctrl+B, r | Reload `~/.tmux.conf` |
| Ctrl+F | File search |
| ! | Open shell here |
| g then h | Home |
| g then d | Downloads |
| g then p | Projects |
| g then n | Network storage |

## Ly login screen

| Shortcut | Action |
|---|---|
| F1 | Shut down |
| F2 | Restart |
| F5 / F6 | Decrease / increase brightness |
| F7 | Show password |

Three-finger touchpad gestures (Neon and Classic): swipe up toggles the apps list; swipe down toggles the solar workspace overview; horizontal swipes switch workspaces.

Swipe up uses the restored full-screen PROGRAMS grid (`FullscreenLauncher.qml`, IPC `fullscreenLauncher`); Super+Space retains compact search. The full-screen grid has independent popup state and the original categories.

Vertical gestures reverse to dismiss: swipe down closes the full-screen app grid; swipe up closes the overview. With neither open, up opens the grid and down opens the overview. Repeating the opening direction keeps that view open.

Pluto Neon cursors: GPL-3.0 Bibata Modern Ice 2.0.7 derivative, rebuilt by `scripts/build_neon_cursors.py` from the retained release archive. The complete Xcursor theme is managed at `assets/cursors/Pluto-Neon` -> `~/.local/share/icons/Pluto-Neon`. Normal size is 28; `config/hypr/cursor-shake.lua` samples cursor position every 40 ms and requires four reversals plus 240 px of travel within 600 ms. A shake enlarges to 84 for 1.2 seconds, then restores 28; ordinary sweeps and large warps do not trigger it. No plugin or extra daemon. Cursor env, appearance startup script, GSettings and `hyprctl setcursor` agree. Reload Hyprland after deploying the Lua files and theme; existing client apps may need reopening to pick up their client-side theme. Roll back the exact Pluto transaction, restore the former GSettings theme/size and run `hyprctl setcursor Chicago95_Standard_Cursors_Black 24`.

The pointer hides after five seconds without movement (`cursor.inactive_timeout = 5`) and reappears on pointer movement.

Three-finger horizontal swipes now slide one numbered workspace per swipe: left advances, right goes back, including empty workspaces, wrapping 10 to 1 and 1 to 10. Only workspace compositor animations are enabled. The top overview slides down to open/up to close; the bottom app grid slides up to open/down to close. Vertical gestures bypass shortcut inhibitors.

Joplin notes: Alt+P or the J bar button opens a themed local-note browser. j/k selects notes; Enter enters reading, j/k scrolls, h returns; g/G goes to the first/last item or top/bottom; / searches, Escape leaves search; e opens the selected note in Joplin for editing; r refreshes. Escape returns from reading to note navigation. Notebook tabs below search include empty notebooks. h/l (in the note list) or Left/Right switches tabs, wrapping at the ends. In reading mode, h returns to the list.

Bar start button opens the swipe-up full-screen apps grid. Alt+Shift+V and the clipboard bar button open the themed clipboard applet: j/k or arrows selects, Enter copies, / searches, Escape closes. Paste normally with Ctrl+V. CopyQ remains the history backend.

Three-finger horizontal swipes now drag the planet wallpaper immediately with the gesture; release beyond 30% commits one numbered workspace (including empty orbits, wrapping 10/1), otherwise the wallpaper returns. Windows use the existing workspace slide when a switch commits. In the Joplin applet, New note / n starts a draft in the selected notebook (or the selected note’s notebook from All notebooks). Enter moves from title to body; Ctrl+S or Save creates the note via the local Joplin API. Closing the popup keeps an unsaved draft in memory; Discard explicitly clears it.

Joplin is a normal floating window: Alt+P shows/hides it; Alt+F uses compositor fullscreen; Alt+left-drag moves it and Alt+right-drag resizes it. Alt+Q or X closes/hides it. Other applets do not dismiss it. Escape returns to note navigation. Notebook selection and drafts stay in memory while hidden. The former custom F11/fullscreen mode is removed.

Joplin now embeds an actual Neovim process in the right pane, with the normal user configuration, plugins, registers, visual modes, undo and Ex command line. Notebook tabs and the note list remain in the same floating window. Ctrl+Alt+H focuses the notebook/note navigator, Ctrl+Alt+L focuses Neovim, and Ctrl+Alt+W cycles the two. These are local window shortcuts handled before Neovim input. Ctrl+W is left entirely native to Neovim (splits/window commands). F6 also swaps focus. Navigation h/l switches notebooks and j/k browses notes; Enter opens/focuses a note, i enters the editor. Browsing does not discard unsaved Neovim text; opening a different note requires saving first. Caps/Escape uses the existing caps:escape mapping. Native :w saves to Joplin, :wq saves and hides the window, :q! discards and closes. Alt+P hides/shows the same window and preserves its running Neovim process; Alt+F is compositor fullscreen. The earlier Vim-style emulation is superseded.
