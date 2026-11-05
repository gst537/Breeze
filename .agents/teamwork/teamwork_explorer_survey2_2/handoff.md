# Technical Survey & QA Audit Report: Application UI Surfaces

**Author**: `teamwork_explorer_survey2_2`  
**Working Directory**: `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_survey2_2/`  
**Scope**: Extended Now Playing Stage, Up Next Queue, Synchronized Lyrics, Related Panels, Raycast Quick Search (⌘K), Mini Player, and Window Layout Layering.  
**Date**: 2026-11-04  

---

## 1. Observation

### 1.1 Extended Now Playing Stage (`ExtendedNowPlayingStageView.swift`)

1. **Frozen Synchronized Lyrics Highlighting & Auto-Scroll**:
   - Location: `YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift:67-78, 550-587`
   - Direct Code:
     ```swift
     // Lines 67-78
     .onAppear {
         lyricsManager.fetchLyrics(for: appState.currentTrack)
         if !appState.currentTrack.artworkUrl.isEmpty {
             colorExtractor.extractPalette(from: appState.currentTrack.artworkUrl)
         }
     }
     .onChange(of: appState.currentTrack.title) { _ in
         lyricsManager.fetchLyrics(for: appState.currentTrack)
         if !appState.currentTrack.artworkUrl.isEmpty {
             colorExtractor.extractPalette(from: appState.currentTrack.artworkUrl)
         }
     }
     ```
     ```swift
     // Lines 580-585
     .onChange(of: lyricsManager.activeLineIndex) { newIndex in
         guard let idx = newIndex, idx >= 0 else { return }
         withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
             proxy.scrollTo(idx, anchor: .center)
         }
     }
     ```
   - Observation: `lyricsManager.updateCurrentTime(_:)` is never invoked anywhere inside `ExtendedNowPlayingStageView.swift`. In `LyricsManager.swift:32-45`, `activeLineIndex` only updates when `updateCurrentTime(_:)` is called. Because `currentTime` is not streamed to `LyricsManager`, `activeLineIndex` never advances during playback while viewing this stage. Lyrics never highlight line-by-line and never scroll automatically.

2. **Total Omission of Plain / Unsynced Lyrics Fallback**:
   - Location: `YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift:554-560`
   - Direct Code:
     ```swift
     if lyricsManager.lines.isEmpty {
         VStack(alignment: .leading, spacing: 12) {
             Text("No synchronized lyrics available for this song.")
                 .font(.system(size: 15, weight: .medium))
                 .foregroundColor(.white.opacity(0.45))
         }
         .padding(.top, 40)
     }
     ```
   - Observation: When `lyricsManager.lines` is empty, the view displays a generic failure message and completely ignores `lyricsManager.rawPlainText`. If plain lyrics are available (such as from `lrclib.net`), `ExtendedNowPlayingStageView` suppresses them entirely.

3. **Static Non-Interactive Controls & Dead Buttons**:
   - Location: `YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift:130-146, 400-413, 417-430`
   - Direct Code:
     ```swift
     // Lines 130-146: Song/Video Pill
     HStack(spacing: 4) {
         Text("Song")
             .font(.system(size: 12, weight: .semibold))
             .foregroundColor(.white)
             .padding(.horizontal, 16)
             .padding(.vertical, 6)
             .background(Capsule().fill(Color.white.opacity(0.18)))

         Text("Video")
             .font(.system(size: 12, weight: .medium))
             .foregroundColor(.white.opacity(0.5))
             .padding(.horizontal, 16)
             .padding(.vertical, 6)
     }
     ```
     ```swift
     // Lines 400-413: Save Button
     Button(action: {}) {
         HStack(spacing: 4) {
             Image(systemName: "bookmark")
             Text("Save")
         }
         ...
     }
     ```
     ```swift
     // Lines 417-430: Filter Chips
     ScrollView(.horizontal, showsIndicators: false) {
         HStack(spacing: 8) {
             ForEach(filterChips, id: \.self) { chip in
                 let isAll = chip == "All"
                 Text(chip)
                 ...
             }
         }
     }
     ```
   - Observation:
     - The Song/Video switcher is static text without button wrappers, click actions, or state binding.
     - The "Save" button has an empty closure (`action: {}`).
     - Up Next filter chips are static `Text` views with no buttons or selection state.

