#!/bin/bash
# Downloads Google's UMP SDK for iOS from dl.google.com (the file of Google's own Swift package
# github.com/googleads/swift-package-manager-google-user-messaging-platform) and checks its checksum.
# Only its headers are needed, to compile src/ios. The SDK is Google's: never commit it.
set -euo pipefail
V=3.1.0; SHA=90fe6bf3b0f4ce0d0199628c0871de58b6f673375148b98d52348aecc86db231
D="$(cd "$(dirname "$0")/../.." && pwd)/source/GMUMP_gml/extensions/GMUMP/source/third_party/ump_ios"
[ -d "$D/UserMessagingPlatform.xcframework" ] && { echo "already there"; exit 0; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
curl -fsSL -o "$T/ump.zip" "https://dl.google.com/googleadmobadssdk/${SHA:0:16}/googleusermessagingplatformios-spm-$V.zip"
echo "$SHA  $T/ump.zip" | shasum -a 256 -c -
mkdir -p "$D"; (cd "$T" && unzip -q ump.zip); cp -R "$(find "$T" -maxdepth 3 -name UserMessagingPlatform.xcframework | head -1)" "$D/"
ls "$D/UserMessagingPlatform.xcframework"
