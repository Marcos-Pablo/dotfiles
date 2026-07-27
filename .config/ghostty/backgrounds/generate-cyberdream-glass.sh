#!/usr/bin/env sh
# "Glassy" cyberdream backdrop — the author's wallhaven synthwave wallpaper,
# heavily blurred and dimmed to replicate the wezterm blurred-transparency look
# (Ghostty can't blur a background-image live, so we bake the blur in).
#
# Reads a LOCAL source that is NOT tracked (copyrighted wallpaper); the output
# PNG stays local too via .gitignore. If the source is missing, Ghostty falls
# back to the solid #16181a background.
#
#   Requires: ImageMagick + ~/Documents/wallhaven.jpg
set -e
src="$HOME/Documents/wallhaven.jpg"
out="$(cd "$(dirname "$0")" && pwd)/cyberdream-glass.png"
[ -f "$src" ] || { echo "source $src not found; skipping (solid bg fallback)"; exit 0; }
magick "$src" -resize 1920x1080^ -gravity center -extent 1920x1080 \
  -blur 0x45 -modulate 52,85 \
  "$out"
echo "wrote $out"
