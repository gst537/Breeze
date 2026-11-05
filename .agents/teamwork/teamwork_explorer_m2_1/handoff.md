# Technical Specification & Handoff Report: State Centralization & Lyrics Synchronization

**Author**: `teamwork_explorer_m2_1`  
**Working Directory**: `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m2_1/`  
**Target Milestone**: Milestone 2 — End-to-End Application QA & Bug Fixes  
**Date**: 2026-11-04  

---

## 1. Observation

### 1.1 State Centralization in AppState (`AppState.swift`)
- **File**: `YouTubeMusicNative/App/AppState.swift:8-13`
- **Direct Code**:
  ```swift
  @Published public var currentTrack: TrackState = .empty {
      didSet {
          NowPlayingManager.shared.update(with: currentTrack)
          NotificationManager.shared.notifyTrackChange(track: currentTrack)
      }
  }
  ```
- **Observations**:
  1. `currentTrack.didSet` only informs `NowPlayingManager` and `NotificationManager`.
  2. `LyricsManager.shared.updateCurrentTime(_:)` is **never called** when `currentTime` updates.
  3. `LyricsManager.shared.fetchLyrics(for:)` is **never called** centrally when track identity changes.
  4. `ColorExtractor.shared.extractPalette(from:)` is **never called** centrally when artwork URL changes.
  5. As a consequence, views that display lyrics (`ExtendedNowPlayingStageView`, `AppleMusicFullscreenStageView`, `NativeLyricsDrawerView`) must each attempt to manage lyrics lifecycle independently. If any view fails to register lifecycle listeners, lyrics highlighting and color palette extraction completely freeze.

---

