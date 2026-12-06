#!/usr/bin/env bash
set -euo pipefail

address=$(hyprctl -j activewindow | jq -r '.address // empty')
[[ -n "$address" ]] || exit 0

state_dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/pluto-window-opacity-v2"
mkdir -p "$state_dir"
state_file="$state_dir/${address#0x}"

current=$(cat "$state_file" 2>/dev/null || echo 100)

case "${1:-toggle}" in
toggle)
  if ((current == 100)); then
    opacity=50
  else
    opacity=100
  fi
  ;;
increase)
  opacity=$((current + 10))
  ;;
decrease)
  opacity=$((current - 10))
  ;;
reset)
  opacity=100
  ;;
*)
  exit 1
  ;;
esac

((opacity > 100)) && opacity=100
((opacity < 10)) && opacity=10

value=$(awk -v n="$opacity" 'BEGIN {printf "%.2f", n/100}')

for prop in opacity opacity_inactive opacity_fullscreen; do
  hyprctl dispatch "hl.dsp.window.set_prop({
        prop = \"${prop}_override\",
        value = \"1\",
        window = \"address:$address\"
    })"

  hyprctl dispatch "hl.dsp.window.set_prop({
        prop = \"$prop\",
        value = \"$value\",
        window = \"address:$address\"
    })"
done

echo "$opacity" >"$state_file"
