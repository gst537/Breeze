# Project: YouTube Music Native macOS Daily Driver Elevation

## Architecture
The application elevates `YouTubeMusicNative.xcodeproj` from a simple web wrapper into a premium macOS daily driver.

```
┌────────────────────────────────────────────────────────────────────────┐
│                        YouTubeMusicNative.app                          │
└────────────────────────────────────────────────────────────────────────┘
    │                     │                          │               │
    ▼                     ▼                          ▼               ▼
┌──────────────┐   ┌──────────────┐          ┌──────────────┐  ┌──────────────┐
│ MenuBarExtra │   │ Main Window  │          │ Mini Player  │  │ System Menus │
│(StatusItem & │   │(WebViewMgr & │          │(Floating PiP │  │(NSApp.main   │
│ PopoverView) │   │  WKWebView)  │          │  Companion)  │  │    Menu)     │
└───────┬──────┘   └──────┬───────┘          └──────┬───────┘  └──────┬───────┘
        │                 │                         │                 │
        └────────────┬────┴─────────────────────────┴─────────────────┘
                     ▼
          ┌──────────────────────┐
          │       AppState       │
          └──────────┬───────────┘
                     │
         ┌───────────┼────────────────────────┬──────────────────────┐
         ▼           ▼                        ▼                      ▼
  ┌─────────────┐ ┌──────────────────────┐ ┌────────────────────┐ ┌──────────────────┐
  │ NowPlaying  │ │ NotificationManager  │ │ GlobalHotkeyMgr    │ │ LocalWebSocket   │
  │ Manager     │ │ (UserNotifications)  │ │ (Carbon Hotkeys)   │ │ Server (:49152)  │
  │(MediaPlayer)│ └──────────────────────┘ └────────────────────┘ └────────┬─────────┘
  └─────────────┘                                                          │
                                                                           ▼
                                                                ┌────────────────────┐
                                                                │ YouTubeMusic       │
                                                                │ Extension (Safari) │
                                                                └────────────────────┘
```

## Feature Inventory
| # | Feature | Description | Milestone | Source |
|---|---------|-------------|-----------|--------|
| 1 | JSON Null/NaN Resilience | Protect TrackState decoding when video duration is NaN during track transitions | M1 | Survey 2 |
| 2 | Bridge Throttling & Re-hooking | Throttle `timeupdate` to 500ms; MutationObserver to re-hook `<video>` in SPA | M1 | Survey 2 |
| 3 | Extended Playback State & DOM Selectors | Add `likeStatus`, `repeatMode`, `shuffle` to TrackState; fix `#left-controls` selectors | M1 | Survey 2 |
| 4 | WebKit Auth & External Link Handling | Implement `WKUIDelegate` for login popups and `WKNavigationDelegate` policy for external links | M1 | Survey 1, 2 |
| 5 | WebSocket Port Reuse | Configure `allowLocalEndpointReuse = true` on `LocalWebSocketServer` port 49152 | M1 | Survey 1 |
| 6 | System Now Playing Info Center | Publish title, artist, album, duration, elapsed time, and artwork to `MPNowPlayingInfoCenter` | M2 | Survey 1, 2, 3 |
| 7 | Remote Command Center Integration | Support physical media keys (F7-F9), AirPods gestures, Control Center, and lock screen | M2 | Survey 1, 2, 3 |
| 8 | Native macOS Main Menu | Full `NSApp.mainMenu` with Edit (`⌘C`, `⌘V`, `⌘A`), File (`⌘W`), Playback, View (`⌘R`), App | M2 | Survey 1, 3 |
| 9 | Expanded Global Hotkeys | Add hotkeys for Like (`⌥⌘L`), Mini Player (`⌥⌘M`), and Show/Hide Player (`⌥⌘Y`) | M2 | Survey 3 |
| 10 | Rich Track Change Notifications | Post `UNNotificationRequest` with album art attachment on song change | M3 | Survey 3 |
| 11 | Compact Floating Mini Player | Dedicated floating `NSWindow` (~300x110) with artwork, title, scrubber, and hover controls | M3 | Survey 3 |
| 12 | Popover & Status Item Polish | Add Like button, repeat/shuffle controls to Popover; add icon-only mode to prevent notch crowding | M3 | Survey 3 |
| 13 | Window Autosave & Geometry Polish | Set `window.setFrameAutosaveName("YTMMainWindow")`, minimum size constraint, clean top padding | M3 | Survey 1, 3 |
| 14 | Comprehensive E2E Smoke Testing | Clean `xcodebuild`, manual smoke test suite verifying all native capabilities and regressions | M4 | Original Request |