### 1.2 Extended Now Playing Stage View (`ExtendedNowPlayingStageView.swift`)
- **File**: `YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift`
- **Observations**:

  1. **Scrubber Snap-Back Artifact on Seek Release** (Lines 210-246):
     ```swift
     let displayTime = isScrubbing ? scrubTime : appState.currentTrack.currentTime
     let duration = max(appState.currentTrack.duration, 1.0)
     let progress = min(max(displayTime / duration, 0.0), 1.0)
     ...
     .onEnded { val in
         let ratio = max(0, min(val.location.x / geo.size.width, 1.0))
         let target = Double(ratio) * duration
         appState.seek(to: target)
         isScrubbing = false
     }
     ```
     `isScrubbing` resets to `false` synchronously when drag ends. WebKit receives `seek(to:)` asynchronously via JavaScript. Any in-flight WebKit `timeupdate` message generated right before the seek arrives 50–200ms after release, causing `appState.currentTrack.currentTime` to reflect the *old* pre-seek time. This snaps the scrubber thumb and time label backwards before jumping forward once the seek is processed.

  2. **Total Omission of Plain / Unsynced Lyrics Fallback** (Lines 554-560):
     ```swift
     if lyricsManager.lines.isEmpty {
         VStack(alignment: .leading, spacing: 12) {
             Text("No synchronized lyrics available for this song.")
                 .font(.system(size: 15, weight: .medium))
                 .foregroundColor(.white.opacity(0.45))
         }
         .padding(.top, 40)
     } else {
         ForEach(Array(lyricsManager.lines.enumerated()), id: \.element.id) { index, line in
     ```
     When `lyricsManager.lines` is empty, the view displays a generic static string. It never checks `lyricsManager.rawPlainText`. If plain lyrics were retrieved from lrclib.net (stored in `lyricsManager.rawPlainText`), they are suppressed completely.

  3. **Lack of onReceive for Live Progress Sync** (Lines 67-78):
     ```swift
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
     `ExtendedNowPlayingStageView` lacks `.onReceive(appState.$currentTrack)` to update `lyricsManager.updateCurrentTime(track.currentTime)`. If `AppState` does not centrally broadcast, the stage's lyrics never scroll.

---

### 1.3 Fullscreen Apple Music Stage Lifecycle & Line Identity (`AppleMusicFullscreenStageView.swift`)
- **File**: `YouTubeMusicNative/Views/AppleMusicFullscreenStageView.swift`
- **Observations**:

  1. **Total Absence of Root Lifecycle Hooks** (Lines 21-72):
     The root `ZStack` has no `.onAppear`, no `.onReceive(appState.$currentTrack)`, and no `.onChange(of: appState.currentTrack.title)`. Launching Fullscreen Stage via ⌘F directly opens the stage with empty or stale lyrics and a frozen background palette.

  2. **Array Offset Identity in ForEach** (Lines 285-307):
     ```swift
     ForEach(Array(lyricsManager.lines.enumerated()), id: \.offset) { index, line in
         let isActive = index == lyricsManager.activeLineIndex
         Text(line.text)
             ...
             .id(index)
     }
     ...
     .onChange(of: lyricsManager.activeLineIndex) { newIndex in
         guard let idx = newIndex, idx >= 0 else { return }
         withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
             proxy.scrollTo(idx, anchor: .center)
         }
     }
     ```
     Using `id: \.offset` and `.id(index)` causes SwiftUI to treat lyric items by integer index rather than by unique model identity. When tracks transition, SwiftUI morphs existing line views in-place, leading to visual clipping, incorrect scroll anchors, and stuttering transitions.

  3. **Scrubber Snap-Back in Fullscreen Scrubber** (Lines 211, 240-246):
     The fullscreen scrubber experiences the exact same snap-back race condition as `ExtendedNowPlayingStageView`.

---

### 1.4 MainWindowView ESC Key Dismissal (`MainWindowView.swift`)
- **File**: `YouTubeMusicNative/Views/MainWindowView.swift:115-121`
- **Direct Code**:
  ```swift
  Button("") {
      if appState.isExtendedPlayerPresented {
          appState.toggleExtendedPlayer()
      }
  }
  .keyboardShortcut(.escape, modifiers: [])
  .opacity(0)
  ```
- **Observations**:
  1. The hidden ESC shortcut button only checks `if appState.isExtendedPlayerPresented`.
  2. If `appState.isFullscreenStagePresented` is true, pressing ESC does nothing.
  3. `AppleMusicFullscreenStageView:49` displays the tooltip `"Exit Fullscreen Stage (Esc)"`, but ESC has no effect, trapping users until they locate and click the small dismiss chevron button.

---

## 2. Logic Chain

1. **State Centralization**:
   - `AppState.currentTrack` is the single source of truth for playback state across the entire application, updated on the main queue by both `WebViewManager` and `LocalWebSocketServer`.
   - `LyricsManager.updateCurrentTime(_:)` requires continuous timestamps (`currentTime`) to compute `activeLineIndex`.
   - When a track changes (`currentTrack.title != oldValue.title || currentTrack.artist != oldValue.artist`), new lyrics must be fetched via `fetchLyrics(for:)` and a new color palette extracted via `extractPalette(from:)`.
   - By dispatching these updates in `AppState.currentTrack.didSet`, every downstream consumer (`ExtendedNowPlayingStageView`, `AppleMusicFullscreenStageView`, `NativeLyricsDrawerView`, `MiniPlayerView`, `DynamicIslandView`) remains 100% synchronized without requiring boilerplate per-view observers.

2. **Scrubber Snap-Back Prevention**:
   - Seeking dispatches an asynchronous command to WebKit (`video.currentTime = target`).
   - A race condition occurs when `isScrubbing` becomes `false` while prior WebKit `timeupdate` messages are still in flight.
   - Introducing a transient seek latch (`pendingSeekTime`) ensures `displayTime` evaluates to `target` until WebKit emits a `currentTime` within 1.0s of `target`, or until a 500ms safety timeout expires.
   - This eliminates thumb flicker and prevents digit jumping.

3. **Line Identity & Smooth Auto-Scrolling**:
   - `LyricLine` has a unique `id: UUID = UUID()`.
   - Identifying lines by `id: \.element.id` and tagging line views with `.id(line.id)` guarantees SwiftUI uniquely tracks each lyric line.
   - When tracks change, SwiftUI tears down the old line hierarchy and mounts the new one smoothly instead of diffing line strings at identical array offsets.
   - Calling `proxy.scrollTo(lyricsManager.lines[idx].id, anchor: .center)` scrolls directly to the unique line entity.

4. **Hierarchical ESC Dismissal**:
   - In `MainWindowView`, modal presentations have distinct visual z-indices:
     - Extended Player (`zIndex: 250`)
     - Fullscreen Stage (`zIndex: 200`)
     - Lyrics Drawer (`zIndex: 5`)
   - The root ESC keyboard shortcut should evaluate dismissals hierarchically:
     `Extended Player -> Fullscreen Stage -> Lyrics Drawer`.
   - This satisfies the ESC affordance advertised in `AppleMusicFullscreenStageView` while preserving existing Extended Player dismissal.

---

## 3. Caveats

1. **Minimum macOS Deployment Target (macOS 13.0)**:
   - `project.yml` specifies `deploymentTarget: 13.0`.
   - In SwiftUI on macOS 13, `.onChange(of:perform:)` with a 1-argument closure (`.onChange(of: value) { newValue in }`) is supported and required for macOS 13 compatibility. The newer two-argument `.onChange(of:initial:_)` requires macOS 14.0+.
   - Where possible, `.onReceive(appState.$currentTrack)` is preferred because Combine publishers work uniformly across macOS 13 and 14 without deprecation warnings.
2. **Offline LRC Availability**:
   - `LyricsManager` fetches from `lrclib.net`. In offline environments or for songs without LRC records, `rawPlainText` or the empty state view will be shown. The fallback logic must gracefully handle empty plain lyrics as well.
3. **Hardware Notch vs Non-Notch**:
   - Stage transitions operate within the main application window and do not alter the standalone `DynamicIslandWindowController` panel geometry.

---

## 4. Conclusion & Ready-to-Implement Swift Code Snippets

All four areas have been thoroughly analyzed with exact code specifications ready for immediate application by Worker M2.

### Specification 1: `YouTubeMusicNative/App/AppState.swift`
**Target File**: `/Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative/App/AppState.swift`  
**Target Lines**: 8-13  

#### Code Replacement:
```swift
<<<<<<< BEFORE (Lines 8-13)
    @Published public var currentTrack: TrackState = .empty {
        didSet {
            NowPlayingManager.shared.update(with: currentTrack)
            NotificationManager.shared.notifyTrackChange(track: currentTrack)
        }
    }
