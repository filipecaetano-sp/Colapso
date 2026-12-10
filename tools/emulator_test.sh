#!/usr/bin/env bash
set -euo pipefail
pkg=com.filipecaetano.colapso.rebuild
adb wait-for-device
adb install --no-streaming -r build/Colapso-0.0.2.apk | tee /tmp/android.log
grep -x Success /tmp/android.log
component="$(adb shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER "$pkg" | tr -d '\r' | tail -n1)"
[[ "$component" == "$pkg/"* ]]
adb logcat -c
adb shell am start -W -n "$component" | tee -a /tmp/android.log
grep -F 'Status: ok' /tmp/android.log
sleep 12
adb shell pidof "$pkg" | grep -E '[0-9]+'
adb logcat -d >> /tmp/android.log
grep -F 'PASS laboratory loaded:' /tmp/android.log
adb exec-out screencap -p > build/android-preview.png
test -s build/android-preview.png
echo 'PASS Android install, startup, laboratory initialization and capture'
