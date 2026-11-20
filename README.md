# Breeze

A fast, lightweight native macOS client for YouTube Music. Built in Swift and SwiftUI — zero Electron bloat, instant music video switching, and live synced lyrics.

```bash
curl -fsSL https://raw.githubusercontent.com/gst537/YT_music/main/Scripts/install_app.sh | bash
```

<p align="center">
  <img src="assets/now-playing-video.png" alt="Breeze Full-Screen Now Playing in Video Mode with Up Next Queue" width="100%">
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue.svg" alt="License: MIT"></a>
  <a href="https://apple.com/macos"><img src="https://img.shields.io/badge/Platform-macOS%2015%2B-black?logo=apple" alt="Platform"></a>
  <img src="https://img.shields.io/badge/Architecture-Apple%20Silicon%20%2B%20Intel-darkgreen" alt="Architecture">
</p>

---

## Why Breeze?

Most third-party music desktop apps are heavy Chromium or Electron wrappers that consume gigabytes of memory and drain laptop battery. Breeze runs natively on macOS via isolated WebKit playback:

- **True Native Efficiency** — Written in Swift with AppKit and SwiftUI. Uses a fraction of the RAM and CPU of browser-based players, rendering at 120Hz ProMotion.
- **Instant Song ⇄ Video Switcher** — Switch between album artwork and official music videos with one click. Audio playback never pauses, hitches, or reloads.
- **Ambient Full-Screen Player** — Color-matched dynamic artwork backdrop with real-time synchronized lyrics, queue reordering, and YouTube comments.
- **System Integration** — Native macOS media keys, keyboard shortcuts, AirPlay output routing, and an always-on-top desktop mini player.

---

## Interface

<table>
  <tr>
    <td width="50%" align="center">
      <b>Live Synced Lyrics</b><br>
      <sub>Real-time synchronized scrolling lyrics with ambient backdrop</sub><br><br>
      <img src="assets/now-playing-lyrics.png" alt="Breeze Live Synced Lyrics" width="100%">
    </td>
    <td width="50%" align="center">
      <b>Main Library & Floating Player Bar</b><br>
      <sub>Full catalog browsing with unobtrusive liquid glass player pill</sub><br><br>
      <img src="assets/main-window.png" alt="Breeze Main Library Window" width="100%">
    </td>
  </tr>
</table>

<p align="center">
  <b>Desktop Mini Player</b><br>
  <sub>Compact, always-on-top glass widget for playback controls</sub><br><br>
  <img src="assets/mini-player.png" alt="Breeze Desktop Mini Player" width="460">
</p>

---

## Quick Install

Run the automated installer script in your Terminal to build, package, sign, and install `Breeze.app` into `/Applications`:

```bash
curl -fsSL https://raw.githubusercontent.com/gst537/YT_music/main/Scripts/install_app.sh | bash
```

### Build from Source
Requirements: macOS 14.0+ (macOS 15+ recommended), Xcode 16+ or the Swift 6 toolchain.

```bash
git clone https://github.com/gst537/YT_music.git
cd YT_music
./Scripts/install_app.sh
```

---

## Keyboard Shortcuts

| Shortcut | Action |
|---|---|
| `Space` | Play / Pause |
| `⌘ →` | Next Track |
| `⌘ ←` | Previous Track |
| `⌘ ↑` | Volume Up (+5%) |
| `⌘ ↓` | Volume Down (-5%) |
| `⌘ L` | Toggle Live Lyrics |
| `⌘ K` | Toggle Up Next Queue |
| `Esc` | Close Full-Screen View |

---

## License

Breeze is open source software released under the [MIT License](LICENSE).
