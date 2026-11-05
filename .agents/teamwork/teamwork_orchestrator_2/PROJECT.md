# Project: YouTube Music macOS Desktop QA Audit & Dynamic Island Overhaul

## Architecture
Comprehensive overhaul of the Dynamic Island and end-to-end bug remediation across all native UI surfaces, playback synchronization, search, and release installation.

```
┌────────────────────────────────────────────────────────────────────────┐
│                        YouTubeMusicNative.app                          │
└────────────────────────────────────────────────────────────────────────┘
    │                  │                         │               │
    ▼                  ▼                         ▼               ▼
┌──────────────┐ ┌──────────────┐          ┌──────────────┐ ┌──────────────┐
│Dynamic Island│ │ Main Window  │          │ Mini Player  │ │Quick Search  │
│(Notch & Pill │ │(Extended/Full│          │(Floating PiP │ │(⌘K Raycast   │
│ 3-tier state)│ │ Stages & Bar)│          │ Compact Lyrc)│ │ Arrow Nav)   │
└───────┬──────┘ └──────┬───────┘          └──────┬───────┘ └──────┬───────┘
        │               │                         │                │
        └───────────┬───┴─────────────────────────┴────────────────┘
                    ▼
         ┌──────────────────────┐
         │       AppState       │
         │ (Centralized Lyrics  │
         │  & Palette updates)  │
         └──────────┬───────────┘
                    │
        ┌───────────┼────────────────────────┬──────────────────────┐
        ▼           ▼                        ▼                      ▼
 ┌─────────────┐ ┌──────────────────────┐ ┌────────────────────┐ ┌──────────────────┐
 │LyricsManager│ │ ColorExtractor       │ │ GlobalHotkeyMgr    │ │ LocalWebSocket   │
 │(Live Synced)│ │ (Artwork Palette)    │ │ (Carbon Hotkeys)   │ │ Server (:49152)  │
 └─────────────┘ └──────────────────────┘ └────────────────────┘ └────────┬─────────┘
                                                                          │
                                                                          ▼
                                                               ┌────────────────────┐
                                                               │ WebKit Headless    │
                                                               │ Streaming Engine   │
                                                               └────────────────────┘
```

## Feature Inventory
| # | Feature | Description | Milestone | Source |
|---|---------|-------------|-----------|--------|
| 1 | Non-Notch Dynamic Island Pill | Render unified, centered capsule pill (artwork, scrolling title/artist, live waveform) without 160pt void on non-notch displays | M1 | Survey 1 |
| 2 | Notch Occlusion Elimination | Position expanded card cleanly below physical camera housing (`screen.frame.maxY - notchHeight - height - 6`) | M1 | Survey 1 |
| 3 | Single Persistent Hosting View & Spring Animations | Maintain single `NSHostingView` and drive smooth SwiftUI spring animations reactively | M1 | Survey 1 |
| 4 | 3-Tier Island Modes (Compact/Medium/Expanded) | Add `.medium` state (~320x58pt) with compact transport controls alongside `.compact` and `.expanded` | M1 | Survey 1 |
| 5 | Hover Hysteresis & Grace Period | Add 350ms exit grace timer on `mouseExited` and click-to-pin support to prevent jitter | M1 | Survey 1 |
| 6 | Auto-Show Loop & Dismissal Guard | Introduce `userDismissed` flag and restrict auto-show triggers to track transitions rather than progress ticks | M1 | Survey 1 |
| 7 | Island Window Shadow & TopBar Sync | Enable window shadow without frame clipping; conform controller to `ObservableObject` for reactive button tint | M1 | Survey 1 |
| 8 | Screen Parameters Observer | Listen for `NSApplication.didChangeScreenParametersNotification` to recompute notch geometry on display plug/unplug | M1 | Survey 1 |
| 9 | Centralized Lyrics & Palette in AppState | Update `LyricsManager.updateCurrentTime` and `fetchLyrics` / `ColorExtractor.extractPalette` centrally in `AppState.currentTrack.didSet` | M2 | Survey 2 |
| 10 | Live Synchronized Lyrics Highlighting | Fix line progression and smooth auto-scrolling across Extended Now Playing and Fullscreen stages | M2 | Survey 2 |
| 11 | Plain Lyrics Fallback | Display `lyricsManager.rawPlainText` in scrollable view when synchronized lines are unavailable | M2 | Survey 2 |
| 12 | Seek Scrubber Snap-Back Fix | Prevent thumb and time label flickering on seek release in Extended Now Playing stage | M2 | Survey 2 |
| 13 | Fullscreen Stage ESC & Lifecycle | Support ESC key dismissal for Fullscreen Stage in `MainWindowView` and ensure proper lifecycle triggers | M2 | Survey 2 |
| 14 | Sidebar & Lyrics Drawer Bottom Padding | Add 76pt bottom inset to `NativeSidebarView` and `NativeLyricsDrawerView` to prevent floating player bar overlap | M2 | Survey 2 |
| 15 | Raycast Quick Search Keyboard Navigation | Add `↑`/`↓` arrow key navigation and Enter selection in `QuickSearchModalView` | M2 | Survey 2 |
| 16 | Mini Player Lyrics & Close Button Polish | Replace 300pt-spaced lyrics view with compact drawer and hide overlapping window close traffic light | M2 | Survey 2, 3 |
| 17 | Dynamic Catalog Profile & Deprecation Cleanup | Replace hardcoded "TARUN" with dynamic profile name; resolve macOS 14 `.onChange` deprecations | M2 | Survey 2, 3 |
| 18 | Automated Test Suite 100% Green Verification | Verify all 15 test suites pass cleanly via `./Tests/run_all_tests.sh` | M3 | Survey 3 |
| 19 | Clean Release Build & Installation | Clean release compilation and installation to `/Applications/YT Music.app` via `Scripts/install_app.sh` | M3 | Survey 3 |
| 20 | Runtime Launch & Process Stability | Verify installed `/Applications/YT Music.app` launches cleanly and runs with zero crashes | M3 | Survey 3 |

