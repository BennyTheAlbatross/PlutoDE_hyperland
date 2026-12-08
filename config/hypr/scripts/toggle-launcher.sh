#!/usr/bin/env bash

if pgrep -x rofi >/dev/null; then
    pkill -x rofi
else
    # Config and Web are pinned as the first two 00/01 desktop entries. With no
    # text, Down selects Config and the second Down selects Web; typing continues
    # to filter and launch applications immediately.
    exec rofi -config "$HOME/.config/rofi/plutode.rasi" -no-sort -modi drun,run -show drun
fi

