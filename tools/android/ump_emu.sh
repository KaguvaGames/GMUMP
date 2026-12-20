#!/bin/bash
# On the Mac mini: runs the self-test APK in the Android emulator and answers Google's real forms.
#     bash ump_emu.sh <apk> <output folder>
# First with network: PRESS="Consent;Manage options|Confirm choices;..." gives the buttons for form 1; form 2 (| = one
# after the other). Then again without network. ONLINE_ONLY=1 skips the second run. Closes the emulator if it opened it.
export ANDROID_HOME=~/Library/Android/sdk; A="$ANDROID_HOME/platform-tools/adb -s emulator-5554"
APK="$1"; O="$2"; P=$($ANDROID_HOME/build-tools/35.0.0/aapt2 dump packagename "$APK" 2>/dev/null); rm -rf "$O"; mkdir -p "$O"
# The emulator keeps its settings: switch the network on again and be sure, or the next run has none
net_on() { $A shell "svc wifi enable; svc data enable" >/dev/null 2>&1; for k in $(seq 20); do $A shell ping -c1 -W2 dl.google.com >/dev/null 2>&1 && return 0; sleep 2; done; echo "THE EMULATOR HAS NO NETWORK"; return 1; }
L=~/emu/.lock; mkdir -p ~/emu   # the same lock as emu_run.sh
for i in $(seq 1 1440); do mkdir $L 2>/dev/null && break; P0=$(cat $L/pid 2>/dev/null); [ -n "$P0" ] && ! kill -0 $P0 2>/dev/null && rm -rf $L; sleep 5; done
[ -d $L ] && [ ! -f $L/pid ] && echo $$ > $L/pid; [ "$(cat $L/pid 2>/dev/null)" = $$ ] || { echo "emulator busy"; exit 9; }
trap 'net_on; $A uninstall ${P:-none} >/dev/null 2>&1; $A shell sync; sleep 3; $A emu kill >/dev/null 2>&1; rm -rf $L' EXIT
# The emulator without a window (started here, so that this script needs no other)
UP=; booted() { $ANDROID_HOME/platform-tools/adb devices | grep -q "emulator-5554.*device" && [ "$($A shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; }
booted && UP=1
for i in 1 2; do
    [ -n "$UP" ] && break
    nohup $ANDROID_HOME/emulator/emulator -avd gmphone -no-window -gpu ${EMU_GPU:-host} -no-audio -no-snapshot -no-boot-anim -no-metrics > "$O/emulator.txt" 2>&1 </dev/null &
    for k in $(seq 80); do sleep 3; booted && { UP=1; break; }; done
    [ -n "$UP" ] || { $A emu kill >/dev/null 2>&1; kill $! 2>/dev/null; sleep 8; }
done
[ -n "$UP" ] || { echo "the emulator did not start"; exit 8; }
net_on || exit 7
[ "$APK" = net ] && { echo "network is on"; exit 0; }
ACT=$($ANDROID_HOME/build-tools/35.0.0/aapt2 dump badging "$APK" 2>/dev/null | sed -n "s/^launchable-activity: name='\([^']*\)'.*/\1/p" | head -1)

tap() { # text: taps the visible element whose text starts with this
    $A shell uiautomator dump /sdcard/ump.xml >/dev/null 2>&1; $A exec-out cat /sdcard/ump.xml > "$O/ui.xml"
    local B=$(perl -0ne 'while (/<node ([^>]*)>/g) { my $n = $1; if ($n =~ /(?:text|content-desc)="\Q'"$1"'\E/ && $n =~ /bounds="\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]"/ && $3 > $1) { print int(($1+$3)/2), " ", int(($2+$4)/2); last } }' "$O/ui.xml")
    [ -z "$B" ] && { echo "  not found: $1 | $(perl -0ne 'while (/(?:text|content-desc)="([^"]+)"/g) { print "$1 / " }' "$O/ui.xml" | cut -c1-500)"; return 1; }
    echo "  tap '$1' at $B"; $A shell input tap $B; }

one() { # name seconds
    $A uninstall ${P:-none} >/dev/null 2>&1; $A install -r -g "$APK" 2>&1 | tail -1; $A logcat -c
    $A shell am start -W -n "$P/$ACT" 2>&1 | grep -E "Status|Error"
    local E=$(( $(date +%s) + $2 )) DONE=0 SHOT=0 F=0 N=0
    IFS=';' read -ra FORMS <<< "${PRESS:-Consent;Manage options|Confirm choices}"
    while [ $(date +%s) -lt $E ]; do
        sleep 2; $A logcat -d > "$O/$1.log" 2>/dev/null
        grep -q "done RESULT=" "$O/$1.log" && break
        $A shell pidof $P >/dev/null || { echo "app gone"; break; }
        F=$(grep -c "UMP FORM OPEN" "$O/$1.log"); if [ "$F" -gt "$DONE" ]; then
            sleep 5; IFS='|' read -ra B <<< "${FORMS[$DONE]:-}"; N=0
            for b in "${B[@]}"; do for t in 1 2 3 4 5; do SHOT=$((SHOT + 1)); $A exec-out screencap -p > "$O/$1_$SHOT.png"; tap "$b" && break; sleep 3; done; sleep 2; done; DONE=$F; fi
    done
    $A exec-out screencap -p > "$O/$1_end.png"; $A logcat -d > "$O/$1.log"
    echo "== $1"; grep -E "FATAL|AndroidRuntime|UnsatisfiedLink|VerifyError|NoClassDef" "$O/$1.log" | head -8
    grep -E "yoyo|UserMessagingPlatform" "$O/$1.log" | grep -E "FAIL|INFO|\[google\]|\[admob\]|checks:|RESULT|start GMUMP|AdMob|Test ad|addTestDeviceHashedId" | sed -E 's/^[0-9-]+ [0-9:.]+ +[0-9]+ +[0-9]+ //' | cut -c1-700; }
one online 900
[ -n "${ONLINE_ONLY:-}" ] || { $A shell "svc wifi disable; svc data disable"; sleep 5; one offline 600; }
