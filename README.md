# Breeze
> A high-performance native macOS YouTube Music client with real-time 3D Spatial Audio and lossless-grade sound.

```bash
curl -fsSL https://raw.githubusercontent.com/gst537/YT_music/main/Scripts/install_app.sh | bash
```
![Breeze Demo](assets/demo.gif)

[![CI](https://github.com/gst537/YT_music/actions/workflows/ci.yml/badge.svg)](https://github.com/gst537/YT_music/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-macOS%2015%2B-black?logo=apple)](https://apple.com/macos)
[![Architecture](https://img.shields.io/badge/Architecture-Universal%20(Apple%20Silicon%20%2B%20Intel)-darkgreen)]()

---

## ✨ Features

- **🎧 Real-Time Spatial 3D Audio**: Dolby Atmos-style virtual surround sound with Blumlein binaural crossfeed (ITD ~250µs) and stereo soundstage expansion. Anchors centered vocals while projecting instruments into a wide, 3D acoustic room.
- **✨ Hi-Fi Harmonic Enhancer**: Dedicated CoreAudio DSP exciter that restores high-frequency "air" (>12 kHz) and deep analog punch (<80 Hz) compressed by lossy 256k streaming codecs.
- **🎛️ 10-Band Graphic Equalizer**: Built-in audiophile presets (`Balanced Studio 3D`, `Acoustic`, `Bass Booster`, `Vocal Clarity`, `Electronic`, `Rock`, `Classical`, `Flat`) with interactive dB sliders.
- **💎 Apple Music-Inspired Liquid Glass UI**: Frosted glass floating player bar, subtle hairline borders, and fluid 120Hz ProMotion transitions with zero bloated AI clutter.
- **⚡ Native Battery & Memory Efficiency**: Runs natively via WebKit process isolation and CoreAudio HAL tapping without heavyweight Chromium/Electron overhead.
- **⌨️ System-Wide Media & AppleScript Controls**: Fast macOS keyboard shortcuts, menu bar mini controls, and full AppleScript / Shortcuts automations.

---

## 🚀 Quick Install

### One-Command Automated Install
Run the installer directly in your terminal to build, package, sign, and install `Breeze.app` into `/Applications`:
```bash
curl -fsSL https://raw.githubusercontent.com/gst537/YT_music/main/Scripts/install_app.sh | bash
```

### Build from Source
```bash
git clone https://github.com/gst537/YT_music.git
cd YT_music
./Scripts/install_app.sh
```

---

## 🎚️ Audio Studio Architecture

Breeze routes audio through a low-latency HAL duplex audio engine (`EqualizerAudioEngine.swift`):
1. **WebKit Process Tap**: Taps audio directly from the isolated WebKit GPU playback process via CoreAudio's `CATap`.
2. **DSP Processing Pipeline**:
   - **Cascaded Biquad Filtering**: 6 to 10 second-order IIR biquad sections.
   - **Mid-Side Matrix**: Decomposes stereo into $M = \frac{L + R}{2}$ and $S = \frac{L - R}{2}$ for spatial soundstage expansion.
   - **Binaural Head-Shadow Crossfeed**: Subtle opposite-channel bleed with high-frequency attenuation to eliminate headphone fatigue.
   - **Stereo-Linked Limiter**: Envelope-follower peak limiter preventing digital clipping while preserving dynamic range.

---

## ⌨️ Global Shortcuts

| Shortcut | Action |
|---|---|
| `Space` | Play / Pause |
| `⌘ →` | Next Track |
| `⌘ ←` | Previous Track |
| `⌘ ↑` | Volume Up (+5%) |
| `⌘ ↓` | Volume Down (-5%) |
| `⌘ L` | Toggle Live Lyrics |
| `⌘ K` | Toggle Playback Queue |

---

## 🤝 Contributing

Contributions, bug reports, and suggestions are welcome! See [CONTRIBUTING.md](CONTRIBUTING.md) for local development guides and our **24-hour issue response commitment**.

---

## 📄 License

Breeze is licensed under the [MIT License](LICENSE).
