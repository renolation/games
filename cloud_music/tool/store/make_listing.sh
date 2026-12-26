#!/bin/sh
# Dựng lại toàn bộ ảnh cửa hàng. Cần flutter trong PATH và Python có Pillow:
#   PYTHON=<python có Pillow> tool/store/make_listing.sh
set -eu
cd "$(dirname "$0")/../.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
python="${PYTHON:-python3}"
"$python" tool/store/draw_covers.py "$work/covers"
COVERS_DIR="$work/covers" SCREENSHOT_DIR="$work/shots" flutter test tool/store/screenshots_test.dart
"$python" tool/store/compose.py "$work/shots" android/fastlane/metadata/android/en-US/images
