#!/usr/bin/env bash

if pgrep -x nwg-drawer >/dev/null; then
    exec nwg-drawer -open
else
    exec nwg-drawer -ovl -wm hyprland -c 6 -is 56 -spacing 18 -nofs -s drawer.css
fi
