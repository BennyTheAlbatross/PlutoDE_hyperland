#!/usr/bin/env bash

if pgrep -x rofi >/dev/null; then
    pkill -x rofi
else
    # Sorting keeps the numbered Pluto Config/Web desktop entries at the top
    # when the query is empty; application search remains the default drun mode.
    exec rofi -config "$HOME/.config/rofi/plutode.rasi" -sort -modi drun,run -show drun
fi