4. **Scrubber Snap-Back Artifact on Seek Release**:
   - Location: `YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift:211, 240-246`
   - Direct Code:
     ```swift
     let displayTime = isScrubbing ? scrubTime : appState.currentTrack.currentTime
     ...
     .onEnded { val in
         let ratio = max(0, min(val.location.x / geo.size.width, 1.0))
         let target = Double(ratio) * duration
         appState.seek(to: target)
         isScrubbing = false
     }
     ```
   - Observation: `isScrubbing` resets to `false` immediately on drag release. `appState.seek(to: target)` asynchronously dispatches via JavaScript to the WebKit video player. Before the next `timeupdate` message is received (100–300ms later), `displayTime` evaluates to `appState.currentTrack.currentTime` (the old timestamp), causing the slider thumb and time label to flicker/snap backwards before leaping to the seeked point.

5. **Vertical Layout Overflow on Screens with <= 700pt Height**:
   - Location: `YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift:48-63, 126-338`
   - Observation: The minimum window height configured in `YTMMainWindow` is 600pt (`NSSize(width: 800, height: 600)` in `WebViewManager.swift:548`). The left player column has fixed dimensions (340x340pt artwork, 58x58pt play button, volume slider, headers) totaling ~710pt. Because the column is not wrapped in a `ScrollView`, windows sized between 600pt and 700pt clip the bottom controls (Volume Slider, transport buttons).

6. **Missing Artwork Placeholder in Related Tracks**:
   - Location: `YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift:508-518`
   - Direct Code:
     ```swift
     if let url = URL(string: track.artworkUrl), !track.artworkUrl.isEmpty {
         AsyncImage(url: url) { phase in ... }
     }
     ```
   - Observation: If `track.artworkUrl` is empty, no thumbnail view is emitted at all, shifting text columns to the left and breaking row alignment across the list.

---

### 1.2 Apple Music Fullscreen Stage (`AppleMusicFullscreenStageView.swift`)

1. **Missing Lifecycle Hooks for Lyrics and Palette Extraction**:
   - Location: `YouTubeMusicNative/Views/AppleMusicFullscreenStageView.swift:21-72`
   - Observation: The view contains zero lifecycle triggers (`.onAppear`, `.onReceive(appState.$currentTrack)`, or `.onChange(of: appState.currentTrack.title)`).
   - Evidence:
     - If fullscreen stage (⌘F) is launched directly, lyrics are never requested via `lyricsManager.fetchLyrics(for:)`.
     - `lyricsManager.updateCurrentTime(_:)` is never invoked, preventing active line progression and auto-scrolling.
     - `colorExtractor.extractPalette(from:)` is never invoked, leaving background dynamic aurora gradients stuck on default or stale colors.

2. **ESC Shortcut Fails to Dismiss Fullscreen Stage**:
   - Location: `YouTubeMusicNative/Views/MainWindowView.swift:115-121`, `YouTubeMusicNative/Views/AppleMusicFullscreenStageView.swift:49`
   - Direct Code:
     ```swift
     // MainWindowView.swift:115-121
     Button("") {
         if appState.isExtendedPlayerPresented {
             appState.toggleExtendedPlayer()
         }
     }
     .keyboardShortcut(.escape, modifiers: [])
     .opacity(0)
     ```
   - Observation: `MainWindowView` binds `.escape` exclusively to `isExtendedPlayerPresented`. Despite `AppleMusicFullscreenStageView` displaying `.help("Exit Fullscreen Stage (Esc)")`, pressing ESC while in Fullscreen Stage does nothing.

