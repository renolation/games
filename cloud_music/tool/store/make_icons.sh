#!/bin/sh
# Dựng lại mọi icon PNG từ icon.svg. Cần rsvg-convert và ImageMagick.
# Icon vector của Android nằm ở res/drawable, sửa hình thì sửa cả hai nơi.
set -eu
cd "$(dirname "$0")/../.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
rsvg-convert -w 1024 -h 1024 tool/store/icon.svg -o "$work/icon.png"
for item in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  magick "$work/icon.png" \( -size 1024x1024 xc:black -fill white \
    -draw 'roundrectangle 0,0 1023,1023 205,205' \) \
    -alpha off -compose CopyOpacity -composite -filter Lanczos \
    -resize "${item#*:}" -strip "PNG32:android/app/src/main/res/mipmap-${item%:*}/ic_launcher.png"
done
# iOS không nhận icon có kênh trong suốt.
for file in ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png; do
  size=$(magick identify -format '%w' "$file")
  magick "$work/icon.png" -alpha off -filter Lanczos -resize "$size" -strip "PNG24:$file"
done
