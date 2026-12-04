#!/usr/bin/env bash
set -u
prompt=${1:-}
if [[ -n $prompt ]]; then
    codex exec "$prompt"
fi
printf '\nPress Enter to close...'
read -r