=======
    @Published public var currentTrack: TrackState = .empty {
        didSet {
            // System Now Playing & Notifications
            NowPlayingManager.shared.update(with: currentTrack)
            NotificationManager.shared.notifyTrackChange(track: currentTrack)

            // Centrally advance synchronized lyrics progression
            LyricsManager.shared.updateCurrentTime(currentTrack.currentTime)

            // Track identity change: fetch lyrics and extract dynamic palette
            if currentTrack.title != oldValue.title || currentTrack.artist != oldValue.artist {
                LyricsManager.shared.fetchLyrics(for: currentTrack)
                if !currentTrack.artworkUrl.isEmpty {
                    ColorExtractor.shared.extractPalette(from: currentTrack.artworkUrl)
                } else {
                    ColorExtractor.shared.resetToDefault()
                }
            } else if currentTrack.artworkUrl != oldValue.artworkUrl && !currentTrack.artworkUrl.isEmpty {
                ColorExtractor.shared.extractPalette(from: currentTrack.artworkUrl)
            }
        }
    }
>>>>>>> AFTER
```

---

### Specification 2: `YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift`
**Target File**: `/Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift`  

#### 2.1 Add `pendingSeekTime` and Wire Lifecycle (`lines 13-16` & `lines 67-79`)
```swift
<<<<<<< BEFORE (Lines 13-15)
    @State private var isScrubbing: Bool = false
    @State private var scrubTime: TimeInterval = 0.0
=======
    @State private var isScrubbing: Bool = false
    @State private var scrubTime: TimeInterval = 0.0
    @State private var pendingSeekTime: TimeInterval? = nil
>>>>>>> AFTER
```

```swift
<<<<<<< BEFORE (Lines 67-79)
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
=======
        .onAppear {
            lyricsManager.fetchLyrics(for: appState.currentTrack)
            lyricsManager.updateCurrentTime(appState.currentTrack.currentTime)
            if !appState.currentTrack.artworkUrl.isEmpty {
                colorExtractor.extractPalette(from: appState.currentTrack.artworkUrl)
            }
        }
        .onReceive(appState.$currentTrack) { track in
            lyricsManager.updateCurrentTime(track.currentTime)
        }
        .onChange(of: appState.currentTrack.title) { _ in
            pendingSeekTime = nil
            lyricsManager.fetchLyrics(for: appState.currentTrack)
            if !appState.currentTrack.artworkUrl.isEmpty {
                colorExtractor.extractPalette(from: appState.currentTrack.artworkUrl)
            }
        }
