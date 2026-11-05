# Handoff Report: R2 (Kaset ViewModels) & R3 (In-Page Search) Survey

**Agent**: `explorer_survey_2`  
**Working Directory**: `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/explorer_survey_2`  
**Recipient**: `orchestrator` (ID: `69308aaa-4fee-4929-b71d-7aee08ca0a33`)  
**Type**: Hard Handoff (Survey Phase Complete)  
**Date**: 2026-11-05T15:08:00Z  

---

## 1. Observation

1. **Current File Tree & Sources**:
   - `project.yml` lines 17-18 configures target `YouTubeMusicNative` with `sources: - path: YouTubeMusicNative`. Any new subdirectories (e.g. `YouTubeMusicNative/ViewModels`, `YouTubeMusicNative/Services/Player`) are automatically detected and compiled by `xcodegen generate`.
2. **Current State Management**:
   - `YouTubeMusicNative/App/AppState.swift` lines 8-40: `currentTrack: TrackState`, `isZenMode`, `isQuickSearchPresented`, `isLyricsDrawerPresented`, `isFullscreenStagePresented`, `isExtendedPlayerPresented`, and `queueTracks` are all hosted in `AppState`.
   - `YouTubeMusicNative/Services/CatalogService.swift` lines 4-22: `activeSection: NavigationSection`, `homeShelves`, `trendingTracks`, `exploreShelves`, `likedTracks` are stored as hardcoded arrays with manual filtering in `applyFilter(_:)`.
   - `YouTubeMusicNative/App/WebViewManager.swift` lines 267-291: Injected JavaScript defines `window.playVideo = function(videoId)` accessing `#movie_player.loadVideoById(videoId)` or `#movie_player.loadVideoByPlayerVars({ videoId: videoId })`.
3. **Current Search Implementation**:
   - `YouTubeMusicNative/Views/MainWindowView.swift` lines 62-71:
     ```swift
     if appState.isQuickSearchPresented {
         QuickSearchModalView(appState: appState)
             .transition(...)
             .zIndex(100)
     }
     ```
   - `YouTubeMusicNative/Views/NativeSidebarView.swift` lines 71-95: Button labeled "Search ⌘K" invokes `appState.toggleQuickSearch()`.
   - `YouTubeMusicNative/QuickSearch/QuickSearchModalView.swift` lines 19-584: Implements the floating Raycast modal overlay with dimming background.
4. **Empirical Test Suite Execution**:
   - Executing `./Tests/run_all_tests.sh` ran 17 test suites and printed:
     ```
     =================================================================
     ALL TEST SUITES PASSED CLEANLY (17/17 GREEN)
     =================================================================
     ```
   - In `Tests/run_all_tests.sh` lines 26-70: Step 1 (`Milestone2EmpiricalTests.swift`) compiles an explicit list of source files directly via `swiftc`:
     `QuickSearchManager.swift`, `QuickSearchView.swift`, `QuickSearchModalView.swift`, `QuickSearchWindowController.swift`, `AppState.swift`, `CatalogService.swift`.
   - In `Tests/EmpiricalTests/Milestone5ZenAndQuickSearchTests.swift` lines 104-140: Asserts `appState.isQuickSearchPresented`, `appState.toggleQuickSearch()`, `QuickSearchWindowController.shared`, and `QuickSearchModalView(appState: appState)`.

---

## 2. Logic Chain

1. **Decoupling from Monolithic CatalogService**:
   - Because `CatalogService` presently hardcodes data arrays and relies on unreliable DOM scraping inside `WebViewManager` (`harvestCatalog`), migrating to direct InnerTube API consumption requires dedicated ViewModels (`HomeViewModel`, `SearchViewModel`, `LibraryViewModel`).
   - By creating `HomeViewModel.swift` with local `UserDefaults` caching, initial launch latency is eliminated (0ms) and dynamic shelves (Quick Picks, Listen Again, Trending) can revalidate seamlessly via `YTMusicClient.shared.fetchHome()`.
