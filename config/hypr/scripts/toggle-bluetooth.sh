#!/usr/bin/env bash

if pgrep -x blueman-manager >/dev/null; then
    pkill -x blueman-manager
else
    exec blueman-manager
fi

