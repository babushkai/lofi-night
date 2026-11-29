# Local validation — 2026-11-02

Completed on this Apple silicon Mac with Xcode 26.6:

- Debug and optimized Release app builds succeeded; deployment target macOS 14.
- Five XCTest cases passed (zero failures), covering calendar/DST, lid-event
  deduplication, stable selection/order, corrupt manifests and playback policy.
- Real-media integration passed from the Debug app, Release archive and app
  inside the read-only mounted development DMG: initial starter installation,
  MP4 import, poster generation, rename/reorder, stable persistence, removal
  preserving the source, corrupt-video rejection and future-version preservation.
- The DMG filesystem checksum passed `hdiutil verify`; app signature verification
  passed `codesign --verify --deep --strict`; executable architecture is arm64.
- Library and preferences SwiftUI preview pixels were inspected. The renderer
  substitutes static labels for the native search/menu controls; it is not
  evidence of an end-to-end native UI interaction test. See screenshots/.
- Twelve CC0 starter loops, posters and original generation source are included;
  no footage from the personal downloaded collection is bundled.
- Existing personal wallpaper helper and its collection were not stopped,
  migrated or changed during these tests. App tests used isolated temporary data.

Not completed, and required before a public release:

- No Developer ID signing identity is installed, so notarization, stapling and
  clean-machine Gatekeeper acceptance remain unverified. The DMG is development-only.
- Native window interactions, real desktop application/restoration, Spaces,
  external hotplug, physical/docked lid cycles and login-item approval need the
  manual ACCEPTANCE.md pass. Native automation was unreliable in this session;
  do not count rendered previews as native interaction coverage.
- No 30-minute playback soak or full decoder-process memory measurement was run.
- No macOS 14 device or fresh-user installation was available for compatibility
  verification. The deployment target is not proof of hardware validation.

The working bundle identifier must be replaced by a publisher-owned identifier
before first public distribution. CI configuration is present but has not been
run on GitHub; no repository or binary has been published.
