# Breeze

> A lightweight, native macOS YouTube Music client built with SwiftUI. Pure liquid glass, instant video switching, synced lyrics, and zero Electron bloat.

```bash
curl -fsSL https://raw.githubusercontent.com/gst537/YT_music/main/Scripts/install_app.sh | bash
```

<p align="center">
  <img src="assets/demo.gif" alt="Breeze Demo" width="100%">
</p>

[![CI](https://github.com/gst537/YT_music/actions/workflows/ci.yml/badge.svg)](https://github.com/gst537/YT_music/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-macOS%2015%2B-black?logo=apple)](https://apple.com/macos)
[![Architecture](https://img.shields.io/badge/Architecture-Universal%20(Apple%20Silicon%20%2B%20Intel)-darkgreen)]()

---

## Why Breeze?

Most third-party music desktop apps are heavy Chromium or Electron wrappers that consume gigabytes of memory, lag under load, and drain battery life. 

Breeze is built natively for macOS in **Swift** and **SwiftUI** with isolated WebKit playback:

- **Instant & Fluid**: Runs at 120Hz ProMotion with native AppKit windowing and responsive transitions.
- **Minimal Footprint**: Uses a fraction of the RAM and CPU compared to Chromium-based clients.
- **Clean Liquid Glass Design**: Tailored specifically for macOS with translucent glass materials, delicate hairline borders, and zero AI clutter.

---

## Features

### Full-Screen Now Playing
An immersive full-screen experience inspired by Apple Music and YouTube Music:
- **Dynamic Backdrop**: Real-time blurred, color-matched ambient artwork glow.
- **Top Navigation Bar**: Window controls `[ x | ◱ ]` on the left; mode switchers `[ Lyrics | Queue | Comments ]` and volume control on the right.
- **Side Panes**: Toggle between **Live Synced Lyrics**, the **Up Next Queue** (with reordering and item removal), and **YouTube Comments** without interrupting playback.

### Seamless Song ⇄ Video Switcher
- Switch between audio artwork mode and music video mode instantly with the `[ ♫ Song | ▶ Video ]` switcher capsule.
- Uninterrupted audio stream: switching display modes never resets, reloads, or pauses the playback stream.
- In-window 16:9 video presentation with universal scrollbar suppression and centered aspect ratio.

### Floating Liquid Glass Player Bar
<p align="center">
  <img src="assets/player-bar.png" alt="Floating Player Bar" width="100%">
</p>

- Non-intrusive floating glass pill pinned to the bottom of the window.
- Dynamic marquee text scrolling for long song titles and artist names.
- Interactive scrubber with precision scrubbing and time remaining countdown.
- Full transport controls, volume slider, AirPlay output selector, and quick mini-player toggle.

### Compact Desktop Mini Player
<p align="center">
  <img src="assets/mini-player.png" alt="Desktop Mini Player" width="380">
</p>

- Keep your music at your fingertips with a compact, always-on-top desktop mini player widget.
- Clean track artwork, title marquee, and essential play/skip controls.

---

## Installation

### One-Command Quick Install
Run the automated installer script in your Terminal to build, package, sign, and install `Breeze.app` directly into `/Applications`:

```bash
curl -fsSL https://raw.githubusercontent.com/gst537/YT_music/main/Scripts/install_app.sh | bash
```

### Build from Source
Requirements: macOS 14.0+ (macOS 15+ recommended), Xcode 16+ or Swift 6.0 toolchain.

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
| `⌘ L` | Toggle Lyrics Pane |
| `⌘ K` | Toggle Up Next Queue |
| `Esc` | Exit Full-Screen Player |

---

## Architecture & Integration

- **SwiftUI & AppKit**: Built natively for macOS using modern Swift concurrency (`async`/`await`, `@Observable`).
- **Isolated WebKit Audio Engine**: Audio streams securely via WebKit process isolation with full ad-filtering and background audio persistence.
- **System Media Keys & AppleScript**: Full integration with macOS Now Playing controls, media function keys, and AppleScript automation.

---

## Contributing

Contributions, bug reports, and pull requests are welcome! Check out [CONTRIBUTING.md](CONTRIBUTING.md) for local development workflows and our 24-hour issue response commitment.

---

## License

Breeze is open source software licensed under the [MIT License](LICENSE).
