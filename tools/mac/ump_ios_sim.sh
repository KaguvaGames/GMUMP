#!/bin/bash
# Runs an app of ump_ios_build.sh in an iOS simulator of its own and waits for the self-test.
#     bash tools/mac/ump_ios_sim.sh [app] [output folder] [seconds]
# When Google shows a real form ("UMP FORM OPEN" in the log), it takes pictures for a person to look at.
set -u
APP="${1:-/tmp/gmump_ios_sim/GMUMP.app}"; OUT="${2:-/tmp/gmump_ios_sim/out}"; MAX="${3:-420}"
SIM_NAME=gmump_autotest_sim; B=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$APP/Info.plist")
rm -rf "$OUT"; mkdir -p "$OUT"
UDID=$(xcrun simctl list devices | grep " $SIM_NAME (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
if [ -z "$UDID" ]; then
    # a runtime named like iOS-27-2-iPhone19-4 makes only one phone model: skip such runtimes
    RUNTIME=$(xcrun simctl list runtimes | grep -E "^iOS " | grep -v unavailable | grep -v -- "-iPhone[0-9]" | tail -1 | sed -E 's/.* - (com\.apple\.[^ ]+).*/\1/')
    TYPE=$(xcrun simctl list devicetypes | grep -E "^iPhone 17 \(" | head -1 | sed -E 's/.*\((com\.apple\.[^)]+)\).*/\1/')
    UDID=$(xcrun simctl create "$SIM_NAME" "$TYPE" "$RUNTIME")
fi
trap 'xcrun simctl shutdown "$UDID" 2>/dev/null; [ -n "${KEEP:-}" ] || xcrun simctl delete "$UDID" 2>/dev/null' EXIT
xcrun simctl boot "$UDID" 2>/dev/null; xcrun simctl bootstatus "$UDID" -b > /dev/null 2>&1
xcrun simctl uninstall "$UDID" "$B" 2>/dev/null
xcrun simctl install "$UDID" "$APP" || { echo "INSTALL FAILED"; exit 1; }
# PRESS="Consent;Manage options|Confirm choices": the buttons to press in form 1; form 2 (| = one after the other).
# tests/ios_press.m is put into the app for that, in the simulator only.
# OFFLINE=1: the same helper makes every web request fail, as without network.
if [ -n "${PRESS:-}${OFFLINE:-}" ]; then
    xcrun -sdk iphonesimulator clang -arch arm64 -mios-simulator-version-min=15.0 -dynamiclib -fobjc-arc -framework UIKit -framework WebKit \
        -o "$OUT/press.dylib" "$(dirname "$0")/../../tests/ios_press.m" && codesign -f -s - "$OUT/press.dylib" 2>/dev/null
    export SIMCTL_CHILD_DYLD_INSERT_LIBRARIES="$OUT/press.dylib" SIMCTL_CHILD_UMP_PRESS="${PRESS:-}"
    [ -n "${OFFLINE:-}" ] && export SIMCTL_CHILD_UMP_OFFLINE=1
fi
xcrun simctl launch --console-pty "$UDID" "$B" > "$OUT/console.log" 2>&1 & LPID=$!
DATA=""; S=0; SHOT=0
while [ $S -lt $MAX ]; do
    sleep 2; S=$((S + 2))
    [ -z "$DATA" ] && DATA=$(xcrun simctl get_app_container "$UDID" "$B" data 2>/dev/null)
    LOG=$(find "$DATA" -name gmump_autotest_log.txt 2>/dev/null | head -1)
    F=$(grep -c "UMP FORM OPEN" "$OUT/console.log"); [ "$F" -gt 0 ] && [ $SHOT -lt 40 ] && { SHOT=$((SHOT + 1)); xcrun simctl io "$UDID" screenshot "$OUT/form_$SHOT.png" >/dev/null 2>&1; }
    [ -n "$LOG" ] && grep -q "RESULT=" "$LOG" && break
    kill -0 $LPID 2>/dev/null || { echo "app ended"; break; }
done
xcrun simctl io "$UDID" screenshot "$OUT/end.png" >/dev/null 2>&1
xcrun simctl terminate "$UDID" "$B" 2>/dev/null; kill $LPID 2>/dev/null
if [ -n "${LOG:-}" ]; then cp "$LOG" "$OUT/"; grep "UMPPRESS" "$OUT/console.log" | cut -c1-600; grep -v "^PASS \[read\]" "$LOG"; else echo "NO LOG after ${S}s"; tail -30 "$OUT/console.log"; fi