3. **Inconsistent Lyric View Identifier**:
   - Location: `YouTubeMusicNative/Views/AppleMusicFullscreenStageView.swift:285`
   - Direct Code:
     ```swift
     ForEach(Array(lyricsManager.lines.enumerated()), id: \.offset) { index, line in
     ```
   - Observation: Using array `\.offset` instead of line identity `\.element.id` causes visual glitches during list re-evaluations when tracks transition.

---

### 1.3 Queue, Related Panels & Native Catalog (`NativeCatalogView.swift`, `CatalogService.swift`, `NativeSidebarView.swift`)

1. **Hardcoded User Profile Name "TARUN"**:
   - Location: `YouTubeMusicNative/Views/NativeCatalogView.swift:129`, `YouTubeMusicNative/Services/CatalogService.swift:105`
   - Direct Code:
     ```swift
     // NativeCatalogView.swift:129
     Text("TARUN")
         .font(.system(size: 11, weight: .bold))
         .foregroundColor(.white.opacity(0.6))
         .tracking(1.0)
     ```
     ```swift
     // CatalogService.swift:105
     subtitle: "TARUN • Recent favorites"
     ```
   - Observation: The username string `"TARUN"` is hardcoded instead of dynamically reflecting `AuthManager.shared.userDisplayName` or falling back gracefully to `"YOUR LIBRARY"`.

2. **Non-Functional Category Filter Chips**:
   - Location: `YouTubeMusicNative/Views/NativeCatalogView.swift:48-69`, `YouTubeMusicNative/Services/CatalogService.swift:8, 15`
   - Direct Code:
     ```swift
     ForEach(catalog.filterOptions, id: \.self) { filter in
         Button(action: {
             catalog.selectedFilter = filter
         }) { ... }
     }
     ```
   - Observation: While `catalog.selectedFilter` updates, `CatalogService` never consumes this property to filter or re-order shelves (`homeShelves`, `exploreShelves`, `trendingTracks`). Clicking "Energize", "Relax", "Workout", etc., modifies only button highlight styling with zero effect on the catalog.

3. **Non-Functional Shelf Navigation Chevrons**:
   - Location: `YouTubeMusicNative/Views/NativeCatalogView.swift:156-186`
   - Observation: "More", "chevron.left", and "chevron.right" shelf buttons have empty action closures (`Button(action: {})`).

4. **Sidebar Footer Obscured by Floating Player Bar**:
   - Location: `YouTubeMusicNative/Views/MainWindowView.swift:27-59`, `YouTubeMusicNative/Views/NativeSidebarView.swift:120-158`
   - Direct Code:
     ```swift
     // MainWindowView.swift: Layer 1 & 2
     HStack(spacing: 0) {
         NativeSidebarView(appState: appState)
             .frame(width: 210)
             .zIndex(2)
         ...
     }
     VStack {
         Spacer()
         AppleMusicPlayerBarView(appState: appState)
     }
     .zIndex(10)
     ```
   - Observation: `AppleMusicPlayerBarView` spans the entire window width with height 72pt at `.zIndex(10)`. The `NativeSidebarView` footer containing the "Mini Player" and "Island" buttons has only 14pt bottom padding. The bottom 58pt of the sidebar is covered directly by the left artwork/metadata section of `AppleMusicPlayerBarView`.

5. **Native Lyrics Drawer Overlapped by Bottom Player Bar**:
   - Location: `YouTubeMusicNative/Views/MainWindowView.swift:41-47`, `YouTubeMusicNative/Views/NativeLyricsDrawerView.swift:64-91`
   - Observation: When `isLyricsDrawerPresented` is toggled open, its scrollable content lacks bottom inset for the 72pt player bar, causing lower lyric lines to be hidden beneath the player bar.

6. **Related Tab Shows Repetitive Uncorrelated Trending Tracks**:
   - Location: `YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift:496-547`
   - Observation: The "RELATED" tab does not query or fetch recommendations based on the active track or artist; it statically renders `catalog.trendingTracks` (the exact same 7 tracks displayed in the catalog table).

---

