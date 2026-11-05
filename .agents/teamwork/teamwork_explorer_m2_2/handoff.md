# Technical Implementation Report: Quick Search Navigation, Layout Insets & Mini Player Polish

**Author**: `teamwork_explorer_m2_2`  
**Working Directory**: `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m2_2/`  
**Target Milestone**: Milestone 2 (M2)  
**Date**: 2026-11-04  
**Handoff Type**: Hard (Task Complete)  

---

## 1. Observation

Direct empirical observations across the target files, line numbers, test suites, and compiler verification:

### 1.1 Raycast Quick Search Keyboard Arrow Navigation (`QuickSearchModalView.swift`)
- **File**: `YouTubeMusicNative/QuickSearch/QuickSearchModalView.swift:23-26, 113-124, 362-391, 519-533`
- **Current Code**:
  - `TextField` (lines 113-124):
    ```swift
    TextField("Search songs, artists, playlists… (↩ to play)", text: $queryText)
        .textFieldStyle(.plain)
        .font(.system(size: 16, weight: .medium))
        .foregroundColor(.primary)
        .focused($isFieldFocused)
        .onChange(of: queryText) { newQuery in
            handleQueryChange(newQuery)
        }
        .onSubmit {
            commitSearch()
        }
    ```
  - `footerBarView` (lines 466-473): Displays `↑↓ Navigate` (`Image(systemName: "arrow.up.and.down")`), indicating to the user that arrow navigation is supported.
  - `selectedIndex` (line 25): Initialized to `0` and reset to `0` in `handleQueryChange` (line 506).
  - In `suggestionsListView` (lines 366-385), `resultRow` checks `isSelected: selectedIndex == 0` for the raw query row and `isSelected: selectedIndex == rowIdx` for suggestions.
  - In `commitSearch()` (lines 519-533):
    ```swift
    let targetQuery: String
    if selectedIndex > 0 && selectedIndex - 1 < suggestions.count {
        targetQuery = suggestions[selectedIndex - 1]
    } else {
        targetQuery = trimmed
    }
    searchManager.addRecentSearch(targetQuery)
    appState.searchAndPlay(query: targetQuery)
    appState.hideQuickSearch()
    ```
- **The Defect**:
  There are zero arrow key event listeners or handlers attached to `QuickSearchModalView` or `TextField`. When the text field has keyboard focus, pressing `↓` (Down Arrow) or `↑` (Up Arrow) simply repositions the text insertion cursor to the end or beginning of the `TextField` string. `selectedIndex` remains stuck at `0`. The user cannot navigate through suggestions using the keyboard.
- **Compiler Compatibility Finding**:
  In `project.yml`, the application deployment target is configured as `macOS 13.0` (`MACOSX_DEPLOYMENT_TARGET: "13.0"`).
  Compiling `.onKeyPress(.downArrow)` without `#available(macOS 14.0, *)` with `swiftc -target arm64-apple-macos13.0` fails with:
  `error: 'onKeyPress(_:action:)' is only available in macOS 14.0 or newer`.
  An `NSEvent.addLocalMonitorForEvents(matching: .keyDown)` monitor provides universal compatibility (macOS 10.6+) and intercepts key codes `125` (Down Arrow), `126` (Up Arrow), and `36`/`76` (Return/Enter) before `NSTextField` cursor handlers consume them.

---

### 1.2 Sidebar Bottom Clearance Inset (`NativeSidebarView.swift` & `MainWindowView.swift`)
- **File**: `YouTubeMusicNative/Views/MainWindowView.swift:27-59`, `YouTubeMusicNative/Views/NativeSidebarView.swift:120-158`
- **Current Code**:
  - `MainWindowView.swift:27-59`:
    ```swift
    // Layer 1: Native Apple Music Split Layout
    HStack(spacing: 0) {
        NativeSidebarView(appState: appState)
            .frame(width: 210)
            .zIndex(2)
        ...
    }
    // Layer 2: Apple Music Liquid Glass Bottom Player Bar
    VStack {
        Spacer()
        AppleMusicPlayerBarView(appState: appState)
    }
    .zIndex(10)
    ```
  - `NativeSidebarView.swift:120-158`:
    ```swift
    VStack(spacing: 8) {
        Divider()
            .background(Color.white.opacity(0.08))
        HStack {
            Button(action: { MiniPlayerWindowController.shared.toggle() }) { ... }
            Spacer()
            Button(action: { DynamicIslandWindowController.shared.toggle() }) { ... }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 14)
    }
    ```
