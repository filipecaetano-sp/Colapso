#!/usr/bin/env bash
set -euo pipefail
pkg=com.filipecaetano.colapso.rebuild
adb wait-for-device
adb install --no-streaming -r /tmp/previous-colapso.apk | tee /tmp/android.log
grep -x Success /tmp/android.log
# Use the app-private working directory for an unambiguous data preservation marker.
adb shell "run-as $pkg sh -c 'echo COLAPSO-UPDATE-TEST > colapso-update-marker'"
adb install --no-streaming -r build/Colapso-0.0.2.apk | tee -a /tmp/android.log
[[ "$(grep -cx Success /tmp/android.log)" == 2 ]]
adb shell run-as "$pkg" cat colapso-update-marker | tr -d '\r' | grep -x COLAPSO-UPDATE-TEST
adb shell dumpsys package "$pkg" | grep 'versionCode=2 ' | tee -a /tmp/android.log
component="$(adb shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER "$pkg" | tr -d '\r' | tail -n1)"
[[ "$component" == "$pkg/"* ]]
adb logcat -c
adb shell am start -W -n "$component" | tee -a /tmp/android.log
grep -F 'Status: ok' /tmp/android.log
sleep 12
adb shell pidof "$pkg" | grep -E '[0-9]+'
adb logcat -d >> /tmp/android.log
grep -F 'PASS laboratory loaded: 12 footprints; 8 directions; articulated locomotion' /tmp/android.log
if grep -Ei 'godot.*(SCRIPT ERROR|Parse Error|Assertion failed)' /tmp/android.log; then exit 1; fi
adb exec-out screencap -p > build/android-preview.png
test -s build/android-preview.png
echo 'PASS Android upgrade from 0.0.1, private data preservation, startup, articulated laboratory and capture'