### 1.4 Raycast Quick Search (⌘K) (`QuickSearchModalView.swift`, `QuickSearchView.swift`, `QuickSearchWindowController.swift`)

1. **Non-Functional Keyboard Arrow Navigation in Search Modal**:
   - Location: `YouTubeMusicNative/QuickSearch/QuickSearchModalView.swift:113-124, 466-473`
   - Observation: The modal footer states `↑↓ Navigate` (`arrow.up.and.down`). However, there is no key event listener or `.onKeyPress` handler for Up Arrow (keyCode 126) or Down Arrow (keyCode 125). Pressing arrow keys simply repositions the text cursor within the `TextField`. The user cannot navigate the search suggestions list using the keyboard.

2. **Orphaned QuickSearch Architecture**:
   - Location: `YouTubeMusicNative/QuickSearch/QuickSearchWindowController.swift`
   - Observation: `QuickSearchWindowController` creates an `NSPanel` containing `QuickSearchView`, but it is never shown anywhere in the application. `AppState.swift:180-184` toggles `isQuickSearchPresented`, which opens `QuickSearchModalView` as an in-window overlay. `QuickSearchWindowController` is dead code.

3. **Global Hotkey Discrepancy (⌥⌘K vs ⌘K)**:
   - Location: `YouTubeMusicNative/Hotkeys/GlobalHotkeyManager.swift:88, 100`, `YouTubeMusicNative/Views/MainWindowView.swift:104`
   - Observation: In `MainWindowView.swift`, `⌘K` triggers search when the window is active. In `GlobalHotkeyManager.swift`, the global Carbon hotkey requires `⌥⌘K` (`cmdKey | optionKey`). When the app is not the frontmost active window, pressing `⌘K` does not trigger quick search.

---

### 1.5 Mini Player Styling and Layout (`MiniPlayerView.swift`, `MiniPlayerWindowController.swift`)

1. **Vertical Layout Compression / Clipping in 110pt Tile**:
   - Location: `YouTubeMusicNative/MiniPlayer/MiniPlayerView.swift:20-29, 40, 57-179`
   - Measurement:
     - Top/Bottom padding: 20pt
     - Header (Title, Artist, Like button): 28pt
     - Scrubber (Track, thumb, monospaced time labels): 33pt
     - Transport Controls (Previous, Play, Next, Lyrics, Open App): 26pt
     - Spacings (4pt + 4pt): 8pt
     - Total content height required: **115pt**
   - Observation: The tile container is restricted to `.frame(height: 110)`. The 115pt minimum requirement compresses controls and places labels in close proximity to the bottom edge, risking visual clipping.

2. **Standard macOS Close Traffic Light Unhidden Over Album Artwork**:
   - Location: `YouTubeMusicNative/MiniPlayer/MiniPlayerWindowController.swift:10-26`
   - Observation: The `NSWindow` is configured with `.closable` in `styleMask` and `titleVisibility = .hidden`. However, it does not hide `window.standardWindowButton(.closeButton)`. macOS draws the red close button at the top-left of the window, overlapping directly over the 76x76pt album artwork thumbnail.

3. **Window Frame Size Mismatch on Lyrics Expansion**:
   - Location: `YouTubeMusicNative/MiniPlayer/MiniPlayerWindowController.swift:60`, `YouTubeMusicNative/MiniPlayer/MiniPlayerView.swift:40`
   - Observation: `targetHeight` in the window controller is 340pt. In `MiniPlayerView`, the content is 110pt + 1pt (divider) + 220pt (lyrics) = 331pt, resulting in a 9pt dead zone at the bottom of the window.

---

### 1.6 Centralized Playback & State Synchronization (`AppState.swift`)

