#!/usr/bin/env sh
# Generate the cyberdream aurora background from the theme's own palette
# (cyberdream.nvim's cyan/purple/blue/magenta over the #16181a base). Built with
# ImageMagick so it's license-clean; the recipe is tracked while the PNG stays
# local (see .gitignore). Running this is optional — if the PNG is missing,
# Ghostty falls back to the solid #16181a background.
#
#   Requires: ImageMagick (magick).  Usage: sh generate-cyberdream.sh
set -e
out="$(cd "$(dirname "$0")" && pwd)/cyberdream.png"
magick -size 1280x720 xc:'#16181a' \
  \( -size 1280x720 xc:none \
     -fill 'rgba(94,241,255,0.55)'  -draw 'circle 260,180 260,55' \
     -fill 'rgba(189,94,255,0.50)'  -draw 'circle 1020,165 1020,45' \
     -fill 'rgba(94,161,255,0.45)'  -draw 'circle 450,600 450,480' \
     -fill 'rgba(255,94,241,0.40)'  -draw 'circle 1090,640 1090,530' \
     -fill 'rgba(94,241,255,0.28)'  -draw 'circle 750,380 750,290' \
     -blur 0x105 \) \
  -compose over -composite \
  "$out"
echo "wrote $out"
