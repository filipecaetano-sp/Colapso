#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export COLAPSO_SERVER_BIND="${COLAPSO_SERVER_BIND:-127.0.0.1}"
export COLAPSO_SERVER_PORT="${COLAPSO_SERVER_PORT:-24561}"
export COLAPSO_SERVER_MISSION="${COLAPSO_SERVER_MISSION:-survival}"
exec "${GODOT_BIN:-godot}" --headless --path . res://scenes/dedicated_server.tscn