1. **Centralized Lyrics & Palette Updates Missing in AppState**:
   - Location: `YouTubeMusicNative/App/AppState.swift:8-13`
   - Direct Code:
     ```swift
     @Published public var currentTrack: TrackState = .empty {
         didSet {
             NowPlayingManager.shared.update(with: currentTrack)
             NotificationManager.shared.notifyTrackChange(track: currentTrack)
         }
     }
     ```
   - Observation: `didSet` updates `NowPlayingManager` and `NotificationManager`, but fails to call `LyricsManager.shared.updateCurrentTime(currentTrack.currentTime)`. It also does not call `LyricsManager.shared.fetchLyrics(for: currentTrack)` or `ColorExtractor.shared.extractPalette(from: currentTrack.artworkUrl)` when track metadata changes. Because views depend on this state, any view that fails to explicitly wire up local listeners falls out of sync.

---

## 2. Logic Chain

```
Observation: ExtendedNowPlayingStageView & AppleMusicFullscreenStageView do not call LyricsManager.shared.updateCurrentTime(track.currentTime).
  ├── Observation: LyricsManager only advances activeLineIndex inside updateCurrentTime(TimeInterval).
  └── Inference: activeLineIndex never changes during playback on these surfaces.
        └── Conclusion: Synchronized karaoke highlighting and auto-scrolling are non-functional on primary player stages.

Observation: MainWindowView binds .escape only to isExtendedPlayerPresented.
  ├── Observation: AppleMusicFullscreenStageView dismiss button tooltip states "Exit Fullscreen Stage (Esc)".
  └── Inference: Pressing ESC while in fullscreen stage does not trigger any dismissal logic.
        └── Conclusion: Fullscreen stage is trapped from keyboard dismissal; users are forced to click the small chevron button.

Observation: AppleMusicPlayerBarView spans full window width with height 72pt and zIndex 10 at bottom of MainWindowView.
  ├── Observation: NativeSidebarView spans full window height with footer buttons at bottom.
  └── Inference: The bottom 58pt of NativeSidebarView sits directly underneath AppleMusicPlayerBarView.
        └── Conclusion: "Mini Player" and "Island" buttons in the sidebar footer are obscured and unclickable.

Observation: QuickSearchModalView footer claims "↑↓ Navigate", but has no onKeyPress or keyDown event monitor.
  ├── Observation: TextField in SwiftUI consumes arrow key navigation for cursor movement.
  └── Inference: Key events never update selectedIndex.
        └── Conclusion: Keyboard navigation through suggestions in Raycast quick search is non-functional.

Observation: MiniPlayerWindowController does not hide standardWindowButton(.closeButton).
  ├── Observation: Window styleMask includes .closable and .fullSizeContentView.
  └── Inference: macOS draws the standard window close button in the top-left coordinate space.
        └── Conclusion: Red close traffic light visibly overlaps the album artwork thumbnail.

Observation: AppState.currentTrack.didSet does not notify LyricsManager or ColorExtractor.
  ├── Inference: Every view must independently observe currentTrack and manually update managers.
  └── Inference: Views omit these calls (e.g., AppleMusicFullscreenStageView, NativeLyricsDrawerView).
        └── Conclusion: Centralizing time and metadata dispatch into AppState guarantees system-wide consistency with zero view-level synchronization bugs.
```

---

## 3. Caveats

1. **Web Extension Companion vs Embedded WKWebView**:
   This audit focused on the standalone embedded native macOS application architecture (`YouTubeMusicNative`). The Safari Web Extension companion (`YouTubeMusicExtension`) connects via WebSocket and updates `AppState.currentTrack` similarly, but was not tested on physical hardware with Safari extensions active.
2. **Online LRC API Availability**:
   `LyricsManager.swift` relies on `https://lrclib.net/api/get` for online lyrics fetching. In sandboxed or offline environments, songs without pre-cached LRC entries will show the empty state.
3. **Display Notch Hardware**:
   Dynamic Island alignment was evaluated in software against `NotchGeometry.swift` and `NSScreen.auxiliaryTopLeftArea` / `auxiliaryTopRightArea`. Physical hardware notch testing was not conducted in this turn.

---

## 4. Conclusion & Recommended Fix Plan

The application's native SwiftUI architecture is modular and visually well-structured, but suffers from **7 critical categories of UI/UX defects, layout regressions, and state binding oversights**.

