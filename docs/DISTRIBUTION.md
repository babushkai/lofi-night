# Distribution

## Development artifact

`scripts/build.sh development` archives the arm64 Release build, ad-hoc signs a
staged copy, verifies its signature and produces a drag-to-Applications DMG plus
SHA-256 checksum. Development DMGs are explicitly named and labeled. They are
for local evaluation, not an assurance of Gatekeeper acceptance on another Mac.

## Public artifact

Prerequisites: Apple Developer membership, a valid Developer ID Application
certificate/private key, team ID and a notarytool keychain profile. Configure
these locally; never commit certificates, passwords or exported private keys.
Choose the final publisher-owned bundle identifier before first public release;
the working identifier is `app.lofinight.desktop` and has not been registered.

```sh
export SIGNING_IDENTITY='Developer ID Application: YOUR NAME (TEAMID)'
export DEVELOPMENT_TEAM='TEAMID'
scripts/build.sh release
export NOTARY_PROFILE='your-existing-keychain-profile'
scripts/notarize.sh dist/Lo-fi-Night-0.1.0-release-arm64.dmg
```

The release script signs with hardened runtime and a timestamp. Notarization
must succeed, the ticket must be stapled, and Gatekeeper assessment must pass.
The signing key and notary credentials are external release inputs; the scripts
do not create credentials or submit an unsigned development build.

Mount the final DMG on a clean Apple silicon Mac with default security settings,
copy the app to Applications, eject the disk and complete ACCEPTANCE.md. Confirm
no personal files, third-party wallpaper videos or test libraries are bundled.
Then publish the exact notarized DMG and its checksum through the chosen release
channel. Publishing is a separate action, not performed by these scripts.

## Login items and removal

Open-at-login uses `SMAppService.mainApp`; users may need to approve it in macOS
Login Items settings. Do not install a root daemon or write a LaunchAgent.
For removal, switch off Open at login, restore wallpaper, quit from the menu bar
and move the app to Trash. The private library is retained until the user removes
it. No shared system settings or other apps' data are removed.

## Future updates

Sparkle 2 may be added after a publisher identity, signing key and stable HTTPS
appcast host exist. No updater, update feed or auto-download network permission
is part of v0.1.
