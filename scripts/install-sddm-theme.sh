#!/usr/bin/env bash
set -Eeuo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
source_theme="$root/config/sddm/themes/plutode-starfield"
target_theme="/usr/share/sddm/themes/plutode-starfield"
target_config="/etc/sddm.conf.d/90-plutode-theme.conf"
stamp=$(date +%Y%m%d-%H%M%S)
backup_dir="/var/lib/plutode/backups/sddm/$stamp"

[[ $EUID -eq 0 ]] || { echo "Run as root: sudo $0" >&2; exit 1; }
install -d -m 0755 "$backup_dir" /usr/share/sddm/themes /etc/sddm.conf.d
[[ ! -e $target_theme ]] || cp -a "$target_theme" "$backup_dir/theme"
[[ ! -e $target_config ]] || cp -a "$target_config" "$backup_dir/90-plutode-theme.conf"
rm -rf "$target_theme"
cp -a "$source_theme" "$target_theme"
printf '[Theme]\nCurrent=plutode-starfield\n' > "$target_config"
chmod -R a+rX "$target_theme"
echo "Installed PlutoDE SDDM theme. Backup: $backup_dir"
