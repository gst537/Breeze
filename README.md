# Breeze

A fast, lightweight native macOS client for YouTube Music. Built with Swift and SwiftUI — zero Electron bloat, instant music video switching, and live synced lyrics.

```bash
curl -fsSL https://raw.githubusercontent.com/gst537/YT_music/main/Scripts/install_app.sh | bash
```

<p align="center">
  <img src="assets/screenshot.jpg" alt="Breeze Now Playing with Video and Queue" width="100%">
</p>

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-macOS%2015%2B-black?logo=apple)](https://apple.com/macos)
[![Architecture](https://img.shields.io/badge/Architecture-Apple%20Silicon%20%2B%20Intel-darkgreen)]()

---

## Why Breeze?

- **Native Performance** — Pure Swift and AppKit. Uses a fraction of the memory and battery of Chromium or Electron desktop wrappers, rendering smoothly at 120Hz ProMotion.
- **Instant Song ⇄ Video Switcher** — Seamlessly toggle between album artwork and official music videos with zero page reloads and no playback interruptions.
- **Synced Lyrics & Queue** — Full-screen ambient player with real-time synchronized lyrics, queue reordering, and integrated YouTube comments.
- **System Integration** — Native macOS media keys, keyboard shortcuts, AirPlay routing, and desktop mini player.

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
| `⌘ K` | Toggle Playback Queue |
| `Esc` | Close Full-Screen View |

---

## Build from Source

Requires macOS 14.0+ and Xcode 16+ or the Swift 6 toolchain.

```bash
git clone https://github.com/gst537/YT_music.git
cd YT_music
./Scripts/install_app.sh
```

---

## License

Breeze is open source software released under the [MIT License](LICENSE).