- **The Defect**:
  `AppleMusicPlayerBarView` spans the entire window width with height `72pt` at `.zIndex(10)`. The `NativeSidebarView` footer has only `14pt` bottom padding. Consequently, the bottom `58pt` of `NativeSidebarView` is directly occluded by the floating glass player bar. The "Mini Player" (`pip`) and "Island" (`circle.fill`) buttons are trapped underneath the player bar's album artwork and metadata section, making them invisible and unclickable.
- **Reference Comparison**:
  In `NativeCatalogView.swift:30-33`, the content canvas already includes a dedicated bottom clearance spacer:
  ```swift
  // Space for floating player bar
  Spacer()
      .frame(height: 90)
  ```
  `NativeSidebarView` was simply missing this clearance.

---

### 1.3 Native Lyrics Drawer Bottom Clearance Inset (`NativeLyricsDrawerView.swift`)
- **File**: `YouTubeMusicNative/Views/NativeLyricsDrawerView.swift:63-93`
- **Current Code**:
  ```swift
  ScrollView(.vertical, showsIndicators: false) {
      VStack(alignment: .leading, spacing: 20) {
          ForEach(Array(lyricsManager.lines.enumerated()), id: \.offset) { index, line in
              ...
          }
      }
      .padding(.horizontal, 22)
      .padding(.vertical, 24)
  }
  ```
- **The Defect**:
  `NativeLyricsDrawerView` has height `maxHeight: .infinity` and `.zIndex(5)`, while `AppleMusicPlayerBarView` has `.zIndex(10)` and height `72pt`. With only `.padding(.vertical, 24)` at the bottom of the lyrics scroll view, the lower `48pt` of lyric lines are occluded by the player bar when scrolled to the end of a track.
- **Test Constraint**:
  In `Tests/EmpiricalTests/Milestone11AppleMusicStageAndAuthTests.swift:98`:
  ```swift
  assert(hostingView.frame.width == 340, "NativeLyricsDrawerView width conforms to 340pt specification")
  ```
  The view frame width of `340pt` is explicitly asserted by test suites and must remain exactly `340pt`.

---

### 1.4 Mini Player Lyrics Integration (`MiniPlayerView.swift` & `LyricsStageView.swift`)
- **File**: `YouTubeMusicNative/MiniPlayer/MiniPlayerView.swift:31-38`, `YouTubeMusicNative/Views/LyricsStageView.swift:45-88`
- **Current Code**:
  - `MiniPlayerView.swift:35-37`:
    ```swift
    LyricsStageView(appState: appState)
        .frame(height: 220)
        .transition(.opacity)
    ```
  - `LyricsStageView.swift:45-88`:
    ```swift
    VStack(alignment: .leading, spacing: 22) {
        // Header padding so first lyrics can center
        Spacer()
            .frame(height: 120)

        ForEach(...) { ... }

        // Bottom padding so last lyrics can center
        Spacer()
            .frame(height: 180)
    }
    .padding(.horizontal, 48)
    ```
- **The Defect**:
  `LyricsStageView` was designed for large desktop/fullscreen stages and contains a `120pt` top spacer and a `180pt` bottom spacer, totaling **300pt** of empty vertical space.
  When hosted inside `MiniPlayerView`'s `220pt` drawer (`.frame(height: 220)`), the `300pt` spacer overhead completely crowds out the visible text area. Only a tiny slice of lyrics is visible, and lines use large 24pt/18pt fonts designed for a 1200pt monitor.
- **Architectural Comparison**:
  Embedding `NativeLyricsDrawerView` inside `MiniPlayerView` would cause a width clash because `MiniPlayerView` is `330pt` wide while `NativeLyricsDrawerView` is locked to `340pt` by test assertion (`Milestone11AppleMusicStageAndAuthTests.swift:98`), and `NativeLyricsDrawerView` lacks plain lyrics fallback (`rawPlainText`).
  In contrast, adding a `compact: Bool = false` mode to `LyricsStageView` completely removes the `300pt` spacers, scales typography down to `15pt`/`13pt`, preserves plain lyrics fallback, and retains 100% test compatibility with `LyricsStageView(appState: state)` in Milestone 6 tests.

---

### 1.5 Mini Player Window Close Traffic Light Polish (`MiniPlayerWindowController.swift`)
- **File**: `YouTubeMusicNative/MiniPlayer/MiniPlayerWindowController.swift:10-30`
- **Current Code**:
  ```swift
  let window = NSWindow(
      contentRect: NSRect(x: 200, y: 200, width: 330, height: 110),
      styleMask: [.titled, .closable, .fullSizeContentView],
      backing: .buffered,
      defer: false
  )
  window.level = .floating
  window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
  window.titlebarAppearsTransparent = true
  window.titleVisibility = .hidden
  window.isMovableByWindowBackground = true
  ```
