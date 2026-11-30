# Breeze

**A fast, native macOS YouTube Music app built in Swift and SwiftUI.**  
No Electron bloat, instant Song ⇄ Video switching, live synced lyrics, and a clean Liquid Glass interface.

<p align="center">
  <img src="assets/now-playing-video.png" alt="Breeze Full-Screen Now Playing with Music Video and Up Next Queue" width="100%">
</p>

<p align="center">
  <a href="https://github.com/gst537/Breeze/actions/workflows/ci.yml"><img src="https://github.com/gst537/Breeze/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue.svg" alt="License: MIT"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-black?logo=apple" alt="macOS 15+">
  <img src="https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-darkgreen" alt="Universal">
</p>

---

## Install in 1 Command

Paste this into Terminal — it automatically downloads, builds, installs into `/Applications/Breeze.app`, and launches Breeze:

```bash
curl -fsSL https://raw.githubusercontent.com/gst537/Breeze/main/Scripts/install_app.sh | bash
```

> Requires macOS 15+ and Xcode / Command Line Tools (`xcode-select --install`).

---

## Why Breeze instead of Web / Electron Apps?

| | Breeze | Electron / Browser Wrappers |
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

<table>
  <tr>
    <td width="50%" align="center">
      <b>Live Synced Lyrics</b><br>
      <sub>Real-time synchronized lyrics with high-res artwork</sub><br><br>
      <img src="assets/now-playing-lyrics.png" alt="Breeze Live Synced Lyrics" width="100%">
    </td>
    <td width="50%" align="center">
      <b>Library & Floating Player Bar</b><br>
      <sub>Native shelves with an unobtrusive bottom control pill</sub><br><br>
      <img src="assets/main-window.png" alt="Breeze Main Library Window" width="100%">
    </td>
  </tr>
</table>

<p align="center">
  <b>Desktop Mini Player</b><br>
  <sub>Compact, always-on-top floating widget</sub><br><br>
  <img src="assets/mini-player.png" alt="Breeze Desktop Mini Player" width="440">
</p>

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
