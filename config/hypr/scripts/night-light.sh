#!/usr/bin/env bash
set -u

temperature=3500

is_running() {
    pgrep -x hyprsunset >/dev/null 2>&1
}

enable() {
    if ! is_running; then
        hyprsunset -t "$temperature" >/dev/null 2>&1 &
    fi
}

disable() {
    if is_running; then
        pkill -x hyprsunset
    fi
}

case "${1:-status}" in
    on) enable ;;
    off) disable ;;
    toggle)
        if is_running; then disable; else enable; fi
        ;;
    schedule)
        hour=$(date +%H)
        if (( 10#$hour >= 18 || 10#$hour < 6 )); then enable; else disable; fi
        ;;
    status)
        if is_running; then printf 'on\n'; else printf 'off\n'; fi
        ;;
    *)
        printf 'usage: %s {on|off|toggle|schedule|status}\n' "$0" >&2
        exit 2
        ;;
esac
