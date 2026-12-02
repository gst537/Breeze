# Breeze

A fast, native macOS YouTube Music app built in Swift and SwiftUI. No Electron bloat, instant Song ⇄ Video switching, live synced lyrics, and a clean Liquid Glass interface.

![Breeze Full-Screen Now Playing with Music Video and Up Next Queue](assets/now-playing-video.png)

[![CI](https://github.com/gst537/Breeze/actions/workflows/ci.yml/badge.svg)](https://github.com/gst537/Breeze/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-black?logo=apple)
![Universal](https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-darkgreen)

---

## Install in 1 Command

Paste this into Terminal — it automatically downloads, builds, installs into `/Applications/Breeze.app`, and launches Breeze:

```bash
curl -fsSL https://raw.githubusercontent.com/gst537/Breeze/main/Scripts/install_app.sh | bash
```

> Requires macOS 15+ and Xcode / Command Line Tools (`xcode-select --install`).

---

## Why Breeze instead of Web / Electron Apps?

| Feature | Breeze | Electron / Browser Wrappers |
|---|---|---|
| **Engine** | Pure SwiftUI + isolated WebKit | Bundled Chromium instance |
| **Performance** | Smooth 120Hz ProMotion, low RAM & battery | High memory usage & background drain |
| **Music Videos** | Instant `[ Song \| Video ]` switch without reload | Page reload or awkward mini-player |
| **UI & Controls** | Native sidebar auto-hide, AirPlay, Menu Bar & Mini Player | Web CSS skins pretending to be native |

---

## Key Features

- **Seamless Song ⇄ Video Switching** — Toggle between album artwork and official music videos mid-track without interrupting or reloading the stream.
- **Immersive Full-Screen Player** — Ambient artwork glow with **Live Synced Lyrics**, **Up Next Queue**, and **YouTube Comments** side panes.
- **Clean Browsing & Two-Row Listen Again** — Native SwiftUI shelves for Home, Explore, Charts, Library, and Search with an auto-hiding sidebar.
- **Always Accessible** — Full-screen-compatible Menu Bar player, always-on-top Mini Player, AirPlay routing, and macOS media keys.

| **Live Synced Lyrics** | **Library & Floating Player Bar** |
|---|---|
| Real-time synchronized lyrics with high-res artwork | Native shelves with an unobtrusive bottom control pill |
| ![Breeze Live Synced Lyrics](assets/now-playing-lyrics.png) | ![Breeze Main Library Window](assets/main-window.png) |

### Desktop Mini Player

Compact, always-on-top floating widget:

![Breeze Desktop Mini Player](assets/mini-player.png)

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

## Build Manually from Source

```bash
git clone https://github.com/gst537/Breeze.git
cd Breeze
./Scripts/install_app.sh
```

---

## License

Breeze is open source software released under the [MIT License](LICENSE).
