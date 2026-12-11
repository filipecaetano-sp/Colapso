#!/usr/bin/env bash
set -euo pipefail
pkg=com.filipecaetano.colapso.rebuild
: "${COLAPSO_APK:?Missing build configuration}" "${COLAPSO_VERSION_CODE:?Missing version code}"
adb wait-for-device
# Verify clean installation separately from the upgrade path.
adb install --no-streaming "$COLAPSO_APK" | tee /tmp/android-clean-install.log
grep -x Success /tmp/android-clean-install.log
adb uninstall "$pkg" | grep -x Success
adb install --no-streaming -r /tmp/previous-colapso.apk | tee /tmp/android.log
grep -x Success /tmp/android.log
# Use the app-private working directory for an unambiguous data preservation marker.
adb shell "run-as $pkg sh -c 'echo COLAPSO-UPDATE-TEST > colapso-update-marker'"
adb install --no-streaming -r "$COLAPSO_APK" 2>&1 | tee -a /tmp/android.log
[[ "$(grep -cx Success /tmp/android.log)" == 2 ]]
adb shell run-as "$pkg" cat colapso-update-marker | tr -d '\r' | grep -x COLAPSO-UPDATE-TEST
adb shell dumpsys package "$pkg" | grep -F "versionCode=$COLAPSO_VERSION_CODE " | tee -a /tmp/android.log
component="$(adb shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER "$pkg" | tr -d '\r' | tail -n1)"
[[ "$component" == "$pkg/"* ]]
adb shell am force-stop "$pkg"
# Godot Android user:// points to the private files directory. A unique request
# prevents stale files from previous installs passing the gate.
nonce="${GITHUB_RUN_ID:-local}-${GITHUB_RUN_ATTEMPT:-1}"
adb shell "run-as $pkg sh -c 'mkdir -p files; rm -f files/colapso-ci-frame.png files/colapso-ci-frame.json; echo $nonce > files/colapso-ci-capture.request'"
adb logcat -c
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard || true
adb shell am start -W -n "$component" | tee -a /tmp/android.log
grep -F 'Status: ok' /tmp/android.log
ready=0
for attempt in $(seq 1 45); do
  if adb shell run-as "$pkg" test -s files/colapso-ci-frame.json && adb shell run-as "$pkg" test -s files/colapso-ci-frame.png; then
    ready=1
    break
  fi
  sleep 2
done
if [[ "$ready" != 1 ]]; then
  adb logcat -d >> /tmp/android.log
  adb shell dumpsys activity activities > /tmp/android-activity.log || true
  adb shell run-as "$pkg" ls -la files >> /tmp/android.log || true
  adb exec-out screencap -p > build/android-display.png || true
  echo "::error::Game did not produce a fresh rendered viewport frame"
  exit 1
fi
adb exec-out run-as "$pkg" cat files/colapso-ci-frame.png > build/android-preview.png
adb exec-out run-as "$pkg" cat files/colapso-ci-frame.json > build/android-frame.json
test -s build/android-preview.png
test -s build/android-frame.json
adb shell pidof "$pkg" | grep -E '[0-9]+'
adb logcat -d >> /tmp/android.log
grep -E '[0-9]+ directions; layered room and interaction' /tmp/android.log
if grep -Ei 'godot.*(SCRIPT ERROR|Parse Error|Assertion failed)' /tmp/android.log; then exit 1; fi
grep -F "PASS CI viewport frame $nonce " /tmp/android.log
adb shell dumpsys activity activities > /tmp/android-activity.log || true
adb exec-out screencap -p > build/android-display.png
test -s build/android-display.png
# Fail explicitly on canvas shader errors rather than treating startup as rendering success.
if grep -Ei 'godot.*(CanvasShaderGLES3:.*(failed|error)|Fragment shader active uniforms exceed)' /tmp/android.log; then
  echo "::error::Android graphics backend failed shader compilation; framebuffer is not valid proof"
  exit 1
fi
echo 'PASS Android upgrade, private data preservation, startup and fresh Godot frame'