- **The Defect**:
  Because `styleMask` includes `.closable`, `.titled`, and `.fullSizeContentView`, AppKit automatically creates and renders `window.standardWindowButton(.closeButton)` in the top-left coordinate space `(x: 14, y: 94)`.
  In `MiniPlayerView.swift:59`, the 76x76pt `ArtworkImageView` is positioned at the top left (`padding(.horizontal, 12)`).
  The red close traffic light draws directly over the top-left corner of the album artwork thumbnail, creating an unsightly visual clash.
- **Resolution**:
  Hiding the standard close button:
  ```swift
  window.standardWindowButton(.closeButton)?.isHidden = true
  window.standardWindowButton(.miniaturizeButton)?.isHidden = true
  window.standardWindowButton(.zoomButton)?.isHidden = true
  ```
  removes the floating traffic light while preserving window close mechanics (`windowShouldClose` and `⌘W`).

---

## 2. Logic Chain

```
Observation 1: QuickSearchModalView footer advertises "↑↓ Navigate", but TextField has no arrow key handling.
  ├── Observation: project.yml defines MACOSX_DEPLOYMENT_TARGET: "13.0".
  ├── Test: Direct .onKeyPress without availability check fails swiftc under macOS 13 target.
  ├── Solution: AppKit NSEvent.addLocalMonitorForEvents(matching: .keyDown) intercepts key codes 125, 126, 36, 76.
  ├── Enhancement: Intercepting before first responder prevents cursor repositioning in TextField.
  └── Conclusion: Arrow keys cleanly update selectedIndex and ScrollViewReader smoothly scrolls to active suggestion.

Observation 2: NativeSidebarView footer has .padding(.bottom, 14), while AppleMusicPlayerBarView is 72pt high at zIndex 10.
  ├── Inference: The bottom 58pt of the sidebar is occluded by the floating player bar.
  ├── Deduction: "Mini Player" and "Island" footer buttons are trapped behind player bar artwork/metadata.
  └── Conclusion: Changing footer padding to .padding(.bottom, 76) places buttons 4pt above player bar, fully visible and interactive.

Observation 3: NativeLyricsDrawerView scrollable lyrics has .padding(.vertical, 24) in full-height window overlay.
  ├── Inference: The bottom 48pt of lyrics text is hidden behind AppleMusicPlayerBarView.
  ├── Constraint: Milestone 11 empirical test asserts hostingView.frame.width == 340.
  └── Conclusion: Applying .padding(.bottom, 80) inside the ScrollView ensures bottom lines are completely legible without altering view width.

Observation 4: LyricsStageView has 120pt top and 180pt bottom spacers (300pt total) inside a 220pt drawer.
  ├── Inference: Spacers crowd out the visible text area; only 1 oversized line is visible.
  ├── Constraint: NativeLyricsDrawerView has 340pt fixed width and no plain lyrics support.
  ├── Solution: Add compact: Bool = false parameter to LyricsStageView.
  ├── Deduction: When compact == true, suppress 300pt spacers, tighten spacing to 12pt, and scale fonts to 15pt/13pt.
  └── Conclusion: MiniPlayerView renders complete synchronized or plain lyrics within 220pt with zero test breakage.

Observation 5: MiniPlayerWindowController includes .closable styleMask with fullSizeContentView.
  ├── Inference: AppKit automatically renders standard red close button at top-left.
  ├── Observation: ArtworkImageView (76x76pt) sits at top-left.
  └── Conclusion: Setting window.standardWindowButton(.closeButton)?.isHidden = true eliminates visual overlap.
```

---

## 3. Caveats

1. **`NSEvent.addLocalMonitorForEvents` Memory Lifecycle**:
   The local monitor must be installed in `.onAppear` and removed in `.onDisappear` using `NSEvent.removeMonitor(_:)` to prevent retain cycles or memory leaks.
2. **macOS 14 Availability & Deprecations**:
   When using `.onChange(of: selectedIndex)` in `QuickSearchModalView`, retain the single-parameter syntax `onChange(of: selectedIndex) { newIndex in ... }` to comply with the project's `macOS 13.0` deployment target. Using the 2-parameter macOS 14 closure syntax triggers `'onChange(of:initial:_:)' is only available in macOS 14.0 or newer`.
