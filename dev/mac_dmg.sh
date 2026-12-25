#!/bin/bash
# Packages TrnL Play.app into a drag-and-drop macOS DMG installer:
#   ./dev/mac_dmg.sh [output-folder] [path-to-app]
# If no .app path is given, dev/mac_app.sh builds one first.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
out="$(mkdir -p "${1:-.}" && cd "${1:-.}" && pwd)"
app_in="${2:-}"
version="$(sed -n 's/^pub VERSION = "\(.*\)"$/\1/p' "$root/trnl_play/version.iyi")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

if [ -n "$app_in" ]; then
  app="$app_in"
else
  "$root/dev/mac_app.sh" "$work"
  app="$work/TrnL Play.app"
fi

if [ ! -d "$app" ]; then
  echo "error: app bundle not found at $app" >&2
  exit 1
fi

stage="$work/stage"
mkdir -p "$stage"
cp -R "$app" "$stage/TrnL Play.app"
ln -s /Applications "$stage/Applications"

dmg="$out/TrnLPlay-mac.dmg"
rm -f "$dmg" "$dmg.sha256"
hdiutil create \
  -volname "TrnL Play" \
  -srcfolder "$stage" \
  -ov \
  -format UDZO \
  -imagekey zlib-level=9 \
  "$dmg" > /dev/null

shasum -a 256 "$dmg" | awk -v name="$(basename "$dmg")" '{print $1 "  " name}' | tee "$dmg.sha256"
echo "$dmg: $version, $(du -sh "$dmg" | cut -f1 | tr -d ' ')"
