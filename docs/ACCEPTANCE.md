# Acceptance and evidence

## Automated

- `scripts/test.sh`: library validation, stable IDs, ordering/wrap, invalid paths,
  duplicate IDs, future-version rejection, DST/missed days, lid/wake deduplication,
  and energy/application pause policy.
- Xcode Debug and Release arm64 builds.
- Starter provenance checks: twelve original CC0 videos, posters, keyframes and metadata.
- App signature verification and DMG filesystem verification.

## Interactive, on this Mac

- Open with `--ui-test`: isolated temporary library, no desktop engine.
- Inspect library layout, search, About, preferences and video preview pixels.
- Import valid MP4/MOV and invalid/corrupt videos; ensure clear errors and that
  originals stay untouched. Rename, reorder, remove and reopen the library.
- For real desktop testing, first stop the existing personal helper, record its
  running state, and restore it afterwards. Do not run two wallpaper engines.
- Verify loop advancement, desktop clicks/icons, pause/resume, wallpaper restore,
  multiple Spaces and fullscreen app transitions; check external display hotplug.
- Check memory/CPU across at least 20 scene changes and 30 minutes of looping;
  measure the app plus system video-decoder processes, not just one process.

## Release checks requiring additional environments

These are release gates; a build alone does not establish them:

- Physical lid close/open, docked clamshell mode and duplicate wake events.
- Fresh-user install from the final downloaded, quarantined DMG with Gatekeeper
  enabled, including login-item approval, restart and uninstall/restore.
- macOS 14 hardware playback and current macOS on Apple silicon.
- Low Power Mode and battery behavior on real hardware.
- Developer ID signing, successful Apple notarization, stapling and Gatekeeper.

AppleClamshellState is an I/O Registry property, not a guaranteed high-level lid
API. Hardware notifications plus a two-second lightweight registry check are
used; system sleep/wake provides fallback rotation. Validate on supported Macs.
External displays receive stills; no external-only video mode is promised.

## Recovery

Missing media: display an error, retain the library, choose another scene or
reimport. Playback failure: stop the video and retain its still poster.
Unreadable/newer manifest: preserve it and prohibit writes. Original wallpaper
backups are retained when restoration fails. A forced crash cannot restore a
wallpaper immediately; the backup remains for the next app session.
