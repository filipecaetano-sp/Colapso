#!/usr/bin/env bash
# Store only Android templates, not the large multi-platform archive or keys.
set -euo pipefail
: "${GODOT_VERSION:?GODOT_VERSION required}"
test "$GODOT_VERSION" = 4.6-stable
dest="$HOME/.local/share/godot/export_templates/4.6.stable"
mkdir -p "$dest"
valid() {
  test -s "$dest/android_source.zip" &&
  unzip -tq "$dest/android_source.zip" >/dev/null &&
  unzip -Z1 "$dest/android_source.zip" | grep -Fx 'build.gradle' >/dev/null &&
  test -s "$dest/android_debug.apk" &&
  unzip -tq "$dest/android_debug.apk" >/dev/null &&
  test -s "$dest/android_release.apk" &&
  unzip -tq "$dest/android_release.apk" >/dev/null &&
  test -s "$dest/version.txt" &&
  grep -Fxq '4.6.stable' "$dest/version.txt"
}
if ! valid; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  base="https://github.com/godotengine/godot-builds/releases/download/$GODOT_VERSION"
  curl -fL --retry 4 --retry-all-errors --retry-max-time 420 --connect-timeout 20 --max-time 300 "$base/Godot_v${GODOT_VERSION}_export_templates.tpz" -o "$tmp/templates.tpz"
  unzip -tq "$tmp/templates.tpz"
  unzip -q "$tmp/templates.tpz" 'templates/android_source.zip' 'templates/android_debug.apk' 'templates/android_release.apk' 'templates/version.txt' -d "$tmp"
  for file in android_source.zip android_debug.apk android_release.apk version.txt; do
    install -m 644 "$tmp/templates/$file" "$dest/$file"
  done
fi
valid
echo "PASS pinned Android export templates"
