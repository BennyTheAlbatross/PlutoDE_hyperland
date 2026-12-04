#!/usr/bin/env bash
set -euo pipefail

active_json=$(hyprctl -j activewindow)
address=$(jq -r '.address // empty' <<< "$active_json")
[[ -n "$address" ]] || exit 0

state_dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/pluto-window-opacity"
mkdir -p "$state_dir"
state_file="$state_dir/${address#0x}"

if [[ -f "$state_file" ]]; then
    original_opacity=$(cat "$state_file")
    [[ "$original_opacity" =~ ^[0-9]+([.][0-9]+)?$ ]] || original_opacity=1.0
    value="$original_opacity override $original_opacity override $original_opacity override"
    hyprctl dispatch "hl.dsp.window.set_prop({ prop = \"opacity\", value = \"$value\" })" >/dev/null
    rm -f "$state_file"
else
    original_opacity=$(hyprctl getprop active opacity)
    [[ "$original_opacity" =~ ^[0-9]+([.][0-9]+)?$ ]] || original_opacity=1.0
    printf '%s\n' "$original_opacity" > "$state_file"
    # All three values are overridden, including fullscreen opacity.
    hyprctl dispatch 'hl.dsp.window.set_prop({ prop = "opacity", value = "0.5 override 0.5 override 0.5 override" })' >/dev/null
fi