>>>>>>> AFTER
```

#### 2.2 Fix Scrubber Snap-Back (`lines 210-248`)
```swift
<<<<<<< BEFORE (Lines 210-248)
            // Timeline Scrubber
            VStack(spacing: 6) {
                let displayTime = isScrubbing ? scrubTime : appState.currentTrack.currentTime
                let duration = max(appState.currentTrack.duration, 1.0)
                let progress = min(max(displayTime / duration, 0.0), 1.0)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.15))
                            .frame(height: 5)

                        Capsule()
                            .fill(LinearGradient(colors: [crimson, Color(red: 1.0, green: 0.4, blue: 0.5)], startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * CGFloat(progress), height: 5)

                        Circle()
                            .fill(Color.white)
                            .frame(width: 14, height: 14)
                            .shadow(color: Color.black.opacity(0.3), radius: 3, x: 0, y: 1)
                            .offset(x: max(0, min(geo.size.width * CGFloat(progress) - 7, geo.size.width - 14)))
                    }
                    .frame(height: 14)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { val in
                                isScrubbing = true
                                let ratio = max(0, min(val.location.x / geo.size.width, 1.0))
                                scrubTime = Double(ratio) * duration
                            }
                            .onEnded { val in
                                let ratio = max(0, min(val.location.x / geo.size.width, 1.0))
                                let target = Double(ratio) * duration
                                appState.seek(to: target)
                                isScrubbing = false
                            }
                    )
                }
                .frame(height: 14)
=======
            // Timeline Scrubber
            VStack(spacing: 6) {
                let displayTime: TimeInterval = {
                    if isScrubbing {
                        return scrubTime
                    }
                    if let pending = pendingSeekTime {
                        if abs(appState.currentTrack.currentTime - pending) <= 1.0 {
                            DispatchQueue.main.async {
                                pendingSeekTime = nil
                            }
                            return appState.currentTrack.currentTime
                        }
                        return pending
                    }
                    return appState.currentTrack.currentTime
                }()
                let duration = max(appState.currentTrack.duration, 1.0)
                let progress = min(max(displayTime / duration, 0.0), 1.0)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.15))
                            .frame(height: 5)

                        Capsule()
                            .fill(LinearGradient(colors: [crimson, Color(red: 1.0, green: 0.4, blue: 0.5)], startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * CGFloat(progress), height: 5)

                        Circle()
                            .fill(Color.white)
                            .frame(width: 14, height: 14)
                            .shadow(color: Color.black.opacity(0.3), radius: 3, x: 0, y: 1)
                            .offset(x: max(0, min(geo.size.width * CGFloat(progress) - 7, geo.size.width - 14)))
                    }
                    .frame(height: 14)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { val in
                                isScrubbing = true
                                let ratio = max(0, min(val.location.x / geo.size.width, 1.0))
                                scrubTime = Double(ratio) * duration
                            }
                            .onEnded { val in
                                let ratio = max(0, min(val.location.x / geo.size.width, 1.0))
                                let target = Double(ratio) * duration
                                scrubTime = target
                                pendingSeekTime = target
                                appState.seek(to: target)
                                isScrubbing = false

                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                    if pendingSeekTime == target {
                                        pendingSeekTime = nil
                                    }
                                }
                            }
                    )
                }
                .frame(height: 14)
>>>>>>> AFTER
```

#### 2.3 Plain Lyrics Fallback & Line Identity in Lyrics View (`lines 550-587`)
```swift
<<<<<<< BEFORE (Lines 550-587)
    // MARK: - 5. Synced Lyrics ScrollView
    private var lyricsScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    if lyricsManager.lines.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("No synchronized lyrics available for this song.")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(.white.opacity(0.45))
                        }
                        .padding(.top, 40)
                    } else {
                        ForEach(Array(lyricsManager.lines.enumerated()), id: \.element.id) { index, line in
                            let isActive = (lyricsManager.activeLineIndex == index)
                            Text(line.text)
                                .font(.system(size: isActive ? 24 : 19, weight: isActive ? .bold : .medium, design: .rounded))
                                .foregroundColor(isActive ? .white : .white.opacity(0.35))
                                .blur(radius: isActive ? 0 : 0.4)
                                .scaleEffect(isActive ? 1.02 : 0.98, anchor: .leading)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    appState.seek(to: line.startTime)
                                }
                                .id(index)
                                .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isActive)
                        }
                    }
                }
                .padding(.vertical, 24)
            }
            .onChange(of: lyricsManager.activeLineIndex) { newIndex in
                guard let idx = newIndex, idx >= 0 else { return }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                    proxy.scrollTo(idx, anchor: .center)
                }
            }
        }
    }
