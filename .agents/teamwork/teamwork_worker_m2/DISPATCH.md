# Dispatch: Worker M2 (End-to-End Application QA & Comprehensive Bug Fixes)

## Task Assignment
Implement all application UI and core state bug fixes across the designated files based on the M2 Explorer handoff reports:
1. `YouTubeMusicNative/App/AppState.swift`:
   - In `currentTrack.didSet`, centrally invoke `LyricsManager.shared.updateCurrentTime(currentTrack.currentTime)`.
   - On track changes (`title`/`artist` change), centrally invoke `LyricsManager.shared.fetchLyrics(for: currentTrack)` and `ColorExtractor.shared.extractPalette(from: currentTrack.artworkUrl)`.
2. `YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift`:
   - Fix seek scrubber snap-back by holding in-flight seek timestamp until WebKit updates.
   - Display `lyricsManager.rawPlainText` in a clean scrollable view when `lyricsManager.lines.isEmpty`.
   - Update `.onChange` closures to macOS 14 two-parameter format.
3. `YouTubeMusicNative/Views/AppleMusicFullscreenStageView.swift`:
   - Add root lifecycle hooks (`.onAppear`, `.onReceive(appState.$currentTrack)`) for lyrics and palette extraction.
   - Use stable element IDs (`\.id`) in `ForEach` for lyrics lines instead of array offsets (`\.offset`).
   - Display `lyricsManager.rawPlainText` when `lines.isEmpty`.
   - Update `.onChange` closures to macOS 14 format.
4. `YouTubeMusicNative/Views/MainWindowView.swift`:
   - Update `.keyboardShortcut(.escape)` handler to dismiss `appState.isFullscreenStagePresented` if active, or `appState.isExtendedPlayerPresented`.
5. `YouTubeMusicNative/QuickSearch/QuickSearchModalView.swift`:
   - Implement keyboard arrow navigation (Up: 126, Down: 125) and Enter selection (36, 76) using `NSEvent.addLocalMonitorForEvents` or deployment-compatible key handling, paired with `ScrollViewReader` auto-scrolling to `selectedIndex`.
6. `YouTubeMusicNative/Views/NativeSidebarView.swift`:
   - Add `.padding(.bottom, 76)` to the navigation list / footer so that the 72pt player bar never covers the "Mini Player" and "Island" buttons.
7. `YouTubeMusicNative/Views/NativeLyricsDrawerView.swift`:
   - Add `.padding(.bottom, 80)` inside the scrollable lyrics view to prevent occlusion by the bottom player bar.
   - Update `.onChange` to macOS 14 format.
8. `YouTubeMusicNative/Views/LyricsStageView.swift` & `YouTubeMusicNative/MiniPlayer/MiniPlayerView.swift`:
   - Add `compact: Bool = false` mode to `LyricsStageView`. When `compact == true`, eliminate the 120pt/180pt spacers, scale font sizes to 15pt/13pt, and use 16pt padding.
   - Pass `compact: true` in `MiniPlayerView.swift`.
   - Update `.onChange` to macOS 14 format.
9. `YouTubeMusicNative/MiniPlayer/MiniPlayerWindowController.swift`:
   - Hide standard window close button `window.standardWindowButton(.closeButton)?.isHidden = true` to prevent the red traffic light from overlapping album artwork.
10. `YouTubeMusicNative/Views/NativeCatalogView.swift` & `YouTubeMusicNative/Services/CatalogService.swift`:
    - Replace hardcoded `"TARUN"` with `AuthManager.shared.userDisplayName` (fallback to `"YOUR LIBRARY"`).
    - Wire category filter chips (`selectedFilter.didSet` calling `applyFilter(_:)`) while strictly preserving base default shelves for `"All"` to maintain test suite compatibility.
    - Wire shelf horizontal navigation chevrons.

## Exclusive File Ownership
You exclusively own and may edit the 12 files listed above. Do NOT modify any other files.

## Required Reading
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m2_1/handoff.md`
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m2_2/handoff.md`
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m2_3/handoff.md`
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_orchestrator_2/PROJECT.md`
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/ORIGINAL_REQUEST.md`

## Verification Commands
1. `xcodegen generate`
2. `xcodebuild -scheme YouTubeMusicNative -configuration Debug build -quiet`
3. `./Tests/run_all_tests.sh`
Ensure all test suites pass with exit code 0.

## Mandatory Integrity Warning
> DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A teamwork_auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.

## Deliverable
Write your completion handoff report to `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_worker_m2/handoff.md`.
Send a message back to caller when complete.
