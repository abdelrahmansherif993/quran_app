#!/bin/bash
# Packs the app made by `flutter build ios --release --no-codesign` as
# out/MushafAlBirr.ipa and writes out/ipa_report.txt. Usage: pack_ipa.sh [Mac name]
set -euo pipefail
cd "$(dirname "$0")/.."
APP=build/ios/iphoneos/Runner.app
mkdir -p out/Payload
cp -R "$APP" out/Payload/
# Not a real signature: it only carries the entitlements (the storage
# the app shares with its widget) for the tool that signs it later.
SIGNED=out/Payload/Runner.app
for appex in "$SIGNED"/PlugIns/*.appex; do
  codesign -f -s - --entitlements ios/MushafWidget/MushafWidget.entitlements "$appex"
done
codesign -f -s - --entitlements ios/Runner/Runner.entitlements "$SIGNED"
for signed in "$SIGNED" "$SIGNED"/PlugIns/*.appex; do
  codesign -d --entitlements - --xml "$signed" 2>/dev/null | grep -q "group.com.quran.reader.quranApp"
done
(cd out && zip -qry MushafAlBirr.ipa Payload && rm -rf Payload)
plist() { /usr/libexec/PlistBuddy -c "Print :$1" "$APP/Info.plist"; }
{
  echo "commit: $(git rev-parse HEAD)"
  echo "built on: ${1:-a Mac}, $(xcodebuild -version | tr '\n' ' ')"
  echo "name: $(plist CFBundleDisplayName)"
  echo "bundle: $(plist CFBundleIdentifier)"
  echo "version: $(plist CFBundleShortVersionString) ($(plist CFBundleVersion))"
  echo "minimum iOS: $(plist MinimumOSVersion)"
  echo "architectures: $(lipo -archs "$APP/Runner")"
  echo "size: $(du -m out/MushafAlBirr.ipa | cut -f1) MB"
  echo "sha256: $(shasum -a 256 out/MushafAlBirr.ipa | cut -d' ' -f1)"
} | tee out/ipa_report.txt
lipo -archs "$APP/Runner" | grep -qw arm64
