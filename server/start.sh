#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export COLAPSO_SERVER_BIND="${COLAPSO_SERVER_BIND:-127.0.0.1}"
export COLAPSO_SERVER_PORT="${COLAPSO_SERVER_PORT:-24561}"
export COLAPSO_SERVER_MISSION="${COLAPSO_SERVER_MISSION:-survival}"
export COLAPSO_SERVER_TRANSPORT="${COLAPSO_SERVER_TRANSPORT:-enet}"
umask 077
# Prevent concurrent writers of the same progress file (Linux util-linux flock).
if [[ -z "${COLAPSO_SERVER_PROGRESS:-}" ]]; then echo "COLAPSO_SERVER_PROGRESS required" >&2; exit 2; fi
exec 9>"${COLAPSO_SERVER_PROGRESS}.lock"
flock -n 9 || { echo "Progress store already in use" >&2; exit 2; }
exec "${GODOT_BIN:-godot}" --headless --path . res://scenes/dedicated_server.tscn
