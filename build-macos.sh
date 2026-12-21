#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
xcodebuild -project MusicAlarm.xcodeproj -scheme MusicAlarm \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath "$PWD/build/DerivedData" CODE_SIGNING_ALLOWED=NO build
app="$PWD/build/DerivedData/Build/Products/Release-iphoneos/MusicAlarm.app"
test -f "$app/Info.plist"
test -d "$app/PlugIns/MusicAlarmWidget.appex"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/Payload"
ditto "$app" "$stage/Payload/MusicAlarm.app"
ditto -c -k --sequesterRsrc --keepParent "$stage/Payload" "$PWD/build/MusicAlarm-unsigned.ipa"
echo "Unsigned IPA created. Sign app and extension with valid profiles before installation."
