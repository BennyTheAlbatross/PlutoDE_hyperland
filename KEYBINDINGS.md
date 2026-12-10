# Pluto keybindings

Canonical desktop reference: [docs/HOTKEYS.md](docs/HOTKEYS.md).

**Alt+Space** opens Rofi directly in Apps search. **Super+Space** opens the native Quickshell launcher. Apps is the default: type to search, or choose one of the three recent apps. Use **Tab** or the **Config** button to switch to searchable repository/configuration entries. **Up/Down** selects; **Enter** launches an app or opens the selected config in Neovim/Yazi; **Escape** clears the query, returns from Config, or closes Apps. A Super+Space chord is guarded from also triggering the existing Super-release cockpit action.

Rofi retains Apps as its default and Run remains available with **Shift+Right** / **Shift+Left**. Config and Web Search are numbered application entries intended to appear first when the query is empty. Their Down-arrow order has not yet been confirmed interactively on the live Rofi session; sorting is enabled to place these numbered entries ahead of ordinary names.

The dotfiles-owned tmux reference is included in [docs/HOTKEYS.md#tmux-dotfiles-repository](docs/HOTKEYS.md#tmux-dotfiles-repository). The tmux prefix remains **Ctrl+B**.

In tmux copy mode, **Escape** exits; **Caps Lock** acts as an additional Escape key under the Hyprland XKB setting.

Three-finger touchpad gestures (Neon and Classic): swipe up toggles the apps list; swipe down toggles the solar workspace overview; horizontal swipes switch workspaces.

Swipe up uses the restored full-screen PROGRAMS grid (`FullscreenLauncher.qml`, IPC `fullscreenLauncher`); Super+Space retains compact search. The full-screen grid has independent popup state and the original categories.

Vertical gestures reverse to dismiss: swipe down closes the full-screen app grid; swipe up closes the overview. With neither open, up opens the grid and down opens the overview. Repeating the opening direction keeps that view open.

Three-finger horizontal swipes now slide one numbered workspace per swipe: left advances, right goes back, including empty workspaces, wrapping 10 to 1 and 1 to 10. Only workspace compositor animations are enabled. The top overview slides down to open/up to close; the bottom app grid slides up to open/down to close. Vertical gestures bypass shortcut inhibitors.

Joplin notes: Alt+P or the J bar button opens a themed local-note browser. j/k selects notes; Enter enters reading, j/k scrolls, h returns; g/G goes to the first/last item or top/bottom; / searches, Escape leaves search; e opens the selected note in Joplin for editing; r refreshes. Escape returns from reading to note navigation. Notebook tabs below search include empty notebooks. h/l (in the note list) or Left/Right switches tabs, wrapping at the ends. In reading mode, h returns to the list.

Bar start button opens the swipe-up full-screen apps grid. Alt+Shift+V and the clipboard bar button open the themed clipboard applet: j/k or arrows selects, Enter copies, / searches, Escape closes. Paste normally with Ctrl+V. CopyQ remains the history backend.

Three-finger horizontal swipes now drag the planet wallpaper immediately with the gesture; release beyond 30% commits one numbered workspace (including empty orbits, wrapping 10/1), otherwise the wallpaper returns. Windows use the existing workspace slide when a switch commits. In the Joplin applet, New note / n starts a draft in the selected notebook (or the selected note’s notebook from All notebooks). Enter moves from title to body; Ctrl+S or Save creates the note via the local Joplin API. Closing the popup keeps an unsaved draft in memory; Discard explicitly clears it.

Joplin is a normal floating window: Alt+P shows/hides it; Alt+F uses compositor fullscreen; Alt+left-drag moves it and Alt+right-drag resizes it. Alt+Q or X closes/hides it. Other applets do not dismiss it. Escape returns to note navigation. Notebook selection and drafts stay in memory while hidden. The former custom F11/fullscreen mode is removed.

Joplin now embeds an actual Neovim process in the right pane, with the normal user configuration, plugins, registers, visual modes, undo and Ex command line. Notebook tabs and the note list remain in the same floating window. Ctrl+Alt+H focuses the notebook/note navigator, Ctrl+Alt+L focuses Neovim, and Ctrl+Alt+W cycles the two. These are local window shortcuts handled before Neovim input. Ctrl+W is left entirely native to Neovim (splits/window commands). F6 also swaps focus. Navigation h/l switches notebooks and j/k browses notes; Enter opens/focuses a note, i enters the editor. Browsing does not discard unsaved Neovim text; opening a different note requires saving first. Caps/Escape uses the existing caps:escape mapping. Native :w saves to Joplin, :wq saves and hides the window, :q! discards and closes. Alt+P hides/shows the same window and preserves its running Neovim process; Alt+F is compositor fullscreen. The earlier Vim-style emulation is superseded.
