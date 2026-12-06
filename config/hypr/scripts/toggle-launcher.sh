#!/usr/bin/env bash

if pgrep -x rofi >/dev/null; then
    pkill -x rofi
else
    exec rofi -config "$HOME/.config/rofi/plutode.rasi" -modi drun,run -show drun
fi

