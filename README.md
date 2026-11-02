# YouTube Music Native (macOS Menu Bar Companion)

A lightweight native macOS Menu Bar companion and Safari Web Extension for YouTube Music.

## Features
- **Native SwiftUI Menu Bar Interface**: Notch-adaptive status bar item with a frosted glass (`.ultraThinMaterial`) popover showing live album artwork, song title, artist, interactive scrubbing timeline, and volume controls.
- **Sub-10ms Two-Way Sync**: Native `NWListener` WebSocket server on `127.0.0.1:49152` synchronizes playback state, timing, and commands directly with Safari / Safari Web Apps without App Group friction.
- **System-Wide Carbon Hotkeys**: Control playback from any app without accessibility permissions:
  - `⌥ ⌘ Space`: Play / Pause
  - `⌥ ⌘ →`: Next Track
  - `⌥ ⌘ ←`: Previous Track
  - `⌥ ⌘ ↑`: Volume Up (+5%)
  - `⌥ ⌘ ↓`: Volume Down (-5%)
- **Safari Web App ("Add to Dock") Integration**: Enjoy YouTube Music with hardware acceleration, native battery efficiency, Passkey/Google SSO support, and ad-banner suppression.

---

## Getting Started

### 1. Build & Run
Open the project in Xcode:
```bash
open YouTubeMusicNative.xcodeproj
```
Select the **YouTubeMusicNative** scheme and click **Run** (or `Cmd + R`). The app will appear in your macOS status bar.

### 2. Enable the Safari Extension
1. Open **Safari** -> **Settings** -> **Advanced**.
2. Ensure **Show features for web developers** is checked.
3. In the Safari menu bar, open **Develop** -> check **Allow Unsigned Extensions** (enter your Mac password if prompted).
4. Go to **Safari** -> **Settings** -> **Extensions** -> enable **YouTube Music Companion**.

### 3. Add to Dock (Standalone Web App)
1. In Safari, navigate to [music.youtube.com](https://music.youtube.com).
2. Click **File** -> **Add to Dock...**.
3. Launch the new **YouTube Music** dock icon.
4. (macOS Sonoma / Sequoia): In the YouTube Music Web App settings, ensure extensions are toggled on.
5. Start playing any song — your native Menu Bar companion will instantly populate with album artwork, live scrubber, and controls!