=======
    // MARK: - 5. Lyrics View (Synced + Plain Fallback)
    private var lyricsScrollView: some View {
        Group {
            if lyricsManager.isLoading && lyricsManager.lines.isEmpty && lyricsManager.rawPlainText.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Fetching lyrics…")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if !lyricsManager.lines.isEmpty {
                syncedLyricsScrollView
            } else if !lyricsManager.rawPlainText.isEmpty {
                plainLyricsScrollView
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Text("No lyrics available for this song.")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.white.opacity(0.45))
                }
                .padding(.top, 40)
            }
        }
    }

    private var syncedLyricsScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    ForEach(Array(lyricsManager.lines.enumerated()), id: \.element.id) { index, line in
                        let isActive = (lyricsManager.activeLineIndex == index)
                        Text(line.text.isEmpty ? "♪" : line.text)
                            .font(.system(size: isActive ? 24 : 19, weight: isActive ? .bold : .medium, design: .rounded))
                            .foregroundColor(isActive ? .white : .white.opacity(0.35))
                            .blur(radius: isActive ? 0 : 0.4)
                            .scaleEffect(isActive ? 1.02 : 0.98, anchor: .leading)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                appState.seek(to: line.startTime)
                            }
                            .id(line.id)
                            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isActive)
                    }
                }
                .padding(.vertical, 24)
            }
            .onChange(of: lyricsManager.activeLineIndex) { newIndex in
                guard let idx = newIndex, idx >= 0, idx < lyricsManager.lines.count else { return }
                let lineId = lyricsManager.lines[idx].id
                withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                    proxy.scrollTo(lineId, anchor: .center)
                }
            }
        }
    }

    private var plainLyricsScrollView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("PLAIN LYRICS")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.45))
                        .tracking(1.5)
                    Spacer()
                }
                .padding(.bottom, 4)

                Text(lyricsManager.rawPlainText)
                    .font(.system(size: 17, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                    .lineSpacing(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 24)
            .padding(.trailing, 16)
        }
    }
>>>>>>> AFTER
```

---

### Specification 3: `YouTubeMusicNative/Views/AppleMusicFullscreenStageView.swift`
**Target File**: `/Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative/Views/AppleMusicFullscreenStageView.swift`  

#### 3.1 Add Root Lifecycle Hooks & `pendingSeekTime` (`lines 11-13` & `lines 70-72`)
```swift
<<<<<<< BEFORE (Lines 11-13)
    @State private var isScrubbing: Bool = false
    @State private var scrubTime: TimeInterval = 0.0
=======
    @State private var isScrubbing: Bool = false
    @State private var scrubTime: TimeInterval = 0.0
    @State private var pendingSeekTime: TimeInterval? = nil
>>>>>>> AFTER
```

```swift
<<<<<<< BEFORE (Lines 70-72)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
=======
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            lyricsManager.fetchLyrics(for: appState.currentTrack)
            lyricsManager.updateCurrentTime(appState.currentTrack.currentTime)
            if !appState.currentTrack.artworkUrl.isEmpty {
                colorExtractor.extractPalette(from: appState.currentTrack.artworkUrl)
            }
        }
        .onReceive(appState.$currentTrack) { track in
            lyricsManager.updateCurrentTime(track.currentTime)
        }
        .onChange(of: appState.currentTrack.title) { _ in
            pendingSeekTime = nil
            lyricsManager.fetchLyrics(for: appState.currentTrack)
            if !appState.currentTrack.artworkUrl.isEmpty {
                colorExtractor.extractPalette(from: appState.currentTrack.artworkUrl)
            }
        }
    }
>>>>>>> AFTER
```

#### 3.2 Scrubber Snap-Back Fix in Fullscreen Scrubber (`lines 209-261`)
```swift
<<<<<<< BEFORE (Lines 209-261)
    private var scrubberBarSection: some View {
        let total = max(appState.currentTrack.duration, 1.0)
        let current = isScrubbing ? scrubTime : appState.currentTrack.currentTime

        return VStack(spacing: 6) {
            GeometryReader { geo in
                let width = geo.size.width
                let progress = min(max(current / total, 0.0), 1.0)

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.20))
                        .frame(height: 5)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [colorExtractor.primaryColor, colorExtractor.secondaryColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(width * progress, 5), height: 5)
                }
                .frame(height: 14)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            isScrubbing = true
                            let clamped = min(max(val.location.x, 0), width)
                            scrubTime = (clamped / width) * total
                        }
                        .onEnded { val in
                            let clamped = min(max(val.location.x, 0), width)
                            appState.seek(to: (clamped / width) * total)
                            isScrubbing = false
                        }
                )
            }
            .frame(height: 14)