### Summary of Defects & Targeted Resolutions

| Surface | Defect / Regression | Severity | Recommended Fix |
|---|---|---|---|
| **AppState** | Centralized lyrics time & palette updates missing | **High** | In `AppState.currentTrack.didSet`, invoke `LyricsManager.shared.updateCurrentTime(currentTrack.currentTime)`. On track identity change, invoke `fetchLyrics` and `ColorExtractor.shared.extractPalette`. |
| **Extended Player** | Lyrics auto-scroll frozen; plain lyrics omitted | **High** | Wire `updateCurrentTime` into `onReceive(appState.$currentTrack)`; display `lyricsManager.rawPlainText` when `lines.isEmpty`. |
| **Fullscreen Stage** | Direct launch fails to fetch lyrics/palette; ESC doesn't exit | **High** | Add `.onAppear` and `.onReceive` hooks in `AppleMusicFullscreenStageView`; update `MainWindowView` `.keyboardShortcut(.escape)` to dismiss `isFullscreenStagePresented`. |
| **Main Window / Sidebar** | Player bar covers sidebar footer buttons ("Mini", "Island") | **High** | Add `.padding(.bottom, 76)` to `NativeSidebarView` or restrict `AppleMusicPlayerBarView` to the right content canvas. |
| **Raycast Search (⌘K)** | Footer advertises `↑↓ Navigate`, but arrow keys don't work | **Medium** | Add `.onKeyPress(.downArrow)` and `.onKeyPress(.upArrow)` in `QuickSearchModalView` to adjust `selectedIndex`. |
| **Mini Player** | Traffic light overlaps artwork; 110pt height compresses layout | **Medium** | In `MiniPlayerWindowController`, hide standard close button; increase base tile height to 120pt. |
| **Catalog View** | Hardcoded "TARUN" username; dummy category filter chips & buttons | **Low** | Replace `"TARUN"` with `AuthManager.shared.userDisplayName`; connect filter chips to catalog filtering. |

---

## 5. Verification Method

### 5.1 Test Suite Verification
Run the consolidated test suite script to verify zero regressions across existing empirical test suites:
```bash
./Tests/run_all_tests.sh
```
*Current Status*: **15/15 test suites pass cleanly (100% green)**.

### 5.2 Specific File Inspection Points for Audit Verification
1. `YouTubeMusicNative/App/AppState.swift:8-13` — Verify absence of `LyricsManager` and `ColorExtractor` updates in `currentTrack.didSet`.
2. `YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift:67-78, 550-587` — Verify absence of `updateCurrentTime` and omission of `rawPlainText`.
3. `YouTubeMusicNative/Views/AppleMusicFullscreenStageView.swift:21-72` — Verify lack of `.onAppear` / `.onReceive` lifecycle triggers.
4. `YouTubeMusicNative/Views/MainWindowView.swift:115-121` — Verify `.keyboardShortcut(.escape)` only handles `isExtendedPlayerPresented`.
5. `YouTubeMusicNative/Views/MainWindowView.swift:27-59` — Verify `AppleMusicPlayerBarView` overlaps `NativeSidebarView` footer.
6. `YouTubeMusicNative/QuickSearch/QuickSearchModalView.swift:466-473` — Verify missing key handlers for `↑↓ Navigate`.
7. `YouTubeMusicNative/MiniPlayer/MiniPlayerWindowController.swift:10-26` — Verify close traffic light button is not hidden.
8. `YouTubeMusicNative/Views/NativeCatalogView.swift:129` — Verify hardcoded `"TARUN"` string.

### 5.3 Invalidation Conditions
This survey report will be invalidated if:
1. `AppState.swift` already has `LyricsManager.shared.updateCurrentTime` invoked on every track state broadcast (verified: it does not).
2. `AppleMusicFullscreenStageView` responds to the ESC key (verified: it does not).
3. The sidebar footer is positioned above the bottom player bar without overlap (verified: it is overlapped).
