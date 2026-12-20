#!/bin/bash
# Builds GMUMP.xcframework (iOS device and simulator) and packs it as iOSSourceFromMac/GMUMP.zip. Run on a Mac.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; export PATH="$HOME/tools/bin:$PATH"
bash "$ROOT/tools/mac/fetch_ump_ios.sh" || exit 1
E="$ROOT/source/GMUMP_gml/extensions/GMUMP/source"; cd "$E" || exit 1
perl "$ROOT/tools/mac/patch_ios_min.pl" cmake/apple_mobile/extgen_xcframework_package.cmake || exit 1
rm -rf out; mkdir -p out
P=$(cmake --list-presets | grep -oE "ios-xcframework(-native)?-release" | head -1)
cmake --preset "$P" > out/cmake.log 2>&1 && cmake --build "out/build/$P" --config Release --target package_ios_xcframework >> out/cmake.log 2>&1 \
    || { echo "XCFRAMEWORK BUILD FAILED"; grep -E "error" out/cmake.log | head -20; tail -5 out/cmake.log; exit 1; }
grep -E "warning:" out/cmake.log | grep -v "has no symbols" | sort -u | head
ls -l "$E/../iOSSourceFromMac"; unzip -l "$E/../iOSSourceFromMac/GMUMP.zip" | tail -25
