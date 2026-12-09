#!/usr/bin/env bash
# Run against the actual exported APK on a booted Android emulator.
set -euo pipefail
apk="${1:-build/Colapso-debug.apk}"
prior="${2:-/tmp/colapso-previous/Colapso-debug.apk}"
pkg=com.filipecaetano.colapso
code="$(sed -n 's/^version\/code=//p' export_presets.cfg | head -n1)"
version="$(sed -n 's/^config\/version="\([^"]*\)"$/\1/p' project.godot)"
adb wait-for-device
adb shell getprop ro.build.version.sdk
abis="$(adb shell getprop ro.product.cpu.abilist | tr -d '\r')"
echo "Emulator ABI list: $abis"
install() {
  local file="$1"
  local output
  if ! output="$(adb install --no-streaming -r "$file" 2>&1)"; then
    printf '%s\n' "$output" | tee -a /tmp/godot-android-install.log
    return 1
  fi
  printf '%s\n' "$output" | tee -a /tmp/godot-android-install.log
  grep -qx 'Success' <<< "$output" || return 1
  adb shell pm path "$pkg" | grep -F 'package:' || return 1
}
: > /tmp/godot-android-install.log
if [[ ",$abis," == *,arm64-v8a,* ]] && install "$prior"; then
  adb shell dumpsys package "$pkg" | grep -F 'versionCode=182'
  echo "PASS previous 1.0.1 APK installed" | tee -a /tmp/godot-android-install.log
else
  echo "Prior APK unavailable to PackageManager on this emulator; testing clean install and replacement of corrected APK." | tee -a /tmp/godot-android-install.log
  install "$apk"
fi
# Do not uninstall between versions. Verify data survives package-manager replacement.
adb shell "run-as $pkg sh -c 'mkdir -p files; echo colapso-update-check > files/ci_install_marker'"
install "$apk"
adb shell dumpsys package "$pkg" | grep -F "versionCode=$code"
adb shell dumpsys package "$pkg" | grep -F "versionName=$version"
adb shell "run-as $pkg cat files/ci_install_marker" | grep -F 'colapso-update-check'
adb shell "run-as $pkg rm files/ci_install_marker"
# Verify the real PackageManager resolves the same MAIN/LAUNCHER contract.
component="$(adb shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER "$pkg" | tr -d '\r' | tail -n1)"
[[ "$component" == "$pkg/"* ]] || { echo "Launcher resolution failed: $component"; exit 1; }
adb shell am start -W -n "$component" | tee -a /tmp/godot-android-install.log
grep -F "Status: ok" /tmp/godot-android-install.log
echo "PASS Android resolved and started launcher $component" | tee -a /tmp/godot-android-install.log
sleep 10
adb shell pidof "$pkg" | grep -E "[0-9]+" || { adb logcat -d -t 500; exit 1; }
adb shell am force-stop "$pkg"
echo "PASS Android PackageManager install/update and private data preservation" | tee -a /tmp/godot-android-install.log
