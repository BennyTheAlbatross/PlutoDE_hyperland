#!/usr/bin/env bash
set -euo pipefail

active_json=$(hyprctl -j activewindow)
address=$(jq -r '.address // empty' <<< "$active_json")
[[ -n "$address" ]] || exit 0

state_dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/pluto-window-overlay"
mkdir -p "$state_dir"
state_file="$state_dir/${address#0x}"

if [[ -f "$state_file" ]]; then
    IFS=: read -r original_layout original_fullscreen original_opacity < "$state_file"
    hyprctl dispatch 'hl.dsp.window.alter_zorder({ mode = "bottom" })' >/dev/null
    hyprctl dispatch 'hl.dsp.window.pin({ action = "unset" })' >/dev/null
    opacity_value="$original_opacity override $original_opacity override $original_opacity override"
    hyprctl dispatch "hl.dsp.window.set_prop({ prop = \"opacity\", value = \"$opacity_value\" })" >/dev/null
    hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "fullscreen", action = "unset" })' >/dev/null
    if [[ "$original_layout" == tiled ]]; then
        hyprctl dispatch 'hl.dsp.window.float({ action = "toggle" })' >/dev/null
    fi
    if [[ "$original_fullscreen" -gt 0 ]]; then
        fullscreen_mode=0
        [[ "$original_fullscreen" == 1 ]] && fullscreen_mode=1
        mode="fullscreen"
        [[ "$fullscreen_mode" == 1 ]] && mode="maximized"
        hyprctl dispatch "hl.dsp.window.fullscreen({ mode = \"$mode\", action = \"set\" })" >/dev/null
    fi
    rm -f "$state_file"
else
    was_floating=$(jq -r '.floating // false' <<< "$active_json")
    original_fullscreen=$(jq -r '.fullscreen // 0' <<< "$active_json")
    original_opacity=$(hyprctl getprop active opacity)
    [[ "$original_opacity" =~ ^[0-9]+([.][0-9]+)?$ ]] || original_opacity=1.0
    if [[ "$original_fullscreen" -gt 0 ]]; then
        fullscreen_mode=0
        [[ "$original_fullscreen" == 1 ]] && fullscreen_mode=1
        mode="fullscreen"
        [[ "$fullscreen_mode" == 1 ]] && mode="maximized"
        hyprctl dispatch "hl.dsp.window.fullscreen({ mode = \"$mode\", action = \"unset\" })" >/dev/null
    fi
    if [[ "$was_floating" != true ]]; then
        hyprctl dispatch 'hl.dsp.window.float({ action = "set" })' >/dev/null
        printf 'tiled:%s:%s\n' "$original_fullscreen" "$original_opacity" > "$state_file"
    else
        printf 'floating:%s:%s\n' "$original_fullscreen" "$original_opacity" > "$state_file"
    fi
    hyprctl dispatch 'hl.dsp.window.pin({ action = "set" })' >/dev/null
    hyprctl dispatch 'hl.dsp.window.alter_zorder({ mode = "top" })' >/dev/null
    hyprctl dispatch 'hl.dsp.window.set_prop({ prop = "opacity", value = "0.8 override 0.8 override 0.8 override" })' >/dev/null
fi
