#!/usr/bin/env bash
set -euo pipefail
export PATH="/usr/local/bin:/usr/bin:/bin:${PATH:-}"
exec alacritty --working-directory "$HOME" -e /usr/bin/yazi
