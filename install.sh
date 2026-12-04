#!/usr/bin/env bash
set -Eeuo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
target_home=${HOME}
dry_run=false
symlink=false
non_interactive=false

usage() { echo "Usage: $0 [--dry-run] [--symlink] [--non-interactive] [--target-home PATH]"; }
while (($#)); do
    case $1 in
        --dry-run) dry_run=true ;;
        --symlink) symlink=true ;;
        --non-interactive) non_interactive=true ;;
        --target-home) shift; target_home=${1:?missing target path} ;;
        --help|-h) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done
[[ $target_home == /* && $target_home != / ]] || { echo "Unsafe target home: $target_home" >&2; exit 2; }

stamp=$(date +%Y%m%d-%H%M%S)
backup="$target_home/.local/state/PlutoDE-Hyprland/backups/$stamp"

run() { if $dry_run; then printf 'would run:'; printf ' %q' "$@"; echo; else "$@"; fi; }
deploy() {
    local source=$1 destination=$2 target="$target_home/$2"
    if [[ -e $target || -L $target ]]; then
        run mkdir -p "$backup/$(dirname "$destination")"
        run cp -a "$target" "$backup/$destination"
        run rm -rf "$target"
    fi
    run mkdir -p "$(dirname "$target")"
    if $symlink; then run ln -s "$root/$source" "$target"; else run cp -a "$root/$source" "$target"; fi
}

if ! $non_interactive && ! $dry_run; then
    read -r -p "Install PlutoDE Hyprland into $target_home? Managed paths will be backed up. [y/N] " answer
    [[ $answer == y || $answer == Y || $answer == yes || $answer == YES ]] || exit 0
fi

if ! $dry_run; then "$root/scripts/render-wallpapers.sh"; fi
deploy config/hypr .config/hypr
deploy config/quickshell .config/quickshell
deploy config/rofi .config/rofi
deploy config/gtk/gtk-3.0 .config/gtk-3.0
deploy config/gtk/gtk-4.0 .config/gtk-4.0
deploy wallpapers/rendered Pictures/plutode/rendered
deploy wallpapers/overlays Pictures/plutode/overlays
deploy wallpapers/starfield.png Pictures/plutode/starfield.png
deploy assets/themes/Chicago95 .themes/Chicago95
deploy assets/icons/Chicago95 .local/share/icons/Chicago95
deploy assets/cursors/Chicago95_Standard_Cursors_Black .local/share/icons/Chicago95_Standard_Cursors_Black

if ! $dry_run && [[ $target_home == "$HOME" ]]; then
    "$target_home/.config/hypr/scripts/appearance.sh"
fi

echo "Install complete$($dry_run && echo ' (dry run)' || true)."
$dry_run || echo "Backups, if any: $backup"
if [[ ${XDG_CURRENT_DESKTOP:-} == *Hyprland* || ${XDG_SESSION_DESKTOP:-} == *Hyprland* ]]; then
    echo "Hyprland session detected. Apply with: hyprctl reload; qs kill; qs --daemonize"
else
    echo "Select Hyprland at your next login. Configuration: ~/.config/hypr/hyprland.lua"
fi
