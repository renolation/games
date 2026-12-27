#!/bin/sh
# Proves that the sample data of lib/dev is not in a release build, also when
# somebody passes the switch by mistake. Run after:
#   flutter build apk --release --dart-define=SAMPLE_DATA=true
set -eu
cd "$(dirname "$0")/.."
apk=${1:-build/app/outputs/flutter-apk/app-release.apk}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unzip -q "$apk" 'lib/*/libapp.so' -d "$work"
status=0
for lib in "$work"/lib/*/libapp.so; do
  # Text of the real app must be found, or the search itself does not work.
  if ! grep -aq 'Convert a whole batch of photos' "$lib"; then
    echo "FAILED: the search finds no text at all in $lib"
    status=1
  fi
  for marker in 'SAMPLE DATA, NOT YOUR PHOTOS' 'sample:folder' 'SampleConverter'; do
    if grep -aq "$marker" "$lib"; then
      echo "FAILED: \"$marker\" is in $lib"
      status=1
    fi
  done
done
[ $status -eq 0 ] && echo "OK: no sample data in $apk"
exit $status
