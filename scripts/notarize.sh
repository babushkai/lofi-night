#!/bin/bash
set -euo pipefail
: "${NOTARY_PROFILE:?Set NOTARY_PROFILE to an existing notarytool keychain profile}"
image="${1:?Usage: scripts/notarize.sh path/to/release.dmg}"
if [[ "$image" != *-release-arm64.dmg ]]; then echo 'Only a release DMG may be notarized.' >&2; exit 2; fi
codesign --verify --verbose "$image"
xcrun notarytool submit "$image" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$image"
xcrun stapler validate "$image"
spctl --assess --type open --context context:primary-signature --verbose "$image"
(cd "$(dirname "$image")" && shasum -a 256 "$(basename "$image")") > "$image.sha256"
echo 'Notarization and stapling verified. Complete clean-Mac acceptance before publishing.'
