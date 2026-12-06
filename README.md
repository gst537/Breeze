# Breeze

A fast, native macOS YouTube Music app built in Swift and SwiftUI. No Electron bloat, instant Song ⇄ Video switching, live synced lyrics, Menu Bar companion, and a quiet Liquid Glass interface.

![Breeze Full-Screen Now Playing with Music Video and Up Next Queue](assets/now-playing-video.png)

[![CI](https://github.com/gst537/YT_music/actions/workflows/ci.yml/badge.svg)](https://github.com/gst537/YT_music/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/gst537/YT_music?label=Download)](https://github.com/gst537/YT_music/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![macOS 15.4+](https://img.shields.io/badge/macOS-15.4%2B-black?logo=apple)
![Universal](https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-darkgreen)

---

## Install Breeze

### Option 1 — Homebrew (Fastest)

```bash
brew install --cask --no-quarantine gst537/breeze/breeze
```

> Uses `--no-quarantine` because Breeze is ad-hoc signed without a paid Apple Developer ID certificate (see [Privacy & Security](#privacy--mac-security) below).

### Option 2 — Direct DMG Download (No Xcode required)

1. Download the latest **`Breeze-v*-macOS.dmg`** from [**GitHub Releases**](https://github.com/gst537/YT_music/releases/latest).
2. Open the DMG and drag **Breeze** into **Applications**.
3. On first launch, if macOS says *"Breeze cannot be opened because Apple cannot check it for malicious software"*:
   - **Right-click** `Breeze.app` in Applications → **Open** → **Open** *(or run `xattr -cr /Applications/Breeze.app` in Terminal)*.

---

## Privacy & Mac Security

Open-source desktop apps should be easy to inspect and never ask for unnecessary OS permissions:

- **Zero macOS Keychain prompts**: Release builds store YouTube cookies and optional Last.fm scrobbling tokens inside Breeze's owner-only sandboxed `Application Support` directory (`0o600`), so macOS never asks for your login Keychain password on launch or sign-in.
- **Direct Google Sign-In via WebKit**: Authentication happens directly on Google's official login page inside an isolated `WKWebView` container. Breeze never handles or stores your Google password.
- **Opt-In Notifications & Sandboxed App**: Breeze runs inside macOS App Sandbox, keeps system notifications off until enabled in Settings, and builds transparently from public source via GitHub Actions.
- **Verifiable Checksums**: Every GitHub Release includes `SHA256SUMS.txt` generated directly on Apple Silicon macOS CI runners.

---

## Why Breeze instead of Web / Electron Apps?

| Feature | Breeze | Electron / Browser Wrappers |
|---|---|---|
| **Engine** | Pure SwiftUI + isolated WebKit | Bundled Chromium instance |
| **Performance** | Native macOS responsiveness, low RAM & battery | High memory usage & background drain |
| **Music Videos** | Instant `[ Song \| Video ]` switch without reload | Page reload or awkward mini-player |
| **UI & Controls** | Auto Light/Dark Dock icon, Menu Bar player, Mini Player, AirPlay | Web CSS skins pretending to be native |

---

## Key Features

- **Seamless Song ⇄ Video Switching** — Toggle between album artwork and official music videos mid-track without interrupting playback.
- **Immersive Full-Screen Player** — Artwork backdrop with **Live Synced Lyrics**, **Up Next Queue**, and **YouTube Comments** side panes.
- **Native macOS Details** — Auto Light/Dark Dock icon matching System Settings (configurable in **General → Appearance**), Menu Bar playback companion, one-click Home Refresh, always-on-top Mini Player, AirPlay routing, Last.fm scrobbling, and macOS media keys.
- **On-Device Intelligence & Command Bar** — Natural-language playlist and queue actions plus Safari/WebKit extension support.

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
| `⌘ ↑` | Volume Up (+10%) |
| `⌘ ↓` | Volume Down (-10%) |
| `⌘ S` | Toggle Shuffle |
| `⌘ R` | Cycle Repeat Mode |
| `⌘ L` | Toggle Live Lyrics |
| `⌘ ⇧ U` | Toggle Playback Queue |
| `⌘ ⇧ C` | Toggle Comments |
| `⌘ ⇧ F` | Toggle Full-Screen Player |
| `⌘ ⇧ M` | Toggle Mini Player |
| `⌘ ⇧ R` | Refresh Home Feed |
| `⌘ F` | Search |
| `⌘ 1` / `⌘ 2` / `⌘ 3` | Switch to Home / Explore / Library |
| `Esc` | Close Full-Screen View |

---

## Build from Source (Developers)

Requires macOS 15.4+ and Xcode Command Line Tools (`xcode-select --install`):

```bash
git clone https://github.com/gst537/YT_music.git
cd YT_music
./Scripts/install_app.sh
```

To build a distributable Universal `.dmg` locally:

```bash
ARCHES="arm64 x86_64" BREEZE_SIGNING=adhoc ./Scripts/build-app.sh release
./Scripts/package-release.sh
```

<details>
<summary>Maintainer Guide: Publishing a GitHub Release & Homebrew Tap</summary>

1. Create a public GitHub repo named `gst537/homebrew-breeze` containing the generated [Casks/breeze.rb](Casks/breeze.rb) (optionally add a PAT as the `HOMEBREW_TAP_TOKEN` repository secret in `YT_music` so CI updates the cask automatically on every release).
2. Tag and push a version:
   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   ```
   GitHub Actions ([release.yml](.github/workflows/release.yml)) automatically runs tests, builds the Universal (`arm64 + x86_64`) `.dmg` and `.zip`, generates `SHA256SUMS.txt` and `breeze.rb`, and publishes the GitHub Release.

</details>

---

## License

Breeze is open source software released under the [MIT License](LICENSE).
