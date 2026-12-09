#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
out="${1:-$root/build/dedicated}"
mkdir -p "$out/systems" "$out/scenes"
version="$(sed -n 's/^config\/version="\([^"]*\)"$/\1/p' "$root/project.godot")"
test -n "$version"
for name in coop_state coop_combat coop_codec coop_link server_identity server_rooms server_clans server_progress server_guard multiplayer_lobby; do
  cp "$root/systems/$name.gd" "$out/systems/"
done
cp "$root/scenes/dedicated_server.tscn" "$out/scenes/"
cat > "$out/project.godot" <<EOF
config_version=5
[application]
config/name="COLAPSO Server"
config/version="$version"
run/main_scene="res://scenes/dedicated_server.tscn"
config/features=PackedStringArray("4.6", "GL Compatibility")
[rendering]
renderer/rendering_method="gl_compatibility"
EOF
cp "$root/server/start.sh" "$out/start.sh"
chmod +x "$out/start.sh"
printf 'Dedicated source package: %s (version %s)\n' "$out" "$version"
