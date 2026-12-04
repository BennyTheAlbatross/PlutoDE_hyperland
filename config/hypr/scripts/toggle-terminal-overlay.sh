#!/usr/bin/env bash
set -Eeuo pipefail

overlay_class="pluto-terminal-overlay"
overlay_workspace="terminal"

if hyprctl clients -j | jq -e --arg class "$overlay_class" \
    'any(.[]; .class == $class)' >/dev/null; then
    hyprctl dispatch togglespecialworkspace "$overlay_workspace"
    exit 0
fi

alacritty --class "$overlay_class" --title "Terminal Overlay" >/dev/null 2>&1 &

# The window rule places the terminal on its hidden special workspace. Wait for
# Hyprland to manage it before revealing that workspace on the current monitor.
for _ in {1..40}; do
    if hyprctl clients -j | jq -e --arg class "$overlay_class" \
        'any(.[]; .class == $class)' >/dev/null; then
        hyprctl dispatch togglespecialworkspace "$overlay_workspace"
        exit 0
    fi
    sleep 0.05
done

echo "Terminal overlay did not appear" >&2
exit 1
