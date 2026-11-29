<div align="center">

<img src="docs/media/banner.png" alt="Tokyo Lo-fi Night: animated wallpapers for macOS" width="100%">

### 東京の夜を、あなたのデスクトップに。
**Turn your Mac desktop into a rainy Tokyo night.**

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-FFAB61?style=for-the-badge&logo=apple&logoColor=white&labelColor=0b0918)
![Apple silicon](https://img.shields.io/badge/Apple_silicon-native-FF6699?style=for-the-badge&labelColor=0b0918)
![SwiftUI](https://img.shields.io/badge/SwiftUI-AVFoundation-DC3D33?style=for-the-badge&logo=swift&logoColor=white&labelColor=0b0918)
![No tracking](https://img.shields.io/badge/tracking-zero-A8A1BD?style=for-the-badge&labelColor=0b0918)

[![Download for Mac](https://img.shields.io/badge/⬇_Download-for_Mac-FFAB61?style=for-the-badge&labelColor=DC3D33)](https://github.com/babushkai/lofi-night/releases/latest)

**If this makes your desktop a little calmer, please ⭐ star the repo.**

<img src="docs/media/hero.gif" alt="Painted Tokyo-night scenes that ship with Lo-fi Night: a rainy izakaya alley, the last train, a snowy shrine, a sakura canal and a ramen stall" width="100%">

</div>

<br>

## 理由 ─ Why Tokyo Lo-fi Night?

Static wallpapers get boring. Most live-wallpaper apps are heavy, ad-filled or
quietly phoning home. Lo-fi Night is a **tiny native menu-bar app** that does one
thing well: it plays a calm, looping night scene on your desktop, and it gets
out of the way the moment you need your Mac's full power.

| | |
|---|---|
| 🌃 **A new night, every day** | Rotates to the next scene each morning and every time you reopen the lid. Duplicate wake events never skip a scene. |
| 🎬 **Bring your own clips** | Drop in any MP4 or MOV. Lo-fi Night copies it, generates a poster and adds it to your playlist. |
| 🔋 **Battery-friendly by design** | Pauses automatically when the desktop is hidden, when the Mac sleeps or the lid is closed, in Low Power Mode, or while chosen apps (games, editors) are in front. |
| 🖥️ **Multi-display aware** | Silky video on the built-in screen, with a matching still on external displays. |
| 🔒 **100% local** | No account, no analytics, no cloud and no runtime downloads. Your collection never leaves your Mac. |
| ↩️ **Leaves no trace** | Quit, and your previous wallpaper is restored. No admin password, no system hacks. |
| 🎛️ **Menu-bar control** | Next wallpaper, pause animations and restore, all one click from the 🌙 icon. |

## 入手 ─ Download

<div align="center">

### [**Download Lo-fi Night for Mac**](https://github.com/babushkai/lofi-night/releases/latest)

macOS 14 Sonoma or later · Apple silicon (M1–M4) · free

</div>

1. Open the downloaded **`.dmg`** and drag **Lo-fi Night** into **Applications**.
2. Open Lo-fi Night from Applications. Because this preview isn't notarized by
   Apple yet, macOS will say it can't verify the app. Click **Done**.
3. Go to **System Settings → Privacy & Security**, scroll down and click
   **Open Anyway** next to *Lo-fi Night*. You only need to do this once.
4. A 🌙 appears in your menu bar. Pick a scene, press **Apply to desktop**, and put on some beats. ☕

Want your own clips? Click **Add videos** and choose any MP4 or MOV.

> 💡 **Tip:** short 8–30 second seamless loops at 1080p look best and barely
> touch the CPU.

## 夜景 ─ Eight painted Tokyo nights, included

<img src="docs/media/gallery.gif" alt="Eight looping painted Tokyo scenes: rainy izakaya alley, last train platform, snowy shrine, ramen stall, sakura canal, konbini corner, rooftop garden, rainy window desk" width="100%">

| | | | |
|---|---|---|---|
| 🏮 **Rainy Izakaya Alley** | 🚃 **Last Train, Tsukimidai** | ⛩️ **Snowy Shrine Lanterns** | 🍜 **Ramen Stall Under the Tracks** |
| 🌸 **Riverside Sakura Night** | 🏪 **Konbini Corner in the Rain** | 🌃 **Rooftop Garden, Tokyo Tower** | 🎧 **Rainy Window Desk** |

Rain, snow and sakura petals, painted with real texture: every scene is an
original painting made for Lo-fi Night and brought to life. The last train glides
past, puddles ripple with neon, snow drifts in gusts, steam curls from the ramen
pot and traffic lights cycle on empty streets. All eight are free under **CC0** and
ready the moment you open the app.

### 持ち込み ─ Add your own

Lo-fi Night works with any MP4/MOV you have the rights to use. Clips that look great:

- 🏮 Rainy lantern-lit alleys and izakaya streets
- 🚃 Late-night trains and quiet station platforms
- 🌧️ Rain running down a window over a neon skyline
- ⛩️ Torii gates and sakura under the moon
- 🐈 A lone cat wandering wet pavement

You can remove any scene, including the included ones, from the library at any time.

## 画面 ─ The app

Your library takes on the colours of the night you pick: the painting glows
behind the window, lit by lantern amber and a little neon.

<img src="docs/screenshots/library.png" alt="The Lo-fi Night library window: a blurred rainy-alley backdrop, a vermilion 夜 seal, serif titles and eight painted scene cards" width="100%">

## 秘密 ─ Privacy

- Videos are copied into `~/Library/Application Support/Lo-fi Night/`, and your originals are untouched.
- The library is a versioned `library.json` with stable scene IDs and relative paths.
- A corrupt or newer library opens **read-only** and is never auto-reset.
- No network access at runtime. Ever.

## 仕組み ─ Under the hood

- **SwiftUI + AppKit** for the menu-bar app and library window
- **AVFoundation** for muted, looping, hardware-decoded playback
- **LofiCore** Swift package: rotation calendar (DST-safe), lid-cycle detection and playback policy, all unit-tested
- **XcodeGen** project spec (`project.yml`); the generated project is committed, so plain Xcode works

```sh
scripts/test.sh                        # unit tests + starter-pack verification
scripts/build.sh development           # archive + ad-hoc signed DMG in dist/
```

Safe UI preview (does not touch your wallpaper or login items):

```sh
open "build/Lo-fi Night.xcarchive/Products/Applications/Lo-fi Night.app" --args --ui-test
```

Quit any running instance first: macOS may deliver a reopen event to it instead
of starting a new process with the requested arguments.

<details>
<summary><b>Developer notes</b></summary>

- Build from source (Xcode 16+, no third-party dependencies):
  ```sh
  git clone https://github.com/babushkai/lofi-night.git
  cd lofi-night
  scripts/build.sh development
  open "build/Lo-fi Night.xcarchive/Products/Applications/Lo-fi Night.app"
  ```

- Starter scenes: painted keyframes, layers, prompts and the procedural animator live in
  `scripts/starter-pack/` (`render.sh`, `animate.cpp`, `prompts.txt`).
- Integration tests and preview rendering run in isolated temporary libraries:
  ```sh
  "build/Lo-fi Night.xcarchive/Products/Applications/Lo-fi Night.app/Contents/MacOS/Lo-fi Night" --integration-test
  "build/Lo-fi Night.xcarchive/Products/Applications/Lo-fi Night.app/Contents/MacOS/Lo-fi Night" --render-preview /tmp/lofi-library.png
  ```
- README banner: `swift scripts/readme-banner.swift` renders `docs/media/banner.png` in the app's style.
- Release process: [distribution](docs/DISTRIBUTION.md) · [acceptance checks](docs/ACCEPTANCE.md) · [validation log](docs/VALIDATION.md)
- The development DMG in `dist/` is ad-hoc signed and **not notarized**. Never disable Gatekeeper to distribute it.

</details>

## 権利 ─ License

Starter video and poster assets are released under **CC0 1.0** (see
`Resources/StarterPack/LICENSE.txt`). The app source code is © its author, and
no redistribution license has been granted yet. Imported videos belong to their
respective creators. The README preview GIFs (`docs/media/`) are made from the
CC0 starter scenes; no third-party footage is bundled in the app or repository.

<div align="center">

<br>

**おやすみなさい。** Made for slow evenings. 🏮

If Lo-fi Night made your desktop cozier, **⭐ star it** and share it with a friend who codes at 2am.

</div>
