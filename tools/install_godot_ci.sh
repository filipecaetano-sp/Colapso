#!/usr/bin/env bash
# Share a pinned engine binary between fast CI and full release CI.
set -euo pipefail
: "${GODOT_VERSION:?GODOT_VERSION required}"
cache="$HOME/.cache/colapso/godot"
binary="$cache/Godot_v${GODOT_VERSION}_linux.x86_64"
mkdir -p "$cache"
valid() {
  test -x "$binary" && "$binary" --version | grep -F "${GODOT_VERSION/-/.}." >/dev/null
}
if ! valid; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  base="https://github.com/godotengine/godot-builds/releases/download/$GODOT_VERSION"
  curl -fL --retry 4 --retry-all-errors --retry-max-time 300 --connect-timeout 20 --max-time 240 "$base/Godot_v${GODOT_VERSION}_linux.x86_64.zip" -o "$tmp/godot.zip"
  unzip -tq "$tmp/godot.zip"
  unzip -q "$tmp/godot.zip" -d "$tmp"
  install -m 755 "$tmp/Godot_v${GODOT_VERSION}_linux.x86_64" "$binary"
fi
valid
sudo install -m 755 "$binary" /usr/local/bin/godot
godot --version