## Milestones
| # | Name | Scope | Dependencies | Status |
|---|------|-------|-------------|--------|
| M1 | Comprehensive Dynamic Island Overhaul | Non-notch pill, notch occlusion fix, 3-tier modes, persistent hosting view & spring animations, hover debounce, auto-show guard, shadow & screen observer | none | DONE |
| M2 | End-to-End Application QA & Bug Fixes | Centralized lyrics time & palette in AppState, synced/plain lyrics, scrubber seek fix, fullscreen ESC dismissal, sidebar overlap clearance, ⌘K arrow nav, mini player polish, catalog user name, .onChange deprecations | M1 | DONE |
| M3 | Test Suite Verification, Release Build & Installation | `./Tests/run_all_tests.sh` 16/16 green verification, release build compilation, installation to `/Applications/YT Music.app`, process launch verification | M1, M2 | DONE |

## Interface Contracts

### DynamicIslandWindowController ↔ Views
- Controller state (`DynamicIslandWindowController.swift`):
  ```swift
  public enum IslandMode: Equatable {
      case compact
      case medium
      case expanded
  }

  public final class DynamicIslandWindowController: NSObject, ObservableObject, NSWindowDelegate {
      @Published public private(set) var isVisible: Bool = false
      @Published public private(set) var mode: IslandMode = .compact
      public private(set) var isPinned: Bool = false
      
      public func setMode(_ newMode: IslandMode, animate: Bool = true)
      public func toggle()
      public func show()
      public func hide()
  }
  ```

### AppState ↔ Lyrics & UI Stages
- `AppState.swift`:
  ```swift
  @Published public var currentTrack: TrackState = .empty {
      didSet {
          // System & Media updates
          NowPlayingManager.shared.update(with: currentTrack)
          NotificationManager.shared.notifyTrackChange(track: currentTrack)
          // Live lyrics time progression
          LyricsManager.shared.updateCurrentTime(currentTrack.currentTime)
          // Track transition updates
          if currentTrack.title != oldValue.title || currentTrack.artist != oldValue.artist {
              LyricsManager.shared.fetchLyrics(for: currentTrack)
              if !currentTrack.artworkUrl.isEmpty {
                  ColorExtractor.shared.extractPalette(from: currentTrack.artworkUrl)
              }
          }
      }
  }
  ```

## Code Layout
- `YouTubeMusicNative/DynamicIsland/`
  - `NotchGeometry.swift` (Display notch calculation and safe margin logic)
  - `DynamicIslandWindowController.swift` (Observable window controller, hover/pin logic, geometry updater)
  - `AtollDynamicIslandView.swift` (SwiftUI adaptive island: non-notch pill vs notch dual-wing, compact/medium/expanded)
  - `DynamicIslandView.swift` (Compact & expanded helper views)
- `YouTubeMusicNative/App/`
  - `AppState.swift` (Centralized state coordination, lyrics & color updates)
  - `WebViewManager.swift` (Headless streaming engine, script bridge)
- `YouTubeMusicNative/Views/`
  - `MainWindowView.swift` (Window layers, ESC shortcut handler, zIndex management)
  - `NativeSidebarView.swift` (Sidebar navigation, bottom player bar padding)
  - `ExtendedNowPlayingStageView.swift` (Queue, synchronized & plain lyrics, scrubber seek resilience)
  - `AppleMusicFullscreenStageView.swift` (Fullscreen stage, lyrics sync, palette reactivity)
  - `NativeLyricsDrawerView.swift` (Drawer lyrics view, bottom padding)
  - `NativeCatalogView.swift` (Catalog shelves, dynamic user name)
- `YouTubeMusicNative/QuickSearch/`
  - `QuickSearchModalView.swift` (Search input, suggestions list, arrow key navigation)
- `YouTubeMusicNative/MiniPlayer/`
  - `MiniPlayerWindowController.swift` (Floating window, hidden traffic lights)
  - `MiniPlayerView.swift` (Compact tile, compact lyrics integration)
- `Tests/`
  - `Tests/run_all_tests.sh` (Consolidated test runner)
  - `Tests/EmpiricalTests/*` (15 empirical test suites)
- `Scripts/`
  - `install_app.sh` (Release build & installation script)
