#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
  copy)
    printf '%s' "${2:-}" | wl-copy
    notify-send "Tailscale" "Copied ${2:-}"
    ;;
  send)
    device="${2:?missing device}"
    shift 2
    tailscale file cp "$@" "${device}:"
    notify-send "Taildrop" "Sent $(($#)) file(s) to ${device}"
    ;;
  up)
    tailscale up
    ;;
  down)
    tailscale down
    ;;
  *)
    printf 'usage: %s {copy VALUE|send DEVICE FILE...|up|down}\n' "$0" >&2
    exit 2
    ;;
esac