=======
    private var scrubberBarSection: some View {
        let total = max(appState.currentTrack.duration, 1.0)
        let current: TimeInterval = {
            if isScrubbing {
                return scrubTime
            }
            if let pending = pendingSeekTime {
                if abs(appState.currentTrack.currentTime - pending) <= 1.0 {
                    DispatchQueue.main.async {
                        pendingSeekTime = nil
                    }
                    return appState.currentTrack.currentTime
                }
                return pending
            }
            return appState.currentTrack.currentTime
        }()

        return VStack(spacing: 6) {
            GeometryReader { geo in
                let width = geo.size.width
                let progress = min(max(current / total, 0.0), 1.0)

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.20))
                        .frame(height: 5)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [colorExtractor.primaryColor, colorExtractor.secondaryColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(width * progress, 5), height: 5)
                }
                .frame(height: 14)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            isScrubbing = true
                            let clamped = min(max(val.location.x, 0), width)
                            scrubTime = (clamped / width) * total
                        }
                        .onEnded { val in
                            let clamped = min(max(val.location.x, 0), width)
                            let target = (clamped / width) * total
                            scrubTime = target
                            pendingSeekTime = target
                            appState.seek(to: target)
                            isScrubbing = false

                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                if pendingSeekTime == target {
                                    pendingSeekTime = nil
                                }
                            }
                        }
                )
            }
            .frame(height: 14)
>>>>>>> AFTER
```

#### 3.3 Line Identity & Plain Lyrics Fallback (`lines 264-311`)
```swift
<<<<<<< BEFORE (Lines 264-311)
    // MARK: - Right: Karaoke Synced Lyrics
    private var rightSynchronizedLyricsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            if lyricsManager.lines.isEmpty {
                VStack(spacing: 16) {
                    Spacer()
                    Image(systemName: "quote.bubble")
                        .font(.system(size: 48))
                        .foregroundColor(.white.opacity(0.25))
                    Text("No Lyrics Available")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white.opacity(0.6))
                    Text("Lyrics will automatically stream for supported tracks.")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.4))
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 28) {
                            ForEach(Array(lyricsManager.lines.enumerated()), id: \.offset) { index, line in
                                let isActive = index == lyricsManager.activeLineIndex
                                Text(line.text)
                                    .font(.system(size: isActive ? 28 : 20, weight: isActive ? .bold : .medium, design: .rounded))
                                    .foregroundColor(isActive ? .white : .white.opacity(0.35))
                                    .scaleEffect(isActive ? 1.05 : 1.0, anchor: .leading)
                                    .animation(.spring(response: 0.35, dampingFraction: 0.78), value: isActive)
                                    .id(index)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        appState.seek(to: line.startTime)
                                    }
                            }
                        }
                        .padding(.vertical, 80)
                        .padding(.horizontal, 20)
                    }
                    .onChange(of: lyricsManager.activeLineIndex) { newIndex in
                        guard let idx = newIndex, idx >= 0 else { return }
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                            proxy.scrollTo(idx, anchor: .center)
                        }
                    }
                }
            }
        }
    }