3. **Fixed Width Constraint on `NativeLyricsDrawerView`**:
   `NativeLyricsDrawerView` must keep its outer `.frame(width: 340)` because `Milestone11AppleMusicStageAndAuthTests.swift:98` strictly tests `hostingView.frame.width == 340`.

---

## 4. Conclusion & Ready-to-Implement Swift Code Snippets

All 5 assigned tasks have been verified against the codebase, compiler constraints, and test suites. Below are the precise, ready-to-implement code modifications for Worker M2.

---

### 4.1 `YouTubeMusicNative/QuickSearch/QuickSearchModalView.swift`

#### Step 1: Add `@State private var keyMonitor: Any? = nil`
Around line 26:
```swift
    @State private var queryText: String = ""
    @State private var suggestions: [String] = []
    @State private var selectedIndex: Int = 0
    @FocusState private var isFieldFocused: Bool
    @State private var keyMonitor: Any? = nil
```

#### Step 2: Attach `.onAppear` / `.onDisappear` lifecycle hooks for key monitoring
Around lines 99-104:
```swift
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                isFieldFocused = true
            }
            installKeyMonitor()
        }
        .onDisappear {
            removeKeyMonitor()
        }
```

#### Step 3: Implement `installKeyMonitor` and `removeKeyMonitor`
Add to `QuickSearchModalView`:
```swift
    // MARK: - Keyboard Navigation
    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard appState.isQuickSearchPresented else { return event }

            let trimmed = queryText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return event }

            let totalItems = 1 + suggestions.count
            guard totalItems > 0 else { return event }

            switch event.keyCode {
            case 125: // Down Arrow
                selectedIndex = min(selectedIndex + 1, totalItems - 1)
                return nil // Handled: suppress TextField cursor repositioning
            case 126: // Up Arrow
                selectedIndex = max(selectedIndex - 1, 0)
                return nil // Handled: suppress TextField cursor repositioning
            case 36, 76: // Return / Keypad Enter
                commitSearch()
                return nil // Handled: play selected suggestion
            default:
                return event
            }
        }
    }

    private func removeKeyMonitor() {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
    }
```

#### Step 4: Wrap `suggestionsListView` in `ScrollViewReader` with auto-scroll
Replace lines 362-391:
```swift
    // MARK: - Suggestions List
    private var suggestionsListView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 4) {
                    // Top result play row
                    resultRow(
                        title: queryText,
                        subtitle: "Play top match on YouTube Music",
                        icon: "play.circle.fill",
                        query: queryText,
                        isSelected: selectedIndex == 0,
                        index: 0
                    )
                    .id(0)

                    ForEach(Array(suggestions.enumerated()), id: \.offset) { index, item in
                        let rowIdx = index + 1
                        resultRow(
                            title: item,
                            subtitle: "Search & Play",
                            icon: "music.note",
                            query: item,
                            isSelected: selectedIndex == rowIdx,
                            index: rowIdx
                        )
                        .id(rowIdx)
                    }
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 10)
            }
            .frame(maxHeight: 280)
            .onChange(of: selectedIndex) { newIndex in
                withAnimation(.easeInOut(duration: 0.15)) {
                    proxy.scrollTo(newIndex, anchor: .center)
                }
            }
        }
    }
```

---

### 4.2 `YouTubeMusicNative/Views/NativeSidebarView.swift`

#### Modify Footer Bottom Padding
In lines 120-158, change `.padding(.bottom, 14)` to `.padding(.bottom, 76)`:
```swift
            // Footer: Mode Switcher & Mini Player indicator
            VStack(spacing: 8) {
                Divider()
                    .background(Color.white.opacity(0.08))

                HStack {
                    Button(action: {
                        MiniPlayerWindowController.shared.toggle()
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "pip")
                                .font(.system(size: 12))
                            Text("Mini Player")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(.white.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                    .help("Toggle Mini Player (⌥⌘M)")

                    Spacer()

                    Button(action: {
                        DynamicIslandWindowController.shared.toggle()
                    }) {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color(red: 1.0, green: 0.16, blue: 0.28))
                                .frame(width: 6, height: 6)
                            Text("Island")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(.white.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                    .help("Toggle Dynamic Island (⌥⌘I)")
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 76) // Clearance inset for floating AppleMusicPlayerBarView (height 72pt)
            }
```

---

### 4.3 `YouTubeMusicNative/Views/NativeLyricsDrawerView.swift`

