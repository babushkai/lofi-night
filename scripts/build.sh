#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-development}"
if [[ "$mode" != development && "$mode" != release ]]; then echo 'Usage: scripts/build.sh [development|release]' >&2; exit 2; fi
if [[ "$mode" == release ]]; then
  : "${SIGNING_IDENTITY:?Set SIGNING_IDENTITY to your Developer ID Application identity}"
  : "${DEVELOPMENT_TEAM:?Set DEVELOPMENT_TEAM to your Apple Developer team ID}"
fi
python3 scripts/verify-starter-pack.py
if [[ ! -d LofiNight.xcodeproj ]]; then command -v xcodegen >/dev/null || { echo 'Install XcodeGen: brew install xcodegen' >&2; exit 1; }; xcodegen generate; fi
mkdir -p build dist
archive="$PWD/build/Lo-fi Night.xcarchive"
args=(-project LofiNight.xcodeproj -scheme LofiNight -configuration Release -archivePath "$archive" -derivedDataPath "$PWD/build/DerivedData" -clonedSourcePackagesDirPath "$PWD/build/SourcePackages" -packageCachePath "$PWD/build/PackageCache" ARCHS=arm64 ONLY_ACTIVE_ARCH=YES SKIP_INSTALL=NO)
if [[ "$mode" == development ]]; then args+=(CODE_SIGNING_ALLOWED=NO); else args+=("CODE_SIGN_IDENTITY=$SIGNING_IDENTITY" "DEVELOPMENT_TEAM=$DEVELOPMENT_TEAM"); fi
xcodebuild "${args[@]}" archive
stage=$(mktemp -d "$PWD/build/dmg.XXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/Lo-fi Night.app"
ditto "$archive/Products/Applications/Lo-fi Night.app" "$app"
if [[ "$mode" == development ]]; then
  codesign --force --sign - --options runtime "$app"
  printf 'DEVELOPMENT BUILD — not notarized for public distribution.\nApple silicon, macOS 14+. Drag Lo-fi Night into Applications.\nNo administrator password is required.\n' > "$stage/READ ME.txt"
else
  codesign --force --sign "$SIGNING_IDENTITY" --options runtime --timestamp "$app"
fi
codesign --verify --deep --strict "$app"
ln -s /Applications "$stage/Applications"
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")
output="$PWD/dist/Lo-fi-Night-$version-$mode-arm64.dmg"
hdiutil create -volname 'Lo-fi Night' -srcfolder "$stage" -ov -format UDZO "$output"
if [[ "$mode" == release ]]; then codesign --sign "$SIGNING_IDENTITY" --timestamp "$output"; fi
(cd "$(dirname "$output")" && shasum -a 256 "$(basename "$output")") > "$output.sha256"
printf '\nCreated: %s\n' "$output"
if [[ "$mode" == release ]]; then printf 'Next: scripts/notarize.sh "%s"\n' "$output"; fi