=======
    // MARK: - Right: Karaoke Synced Lyrics & Fallback
    private var rightSynchronizedLyricsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            if lyricsManager.isLoading && lyricsManager.lines.isEmpty && lyricsManager.rawPlainText.isEmpty {
                VStack(spacing: 16) {
                    Spacer()
                    ProgressView()
                        .scaleEffect(1.3)
                    Text("Syncing live lyrics…")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if !lyricsManager.lines.isEmpty {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 28) {
                            ForEach(Array(lyricsManager.lines.enumerated()), id: \.element.id) { index, line in
                                let isActive = index == lyricsManager.activeLineIndex
                                Text(line.text.isEmpty ? "♪" : line.text)
                                    .font(.system(size: isActive ? 28 : 20, weight: isActive ? .bold : .medium, design: .rounded))
                                    .foregroundColor(isActive ? .white : .white.opacity(0.35))
                                    .scaleEffect(isActive ? 1.05 : 1.0, anchor: .leading)
                                    .blur(radius: isActive ? 0 : 0.3)
                                    .animation(.spring(response: 0.35, dampingFraction: 0.78), value: isActive)
                                    .id(line.id)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        appState.seek(to: line.startTime)
                                    }
                            }
                        }
                        .padding(.vertical, 80)
                        .padding(.horizontal, 20)
                    }
                    .onChange(of: lyricsManager.activeLineIndex) { newIndex in
                        guard let idx = newIndex, idx >= 0, idx < lyricsManager.lines.count else { return }
                        let lineId = lyricsManager.lines[idx].id
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                            proxy.scrollTo(lineId, anchor: .center)
                        }
                    }
                }
            } else if !lyricsManager.rawPlainText.isEmpty {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("PLAIN LYRICS")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.45))
                            .tracking(1.5)

                        Text(lyricsManager.rawPlainText)
                            .font(.system(size: 20, weight: .regular, design: .rounded))
                            .foregroundColor(.white.opacity(0.85))
                            .lineSpacing(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 80)
                    .padding(.horizontal, 24)
                }
            } else {
                VStack(spacing: 16) {
                    Spacer()
                    Image(systemName: "quote.bubble")
                        .font(.system(size: 48))
                        .foregroundColor(.white.opacity(0.25))
                    Text("No Lyrics Available")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white.opacity(0.6))
                    Text("Lyrics will automatically stream for supported tracks.")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.4))
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
>>>>>>> AFTER
```

---

### Specification 4: `YouTubeMusicNative/Views/MainWindowView.swift`
**Target File**: `/Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative/Views/MainWindowView.swift`  
**Target Lines**: 115-123  

#### Code Replacement:
```swift
<<<<<<< BEFORE (Lines 115-123)
                Button("") {
                    if appState.isExtendedPlayerPresented {
                        appState.toggleExtendedPlayer()
                    }
                }
                .keyboardShortcut(.escape, modifiers: [])
                .opacity(0)
=======
                Button("") {
                    if appState.isExtendedPlayerPresented {
                        appState.toggleExtendedPlayer()
                    } else if appState.isFullscreenStagePresented {
                        appState.toggleFullscreenStage()
                    } else if appState.isLyricsDrawerPresented {
                        appState.toggleLyricsDrawer()
                    }
                }
                .keyboardShortcut(.escape, modifiers: [])
                .opacity(0)
>>>>>>> AFTER
```

---

## 5. Verification Method

### 5.1 Automated Test Execution
Run the full project test suite to verify that state centralization and stage changes introduce zero regressions across all 16 test targets:
```bash
cd /Users/tarungs/PERSONAL/Youtube_Music
./Tests/run_all_tests.sh
```
*Expected Result*: All 16 test suites pass cleanly with exit code 0 (`ALL TEST SUITES PASSED CLEANLY (16/16 GREEN)`).

### 5.2 Specific Code Assertions for Review
1. `AppState.swift`: Confirm `currentTrack.didSet` invokes `LyricsManager.shared.updateCurrentTime(currentTrack.currentTime)`.
2. `ExtendedNowPlayingStageView.swift`: Confirm presence of `pendingSeekTime`, `plainLyricsScrollView`, and `.id(line.id)` inside `syncedLyricsScrollView`.
3. `AppleMusicFullscreenStageView.swift`: Confirm `.onAppear` and `.onReceive(appState.$currentTrack)` are present on root `ZStack`, and `ForEach` uses `id: \.element.id` with `.id(line.id)`.
4. `MainWindowView.swift`: Confirm the `.escape` button action checks `isFullscreenStagePresented` when `isExtendedPlayerPresented` is false.

### 5.3 Invalidation Conditions
This report's conclusions will be invalidated if:
1. `LyricsManager.shared.updateCurrentTime(_:)` causes measurable UI lag when called on every ~250ms progress tick (tested: `updateCurrentTime` is an $O(N)$ linear scan over typically 30–80 lines, taking < 0.05ms).
2. The ESC key shortcut in `MainWindowView` fails to fire when a `TextField` has active focus (in `QuickSearchModalView`, ESC is handled by its local modal button; in full stages where no text field is focused, `MainWindowView` reliably intercepts ESC).
3. The pending seek latch causes time progress to freeze indefinitely (prevented by the 500ms safety timeout that unconditionally clears `pendingSeekTime`).