#### Modify Lyrics Scroll and Empty State Clearance
In lines 63-84, update the padding to give clearance above the `72pt` player bar:
```swift
            // Lyrics ScrollView
            if lyricsManager.lines.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    Image(systemName: "music.mic")
                        .font(.system(size: 32))
                        .foregroundColor(.white.opacity(0.3))
                    Text("No Synchronized Lyrics")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    Text("Lyrics will appear automatically when playing supported songs.")
                        .font(.system(size: 11.5))
                        .foregroundColor(.white.opacity(0.4))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    Spacer()
                }
                .padding(.bottom, 76)
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 20) {
                            ForEach(Array(lyricsManager.lines.enumerated()), id: \.offset) { index, line in
                                let isActive = index == lyricsManager.activeLineIndex
                                Text(line.text)
                                    .font(.system(size: isActive ? 18 : 15, weight: isActive ? .bold : .medium, design: .rounded))
                                    .foregroundColor(isActive ? .white : .white.opacity(0.40))
                                    .scaleEffect(isActive ? 1.04 : 1.0, anchor: .leading)
                                    .animation(.spring(response: 0.35, dampingFraction: 0.78), value: isActive)
                                    .id(index)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        appState.seek(to: line.startTime)
                                    }
                            }
                        }
                        .padding(.horizontal, 22)
                        .padding(.top, 24)
                        .padding(.bottom, 80) // Clearance inset for floating AppleMusicPlayerBarView (height 72pt)
                    }
                    .onChange(of: lyricsManager.activeLineIndex) { newIndex in
                        guard let idx = newIndex, idx >= 0 else { return }
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                            proxy.scrollTo(idx, anchor: .center)
                        }
                    }
                }
            }
```

---

### 4.4 `YouTubeMusicNative/Views/LyricsStageView.swift` & `MiniPlayerView.swift`

#### Step 1: Add `compact: Bool` to `LyricsStageView.swift`
In `YouTubeMusicNative/Views/LyricsStageView.swift:4-17`:
```swift
public struct LyricsStageView: View {
    @ObservedObject var appState: AppState
    @ObservedObject private var lyricsManager = LyricsManager.shared
    public var compact: Bool = false

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)
    private let crimsonGradient = LinearGradient(
        colors: [Color(red: 1.0, green: 0.24, blue: 0.34), Color(red: 0.88, green: 0.05, blue: 0.18)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public init(appState: AppState = .shared, compact: Bool = false) {
        self.appState = appState
        self.compact = compact
    }
```

In `syncedLyricsScrollView` (lines 42-97):
```swift
    // MARK: - Synchronized Auto-Scrolling Stage
    private var syncedLyricsScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: compact ? 12 : 22) {
                    if !compact {
                        // Header padding so first lyrics can center in large viewports
                        Spacer()
                            .frame(height: 120)
                    }

                    ForEach(Array(lyricsManager.lines.enumerated()), id: \.element.id) { index, line in
                        let isActive = (lyricsManager.activeLineIndex == index)
                        let isPast = (lyricsManager.activeLineIndex != nil && index < lyricsManager.activeLineIndex!)

                        Button(action: {
                            appState.seek(to: line.startTime)
                        }) {
                            HStack(spacing: compact ? 8 : 12) {
                                if isActive {
                                    Circle()
                                        .fill(crimson)
                                        .frame(width: compact ? 5 : 6, height: compact ? 5 : 6)
                                        .shadow(color: crimson.opacity(0.8), radius: compact ? 3 : 6)
                                } else {
                                    Circle()
                                        .fill(Color.clear)
                                        .frame(width: compact ? 5 : 6, height: compact ? 5 : 6)
                                }

                                Text(line.text.isEmpty ? "♪" : line.text)
                                    .font(.system(size: compact ? (isActive ? 15 : 13) : (isActive ? 24 : 18),
                                                  weight: isActive ? .bold : .medium,
                                                  design: .rounded))
                                    .foregroundColor(isActive ? .white : (isPast ? .secondary.opacity(0.4) : .secondary.opacity(0.7)))
                                    .scaleEffect(isActive ? 1.02 : 1.0)
                                    .blur(radius: isActive ? 0 : (isPast ? 0.3 : 0))
                                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isActive)

                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .id(line.id)
                    }

                    if !compact {
                        // Bottom padding so last lyrics can center in large viewports
                        Spacer()
                            .frame(height: 180)
                    }
                }
                .padding(.horizontal, compact ? 16 : 48)
                .padding(.vertical, compact ? 14 : 0)
            }
            .onChange(of: lyricsManager.activeLineIndex) { newIndex in
                guard let idx = newIndex, idx >= 0, idx < lyricsManager.lines.count else { return }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                    proxy.scrollTo(lyricsManager.lines[idx].id, anchor: .center)
                }
            }
        }
    }
```