## Milestones
| # | Name | Scope | Dependencies | Status |
|---|------|-------|-------------|--------|
| M1 | Web Bridge & Core Reliability | Fix JSON null decoding, throttle IPC, SPA re-hooking, `#left-controls` selectors, `WKUIDelegate`, port reuse | none | DONE |
| M2 | System Media & Menu Integration | `MPNowPlayingInfoCenter`, `MPRemoteCommandCenter`, `NSApp.mainMenu` (clipboard/shortcuts), global hotkeys | M1 | DONE |
| M3 | Desktop UI & Multitasking Features | Floating Mini Player, rich notifications, popover controls (Like/shuffle/repeat), window autosave | M1, M2 | DONE |
| M4 | Final Build & E2E Smoke Testing | Full clean build verification via `xcodebuild`, regression verification, smoke testing runbook | M1, M2, M3 | DONE |

## Interface Contracts

### M1 ↔ M2: Playback State & Command Dispatch
- Data Model (`ProtocolModels.swift`):
  ```swift
  public struct TrackState: Codable, Equatable {
      public var title: String
      public var artist: String
      public var album: String
      public var artworkUrl: String
      public var isPlaying: Bool
      public var currentTime: Double
      public var duration: Double // Must safely decode null as 0.0
      public var volume: Double
      public var likeStatus: String // "LIKE" | "DISLIKE" | "INDIFFERENT"
      public var repeatMode: String // "NONE" | "ONE" | "ALL"
      public var isShuffled: Bool
  }
  ```
- AppState Actions (`AppState.swift`):
  ```swift
  func togglePlay()
  func play()
  func pause()
  func next()
  func previous()
  func seek(to seconds: Double)
  func setVolume(_ volume: Double)
  func toggleLike()
  func toggleShuffle()
  func toggleRepeat()
  ```

### M2 ↔ M3: UI Controls & Remote Observers
- `NowPlayingManager`:
  - Listens to `AppState.shared.$currentTrack`
  - Updates `MPNowPlayingInfoCenter.default().nowPlayingInfo`
  - Routes `MPRemoteCommandCenter` commands into `AppState.shared` actions
- `NotificationManager`:
  - Listens to `AppState.shared.$currentTrack`
  - Fires `UNNotificationRequest` with cached artwork on track transition
- `MiniPlayerWindowController`:
  - `toggle()` to show/hide floating window
  - Binds to `AppState.shared`

## Code Layout
- `YouTubeMusicNative/App/`
  - `YouTubeMusicNativeApp.swift` (App entry point, lifecycle, scene setup)
  - `AppState.swift` (State coordinator, published track state, command dispatcher)
  - `WebViewManager.swift` (WKWebView management, script injection, UI/navigation delegates)
- `YouTubeMusicNative/Playback/`
  - `NowPlayingManager.swift` (MPNowPlayingInfoCenter & MPRemoteCommandCenter)
- `YouTubeMusicNative/Menus/`
  - `MenuManager.swift` (NSApp.mainMenu creation, responder chain shortcuts)
- `YouTubeMusicNative/Notifications/`
  - `NotificationManager.swift` (UserNotifications integration with artwork attachments)
- `YouTubeMusicNative/MiniPlayer/`
  - `MiniPlayerWindowController.swift` (Floating NSWindow controller)
  - `MiniPlayerView.swift` (Compact SwiftUI player view with hover controls)
- `YouTubeMusicNative/Hotkeys/`
  - `GlobalHotkeyManager.swift` (Carbon global hotkeys registration)
- `YouTubeMusicNative/Networking/`
  - `ProtocolModels.swift` (TrackState, OutboundCommand)
  - `LocalWebSocketServer.swift` (NWListener WebSocket server on port 49152)
- `YouTubeMusicNative/Views/`
  - `PopoverPlayerView.swift` (Menu bar popover player view)
  - `StatusItemView.swift` (Menu bar status item view)
  - `ScrubberView.swift` (Interactive progress bar)
  - `ArtworkImageView.swift` (Async cover art view)
