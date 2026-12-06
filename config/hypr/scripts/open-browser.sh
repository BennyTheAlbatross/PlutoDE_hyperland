#!/usr/bin/env bash
set -euo pipefail

desktop_file="$(xdg-settings get default-web-browser)"
if [[ -n "$desktop_file" ]]; then
  gtk-launch "$desktop_file"
else
  notify-send "Browser" "No default web browser is configured"
  exit 1
fi