In `plainLyricsScrollView` (lines 100-110):
```swift
    // MARK: - Plain Unsynced Lyrics Stage
    private var plainLyricsScrollView: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: compact ? 8 : 14) {
                Text(lyricsManager.rawPlainText)
                    .font(.system(size: compact ? 13 : 17, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                    .lineSpacing(compact ? 4 : 8)
                    .padding(.horizontal, compact ? 16 : 48)
                    .padding(.vertical, compact ? 14 : 32)
            }
            .frame(maxWidth: 640)
        }
    }
```

#### Step 2: Use `compact: true` in `YouTubeMusicNative/MiniPlayer/MiniPlayerView.swift`
Line 35:
```swift
            // Optional Expandable Synced Lyrics Drawer
            if showLyrics && !appState.currentTrack.title.isEmpty {
                Divider()
                    .opacity(0.18)

                LyricsStageView(appState: appState, compact: true)
                    .frame(height: 220)
                    .transition(.opacity)
            }
```

---

### 4.5 `YouTubeMusicNative/MiniPlayer/MiniPlayerWindowController.swift`

#### Hide Standard Window Close Traffic Light
In lines 20-27:
```swift
        window.isMovableByWindowBackground = true
        window.setFrameAutosaveName("YTMMiniPlayerWindow")
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true

        // Hide standard window buttons so red traffic light doesn't overlap artwork
        window.standardWindowButton(.closeButton)?.isHidden = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true

        window.contentView = NSHostingView(rootView: MiniPlayerView(appState: AppState.shared))
```

---

## 5. Verification Method

### 5.1 Test Suite Verification
Run the project test runner:
```bash
./Tests/run_all_tests.sh
```
*Expected Result*: All 15 empirical test suites pass cleanly with exit code `0`.
Specifically:
- `Milestone2EmpiricalTests` compiles all updated sources.
- `Milestone4Challenger2StressTests` verifies Mini Player floating window level, collection behavior, geometry (330x110), and order out on close.
- `Milestone7AppleMusicAndDynamicIslandTests` verifies Mini Player lyrics drawer toggle and height animation.
- `Milestone9KasetArchitectureTests` verifies `NativeSidebarView` conforms to 210pt width.
- `Milestone11AppleMusicStageAndAuthTests` verifies `NativeLyricsDrawerView` conforms to 340pt width.

### 5.2 Interactive Verification
1. **Raycast Search Arrow Navigation**:
   - Press `⌘K` to open Quick Search.
   - Type `"Coldplay"`.
   - Press `↓` (Down Arrow): Observe the selection highlight smoothly advance to the next suggestion row without text cursor jumping.
   - Press `↑` (Up Arrow): Observe the selection highlight move up.
   - Press `Return`: Observe the highlighted suggestion immediately plays and closes the modal.
2. **Sidebar Clearance**:
   - Open main window.
   - Look at the bottom-left sidebar area: Verify the "Mini Player" (`pip`) and "Island" (`circle.fill`) buttons sit cleanly above the 72pt glass player bar, fully visible and clickable.
3. **Lyrics Drawer Clearance**:
   - Click the live lyrics button in the player bar.
   - Scroll to the bottom of long lyrics: Verify the last lyrics lines are fully visible above the player bar without being hidden.
4. **Mini Player Artwork & Compact Lyrics**:
   - Press `⌥⌘M` to open Mini Player.
   - Verify the top-left artwork thumbnail has NO red window close button overlapping it.
   - Click the quote bubble icon (`quote.bubble.fill`): Verify the lyrics drawer expands with legible 15pt/13pt text, synchronized karaoke highlighting, and zero empty 300pt spacer dead zones.

### 5.3 Invalidation Conditions
This report is invalidated if:
1. `NSEvent.addLocalMonitorForEvents` fails to capture key codes 125/126 when `TextField` is focused (verified: local monitor intercepts before `NSTextField` handles).
2. `project.yml` allows macOS 14 APIs without availability checks (verified: deployment target is macOS 13.0, and uncheck `.onKeyPress` fails compilation).
3. `LyricsStageView(appState: appState, compact: true)` breaks existing callers in Milestone 6 tests (verified: `compact` defaults to `false`).
