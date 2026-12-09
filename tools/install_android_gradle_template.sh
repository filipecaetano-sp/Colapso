#!/usr/bin/env bash
# Reproduce Godot 4.6 ExportTemplateManager::install_android_template_from_file.
# Official default template only; do not rewrite AndroidManifest.xml or its providers.
set -euo pipefail
template_dir="${1:-$HOME/.local/share/godot/export_templates/4.6.stable}"
template="$template_dir/android_source.zip"
marker="$(basename "$template_dir")"
test "$marker" = "4.6.stable"
test -s "$template"
godot --version | grep -E '^4\.6\.stable\.'
# Ensure the official archive has the files expected by the export plugin.
python3 - "$template" <<'PY'
import sys, zipfile
from pathlib import PurePosixPath
with zipfile.ZipFile(sys.argv[1]) as z:
    names = set(z.namelist())
    expected = {"build.gradle", "gradlew", "gradle/wrapper/gradle-wrapper.jar", "gradle/wrapper/gradle-wrapper.properties", "src/main/AndroidManifest.xml"}
    missing = expected - names
    assert not missing, f"missing official template entries: {missing}"
    for name in names:
        path = PurePosixPath(name)
        assert not path.is_absolute() and ".." not in path.parts, f"unsafe template entry: {name}"
    assert z.testzip() is None, "template ZIP CRC failure"
    print("PASS official Gradle template structure and CRC")
PY
mkdir -p android/build
# CI starts with a fresh checkout. Refuse to overwrite a custom template.
if [[ -e android/build/build.gradle || -e android/.build_version ]]; then
  echo "Existing Android template detected; refusing silent overwrite" >&2
  exit 2
fi
unzip -q "$template" -d android/build
printf '%s\n' "$marker" > android/.build_version
touch android/build/.gdignore
chmod +x android/build/gradlew
test -s android/build/build.gradle
test -s android/build/src/main/AndroidManifest.xml
test -s android/build/gradle/wrapper/gradle-wrapper.jar
test "$(cat android/.build_version)" = "$marker"
printf 'PASS Gradle template installed: %s\n' "$marker"
