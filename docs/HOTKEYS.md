# Hotkeys

This reference covers configured Pluto bindings and the new Rofi menu navigation. The last direct runtime comparison recorded 87 Hyprland identities on 2026-12-06; the menu additions use existing Alt+Space/Start entry points and add no compositor bindings.

## Applications and menus

| Shortcut | Action |
|---|---|
| Alt+Enter | Open terminal |
| Alt+Shift+Enter | Open floating terminal |
| Alt+Space | Toggle application launcher |
| In launcher: type | Search and launch applications immediately |
| In launcher: Shift+Right / Shift+Left | Next/previous Rofi mode; Run remains available |
| In launcher: Down | Select the pinned Config entry when the search is empty |
| In launcher: Down, Down | Select the pinned Web Search entry |
| In launcher: Enter | Open selected app or menu action |
| In Config/Web submenu: Escape | Return to application search |
| In launcher: Escape | Close launcher |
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