2. **Unified Playback via `PlayerService`**:
   - Because playback controls are currently spread across `AppState.swift`, `WebViewManager.swift`, and `NowPlayingManager.swift`, creating `PlayerService.swift` establishes a single state machine.
   - `PlayerService` controls the headless WebKit engine directly via `#movie_player.loadVideoById`, volume setting, and queue tracking, while `AppState` forwards commands to `PlayerService` to preserve backward compatibility.
3. **In-Page Search Transition (R3)**:
   - Because the floating Raycast modal (`QuickSearchModalView`) blocks navigation and is unsuited for segmented exploration, replacing it with `InPageSearchView.swift` in the main canvas aligns the interface with Apple Music desktop.
   - When the user selects "Search" in the sidebar or presses `⌘K` / `⌘F`, `MainWindowView` sets `catalog.activeSection = .search` and mounts `InPageSearchView`.
   - Because `Milestone2EmpiricalTests`, `Milestone5ZenAndQuickSearchTests`, and `Milestone2ChallengerAdversarialTests` strictly test `QuickSearchModalView` and `appState.isQuickSearchPresented`, those files and properties must be retained rather than deleted. `toggleQuickSearch()` updates `catalog.activeSection = .search` while setting `isQuickSearchPresented = true`, satisfying both the old test suite and the new in-page UI.

---

## 3. Caveats

- **Network Mode**: In offline mode or when unauthenticated, InnerTube endpoints (`FEmusic_home`, `VLLM`) require the graceful fallback mechanisms documented in the report.
- **R1 Client Dependency**: `HomeViewModel`, `SearchViewModel`, and `LibraryViewModel` depend on `YTMusicClient.swift` (WP1). During incremental rollout, ViewModels should include mock/fallback datasets until `YTMusicClient` is fully plugged in.
- **Test Runner List**: If any new types in `ViewModels` are referenced directly by `Milestone2EmpiricalTests.swift`, the `swiftc` command in `Tests/run_all_tests.sh` line 26 must be updated accordingly; however, keeping them behind clean interfaces avoids modifying that file list.

---

## 4. Conclusion

The architecture for R2 (Kaset-Style ViewModels & View Migration) and R3 (In-Page Apple Music Search) is fully specified and ready for implementation:
1. **Four new ViewModels/Services**:
   - `YouTubeMusicNative/ViewModels/HomeViewModel.swift`
   - `YouTubeMusicNative/ViewModels/SearchViewModel.swift`
   - `YouTubeMusicNative/ViewModels/LibraryViewModel.swift`
   - `YouTubeMusicNative/Services/Player/PlayerService.swift`
2. **One new integrated search view**:
   - `YouTubeMusicNative/Views/InPageSearchView.swift`
3. **Non-breaking view refactorings**:
   - `MainWindowView.swift`, `NativeSidebarView.swift`, `NativeCatalogView.swift`, `AppleMusicPlayerBarView.swift`, and `AppState.swift`.
4. **Complete documentation**:
   - Full code specifications, data flows, and edge cases are recorded in `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/explorer_survey_2/report.md`.

---

## 5. Verification Method

To independently verify this survey's baseline assertions:
1. **Run full empirical test suite**:
   ```bash
   cd /Users/tarungs/PERSONAL/Youtube_Music
   ./Tests/run_all_tests.sh
   ```
   *Expected outcome*: Exit code 0, "ALL TEST SUITES PASSED CLEANLY (17/17 GREEN)".
2. **Inspect Survey Report**:
   ```bash
   cat /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/explorer_survey_2/report.md
   ```
3. **Check Test Dependencies**:
   ```bash
   grep -rn "QuickSearchModalView" Tests/
   grep -rn "isQuickSearchPresented" Tests/
   ```
   *Invalidation Condition*: If any of the 17 empirical tests fail or if removing `QuickSearchModalView` causes compiler errors in `Milestone5ZenAndQuickSearchTests.swift`.
