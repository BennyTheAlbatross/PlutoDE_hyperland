#!/usr/bin/env bash
set -euo pipefail
mode=${1:-config}
rofi_cfg="$HOME/.config/rofi/plutode.rasi"
root="$HOME/plutoDE-hyprland"
[[ -d $root ]] || root="$HOME/src/plutoDE-hyprland"
dotfiles="$HOME/src/dotfiles"
terminal=alacritty
command -v "$terminal" >/dev/null || terminal=kitty
command -v "$terminal" >/dev/null || terminal=foot

open_target() {
    local path=$1
    if [[ -d $path ]]; then
        if command -v yazi >/dev/null; then
            "$terminal" -e yazi "$path" >/dev/null 2>&1 &
        else
            "$terminal" --working-directory "$path" >/dev/null 2>&1 &
        fi
    elif [[ -f $path ]]; then
        "$terminal" -e nvim "$path" >/dev/null 2>&1 &
    fi
}

case "$mode" in
  config)
    entries=("Theme picker" "Pluto DE repository" "Hyprland configuration" "Quickshell configuration" "Rofi configuration" "Universal Pluto theme" "Command centre settings" "Neovim configuration" "tmux configuration" "Yazi configuration" "Keybindings documentation" "Architecture documentation" "Agent instructions" "Deployment scripts")
    paths=("@theme" "$root" "$root/config/hypr" "$root/config/quickshell" "$root/config/rofi" "$root/themes/pluto.toml" "$root/config/plutode/menu.toml" "$dotfiles/nvim" "$dotfiles/.tmux.conf" "$dotfiles/yazi" "$root/KEYBINDINGS.md" "$root/docs/ARCHITECTURE.md" "$root/AGENTS.md" "$root/scripts")
    if [[ -d $dotfiles ]]; then
        entries+=("Dotfiles repository")
        paths+=("$dotfiles")
    fi
    selected=$(printf '%s\n' "${entries[@]}" | rofi -config "$rofi_cfg" -dmenu -i -no-custom -p "Config") || exec rofi -config "$rofi_cfg" -sort -modi drun,run -show drun
    for i in "${!entries[@]}"; do
        if [[ ${entries[$i]} == "$selected" ]]; then
            if [[ ${paths[$i]} == @theme ]]; then exec python3 "$root/scripts/switch_theme.py"; fi
            open_target "${paths[$i]}"; exit 0
        fi
    done
    ;;
  web)
    query=$(rofi -config "$rofi_cfg" -dmenu -p "Web search" -mesg "Enter a query; Escape returns to Apps") || exec rofi -config "$rofi_cfg" -sort -modi drun,run -show drun
    [[ -n $query ]] || exit 0
    url=$(python3 -c 'import pathlib,sys,tomllib,urllib.parse; cfg=pathlib.Path.home()/".config/plutode/menu.toml"; template=tomllib.loads(cfg.read_text())["search_url"] if cfg.exists() else "https://search.brave.com/search?q={query}"; print(template.format(query=urllib.parse.quote_plus(sys.argv[1])))' "$query")
    xdg-open "$url" >/dev/null 2>&1 &
    ;;
  *) echo "Usage: $0 [config|web]" >&2; exit 2 ;;
esac
