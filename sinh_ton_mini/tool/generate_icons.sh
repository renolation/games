#!/bin/sh
# Tạo mọi cỡ biểu tượng từ các SVG trong tool/icon/.
# Cần: rsvg-convert (librsvg) và magick (ImageMagick).
set -eu
cd "$(dirname "$0")/.."
src=tool/icon
ios=ios/Runner/Assets.xcassets/AppIcon.appiconset
res=android/app/src/main/res

# App Store không nhận biểu tượng có kênh alpha.
opaque() { # svg cỡ file_ra
  rsvg-convert -w "$2" -h "$2" "$1" |
    magick png:- -background '#0369A1' -alpha remove -alpha off -strip "PNG24:$3"
}

for spec in 20:1 20:2 20:3 29:1 29:2 29:3 40:1 40:2 40:3 60:2 60:3 76:1 76:2 1024:1; do
  pt=${spec%:*}; scale=${spec#*:}
  opaque "$src/icon_full.svg" $((pt * scale)) "$ios/Icon-App-${pt}x${pt}@${scale}x.png"
done
opaque "$src/icon_full.svg" 167 "$ios/Icon-App-83.5x83.5@2x.png"

# Biểu tượng thường 48dp, lớp của biểu tượng thích ứng 108dp.
for spec in mdpi:48:108 hdpi:72:162 xhdpi:96:216 xxhdpi:144:324 xxxhdpi:192:432; do
  density=${spec%%:*}; sizes=${spec#*:}; legacy=${sizes%:*}; layer=${sizes#*:}
  dir="$res/mipmap-$density"
  opaque "$src/icon_full.svg" "$legacy" "$dir/ic_launcher.png"
  opaque "$src/icon_adaptive_background.svg" "$layer" "$dir/ic_launcher_background.png"
  rsvg-convert -w "$layer" -h "$layer" "$src/icon_adaptive_foreground.svg" \
    -o "$dir/ic_launcher_foreground.png"
done
