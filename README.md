# Lo-fi Night

A native Mac menu-bar app for quiet, animated Japanese city nights. Built with
SwiftUI, AppKit and AVFoundation. Apple silicon · macOS 14 or later.

Bring your own MP4/MOV collection or start with three original, redistributable
CC0 animations. All playback and library management stay on your Mac.

## Features

- Preview and apply videos, generate posters, rename and reorder your playlist.
- Rotate once per local day or laptop lid reopening, with duplicate-wake protection.
- Muted animation on the built-in display; matching stills on external displays.
- Pause while hidden, asleep, lid closed, in Low Power Mode, or in selected apps.
- Optional login startup; restore previous wallpaper from the menu bar or on quit.
- No account, tracking, cloud service, administrator installation or runtime downloads.

## Build and run

Install Xcode 16+ and select it with `xcode-select`. Open `LofiNight.xcodeproj`,
select the LofiNight scheme and Run. No third-party package downloads are needed;
the local `Packages/LofiCore` Swift package contains the shared logic.

```sh
scripts/test.sh
scripts/build.sh development
open "build/Lo-fi Night.xcarchive/Products/Applications/Lo-fi Night.app"
```

For a safe UI preview that does not apply a wallpaper or register login startup:

```sh
open "build/Lo-fi Night.xcarchive/Products/Applications/Lo-fi Night.app" --args --ui-test
```

Close any running instance first: macOS may deliver a reopen event to it instead
of starting a new process with the requested arguments.

The development DMG is in `dist/`. It is ad-hoc signed and **not a public,
notarized release**. Never disable Gatekeeper to distribute it.

`project.yml` is the XcodeGen source; the generated Xcode project is committed.
Regeneration requires XcodeGen (`brew install xcodegen`); ordinary builds do not.

## User data and migration

The app copies imported videos into `~/Library/Application Support/Lo-fi Night/`.
Its versioned `library.json` uses stable UUID scene IDs and relative asset paths.
A corrupt or newer manifest is preserved and opens read-only with an error;
there is no destructive automatic reset. Back up the folder before manual recovery.

The earlier personal helper and its downloaded collection are not auto-migrated
or bundled. To import that collection, use **Add videos** and select only your
night videos. Stop its `local.lofi-wallpaper` agent before applying a wallpaper
with this app, so two desktop players do not compete. Development does not alter
that installed helper.

## Starter collection

- **Midnight Kissaten** — a little coffee shop, neon, rain and wet pavement.
- **Last Train Home** — an elevated local train, city lights and a night market.
- **Rain at the Window** — a quiet apartment, a coffee cup and distant skyline.

These are original vector animations, not footage of identifiable real places.
Only rain, steam, glints and reflections move; there is no image-panning effect.
They are intentionally simple starter art. Import richer footage you own to
expand your collection. Asset rights and provenance are in
`Resources/StarterPack/LICENSE.txt` and `scripts/GenerateStarterPack.swift`.

Regenerate assets with macOS system frameworks (no downloads):

```sh
swiftc scripts/GenerateStarterPack.swift -o build/generate-starter
build/generate-starter Resources/StarterPack
```

## Public release

See [distribution](docs/DISTRIBUTION.md) and [acceptance checks](docs/ACCEPTANCE.md).
Developer ID signing, notarization, a clean-user installation test and real
hardware compatibility checks are required before calling a build publicly ready.
Automatic updates, Intel support and App Store submission are deferred.

App source has no redistribution license granted at this stage. Starter video
and poster assets are separately released under CC0 1.0. No third-party footage
from the personal wallpaper collection is included in the app or repository.

## Preview and validation

![Library preview](docs/screenshots/library.png)

[Preferences preview](docs/screenshots/preferences.png) ·
[Recorded local validation and remaining release gates](docs/VALIDATION.md)

Internal test commands (use the executable directly, not a running GUI instance):

```sh
"build/Lo-fi Night.xcarchive/Products/Applications/Lo-fi Night.app/Contents/MacOS/Lo-fi Night" --integration-test
"build/Lo-fi Night.xcarchive/Products/Applications/Lo-fi Night.app/Contents/MacOS/Lo-fi Night" --render-preview /tmp/lofi-library.png
```

These create isolated temporary libraries and do not apply desktop wallpapers.
