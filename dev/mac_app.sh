#!/bin/bash
# Puts TrnL Play.app together: ./dev/mac_app.sh [folder], the current one
# unless given. The release build goes into a bundle with its icon and version,
# signed for this Mac only (ad hoc) unless TRNL_PLAY_SIGN names an identity.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
out="$(mkdir -p "${1:-.}" && cd "${1:-.}" && pwd)"
app="$out/TrnL Play.app"
version="$(sed -n 's/^pub VERSION = "\(.*\)"$/\1/p' "$root/trnl_play/version.iyi")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

cd "$root"
# The oldest macOS it opens on; without this, only the one it is built on. The
# same as in assets/Info.plist.
export MACOSX_DEPLOYMENT_TARGET=12.0
iyi build --release trnl_play.iyi -o "$work/TrnLPlay"

mkdir "$work/TrnLPlay.iconset"
for side in 16 32 128 256 512; do
  sips -z $side $side assets/icon.png --out "$work/TrnLPlay.iconset/icon_${side}x${side}.png" > /dev/null
  half=$((side / 2))
  case $half in
    16 | 128 | 256) cp "$work/TrnLPlay.iconset/icon_${side}x${side}.png" "$work/TrnLPlay.iconset/icon_${half}x${half}@2x.png" ;;
  esac
done

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$work/TrnLPlay" "$app/Contents/MacOS/TrnLPlay"
cp LICENSE THIRD-PARTY.txt "$app/Contents/Resources/"
iconutil -c icns "$work/TrnLPlay.iconset" -o "$app/Contents/Resources/TrnLPlay.icns"
sed "s/@VERSION@/$version/" assets/Info.plist > "$app/Contents/Info.plist"
plutil -lint -s "$app/Contents/Info.plist"
codesign --force --sign "${TRNL_PLAY_SIGN:--}" "$app" 2> /dev/null
codesign --verify --strict "$app"
echo "$app: $version, $(du -sh "$app" | cut -f1 | tr -d ' ')"
