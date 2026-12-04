#!/usr/bin/env bash
set -Eeuo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
source_dir="$root/wallpapers/source"
overlay_dir="$root/wallpapers/overlays"
rendered_dir="$root/wallpapers/rendered"
starfield="$root/wallpapers/starfield.png"

command -v magick >/dev/null || { echo "ImageMagick 7 (magick) is required" >&2; exit 1; }
mkdir -p "$overlay_dir" "$rendered_dir"

for source in "$source_dir"/*.jpg; do
    planet=${source##*/}; planet=${planet%.jpg}
    overlay="$overlay_dir/$planet.png"
    rendered="$rendered_dir/$planet.png"

    # Only flood-fill the near-black region connected to the image corners.
    # This retains dark surface detail inside each planet and creates soft alpha edges.
    magick "$source" -alpha on -bordercolor black -border 1 \
        -fuzz 9% -fill none -draw 'alpha 0,0 floodfill' -shave 1x1 \
        -channel A -blur 0x0.7 +channel "$overlay"

    size=852
    [[ $planet == jupiter ]] && size=1024
    [[ $planet == mercury || $planet == saturn ]] && size=1280
    magick "$starfield" -resize '1920x1080^' -gravity center -extent 1920x1080 \
        \( "$overlay" -resize "${size}x${size}>" \) -gravity center -composite "$rendered"
done

echo "Rendered transparent planet overlays and starfield wallpapers in $rendered_dir"

