#!/bin/bash
# Builds the demo for the iOS simulator or, unsigned, for a real iPhone.
#     bash tools/mac/ump_ios_build.sh <sim|device> [work folder] [project folder] [configuration]
# Needs: GMUMP.xcframework (build_xcframework.sh), CocoaPods (Igor writes a Podfile with Google's SDK).
# Result: <work>/<Game>.app
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
KIND="${1:-sim}"; WORK="${2:-/tmp/gmump_ios_$KIND}"; PROJ="${3:-$ROOT/source/GMUMP_gml}"; CONFIG="${4:-Autotest}"
N=$(basename "$(ls "$PROJ"/*.yyp | head -1)" .yyp)
[ -d "$HOME/tools/cocoapods" ] && export GEM_HOME="$HOME/tools/cocoapods" PATH="$HOME/tools/cocoapods/bin:$PATH"
export LANG=en_US.UTF-8 PATH="$HOME/tools/bin:$PATH"
RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
UF=$(dirname "$(ls -t "$HOME/Library/Application Support/GameMakerStudio2"/*/licence.plist | head -1)")
rm -rf "${WORK:?}"; mkdir -p "$WORK/proj"
cp -R "$PROJ/." "$WORK/proj/"; rm -rf "$WORK"/proj/extensions/*/source/out "$WORK"/proj/extensions/*/source/third_party
echo "== igor"
(cd "$WORK" && "$RT/bin/igor/osx/arm64/Igor" -j=4 "--project=$WORK/proj/$N.yyp" "--config=$CONFIG" "--rp=$RT" "--uf=$UF" \
    "--cache=$WORK/cache" "--temp=$WORK/temp" "--of=$WORK/bin/game.ios" "--tf=$WORK/bin/$N.ipa" -r=VM -- ios Package > "$WORK/igor.log" 2>&1)
XP="$WORK/bin/$N"
[ -d "$XP/$N.xcodeproj" ] || { echo "IGOR MADE NO XCODE PROJECT"; grep -iE "error" "$WORK/igor.log" | head -20; tail -5 "$WORK/igor.log"; exit 1; }
# Igor leaves Fw/ empty when it runs on the Mac itself (the IDE unzips the framework when it builds remotely)
for z in "$WORK"/proj/extensions/*/iOSSourceFromMac/*.zip; do [ -f "$z" ] && unzip -q -o "$z" -d "$XP/Fw"; done
echo "== pods"; cat "$XP/Podfile" 2>/dev/null || echo "no Podfile"
if [ -f "$XP/Podfile" ]; then
    (cd "$XP" && pod install > "$WORK/pod.log" 2>&1) || { echo "POD INSTALL FAILED"; tail -15 "$WORK/pod.log"; exit 1; }
    cat "$XP/Podfile.lock"; WHAT=(-workspace "$N.xcworkspace")
else WHAT=(-project "$N.xcodeproj"); fi
echo "== xcodebuild"
if [ "$KIND" = sim ]; then SDK=iphonesimulator; DEST="generic/platform=iOS Simulator"; else SDK=iphoneos; DEST="generic/platform=iOS"; fi
# ENABLE_DEBUG_DYLIB=NO: in a library of its own, GameMaker's operator delete is also used by the system, which crashes
(cd "$XP" && xcodebuild "${WHAT[@]}" -scheme "$N" -configuration Release -sdk $SDK -destination "$DEST" -derivedDataPath "$WORK/dd" \
    ENABLE_DEBUG_DYLIB=NO CODE_SIGNING_ALLOWED=NO IPHONEOS_DEPLOYMENT_TARGET=15.0 ARCHS=arm64 build > "$WORK/xcodebuild.log" 2>&1)
grep -q "BUILD SUCCEEDED" "$WORK/xcodebuild.log" || { echo "XCODEBUILD FAILED"; grep -E "error:|Undefined|duplicate symbol|referenced from" "$WORK/xcodebuild.log" | sort -u | head -30; exit 1; }
grep -E "duplicate symbol|Class .* is implemented in both" "$WORK/xcodebuild.log" | sort -u | cut -c1-300 | head
APP="$WORK/$N.app"; cp -R "$WORK/dd/Build/Products/Release-$SDK/$N.app" "$APP"
# An app linked with the iOS 27 SDK must use UIKit scenes, and GameMaker 2024.14's does not: iOS 27 stops it at start.
# For tests only: mark the program as linked with the iOS 18 SDK (platform 7: simulator, 2: iPhone)
P=2; [ "$KIND" = sim ] && P=7
vtool -set-build-version $P 15.0 18.0 -replace -output "$APP/$N.t" "$APP/$N" 2>/dev/null && mv "$APP/$N.t" "$APP/$N" && chmod +x "$APP/$N"
[ "$KIND" = sim ] && codesign -f -s - "$APP" 2>/dev/null
/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" -c "Print :GADApplicationIdentifier" "$APP/Info.plist"
for c in UMPConsentInformation GADMobileAds GMUMP GMAdMob; do echo "$c: $(nm "$APP/$N" 2>/dev/null | grep -c "_OBJC_CLASS_\$_$c\$")"; done
ls "$APP/Frameworks" 2>/dev/null; du -sh "$APP"; echo "APP OK"
