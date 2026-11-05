# Soft Handoff: Top-Level Orchestrator (Generation 1 -> Generation 2)

## Milestone State
- **Step 0: Scope Survey**: **DONE**. 3 Explorers mapped InnerTube API, ViewModels/Search, and Notch/MenuBar/Build infrastructure.
- **Milestone 1: InnerTube API Client & WebKit Auth Bridge (R1)**: **DONE**.
  - `CookieSyncManager.swift` (`WKHTTPCookieStoreObserver`, `CryptoKit.Insecure.SHA1` SAPISIDHASH).
  - `InnerTubeModels.swift` (typed Codable schemas & polymorphic parsers).
  - `YTMusicClient.swift` (direct HTTPS client with WEB_REMIX headers).
  - Full Gate passed: 2 Reviewers APPROVED, 2 Challengers APPROVED, Forensic Auditor CLEAN. 18/18 test suites green.
- **E2E Testing Track**: **DONE**.
  - `TEST_INFRA.md` published at project root.
  - `TEST_READY.md` published at project root.
  - `Milestone14E2ETestSuite.swift` with 111 assertions across Tiers 1-4 integrated into `run_all_tests.sh`. 18/18 suites green.
- **Milestone 2: Kaset-Style ViewModels & PlayerService (R2)**: **ITERATION 1 FAILED (Needs Targeted Fixes)**.
  - `HomeViewModel.swift`, `SearchViewModel.swift`, `LibraryViewModel.swift`, `PlayerService.swift` implemented by `worker_m2`.
  - Forensic Auditor: CLEAN (39/39 checks passed, genuine implementations).
  - Reviewer 1 & Reviewer 2: APPROVED (noted `@MainActor` recommendation for `PlayerService`).
  - Challenger 1 & Challenger 2: **REQUEST_CHANGES** with 5 concrete, isolated defects:
    1. `PlayerService.swift`: Mark class `@MainActor` to prevent WebKit thread safety crashes when accessed from async background tasks.
    2. `PlayerService.swift:206`: Fix seek clamping math:
       `let clamped = duration > 0 ? max(0.0, min(seconds, duration)) : max(0.0, seconds)`
       (current formula `max(0.0, min(seconds, max(duration, seconds)))` fails to clamp when `seconds > duration`).
    3. `PlayerService.swift`: In `bindWebViewBridge()`, map state machine properly:
       - If `currentTrack.id.isEmpty` and `!isPlaying`, set `engineState = .idle`.
       - If `duration > 0 && currentTime >= duration && !isPlaying`, set `engineState = .ended`.
       - Else if `isPlaying`, set `engineState = .playing`.
       - Else set `engineState = .paused`.
    4. `SearchViewModel.swift`: In `clearSearch()`, explicitly cancel in-flight `searchTask` and set `isSearching = false`, `query = ""`, `suggestions = []`, `searchResults = CategorizedSearchResults.empty`.
    5. `LibraryViewModel.swift`: In `fetchLibrary()`, verify `AuthManager.shared.isSignedIn` post-await so an in-flight sign-out does not overwrite fallback playlists.
- **Milestone 3: Native In-Page Apple Music Search (R3)**: PLANNED (Ready after M2 fix).
- **Milestone 4: NotchKit-Grade Dynamic Island (R4)**: PLANNED (Independent, ready for execution).
- **Milestone 5: Active Menu Bar Status & Popover Card (R5)**: PLANNED (Independent, ready for execution).
- **Milestone 6: Verification & Release Installation (R6)**: PLANNED.

## Active Subagents
- None currently running (all 16 subagents completed their handoffs).

## Pending Decisions & Concrete Next Steps for Successor
1. **Spawn fresh Worker for Milestone 2 remediation**:
   - Provide the 5 specific defect fixes to the worker.
   - Files owned: `PlayerService.swift`, `SearchViewModel.swift`, `LibraryViewModel.swift`.
   - Run `xcodegen generate` and `./Tests/run_all_tests.sh`.
   - Re-run gate verification (Reviewers, Challengers, Auditor) -> Gate PASS.
2. **Execute Milestone 3 (Native In-Page Search - R3)**:
   - Worker implements `InPageSearchView.swift` in `YouTubeMusicNative/Views/Search/` with segmented result grids, live autocomplete flyout, toolbar/sidebar integration, removing Raycast modal from `MainWindowView` foreground presentation while keeping compatibility types.
   - Run review/challenge/audit gate -> Gate PASS.
3. **Execute Milestone 4 (NotchKit Dynamic Island - R4)**:
   - Worker implements `NotchShape.swift` with cubic Bézier math ($\kappa \approx 0.55228$), concave upper shoulders ($R_s \approx 8–10\text{pt}$), convex bottom corners ($R_b \approx 14–24\text{pt}$), $\ge 6.0\text{pt}$ notch clearance invariant in medium/expanded detached modes, liquid glass styling, glow, and 4-bar mini-EQ waveform.
   - Gate verification -> Gate PASS.
4. **Execute Milestone 5 (Active Menu Bar Status & Popover - R5)**:
   - Worker implements `MenuBarStatusController.swift` with animated sound-wave indicator when playing and `MenuBarPopoverView.swift` popover card. Keep `PopoverPlayerView` and `StatusItemView` backward-compatible.
   - Gate verification -> Gate PASS.
5. **Execute Milestone 6 (Verification & Installation - R6)**:
   - Synchronize any newly added Swift files in `Tests/run_all_tests.sh` lines 27–67 and `project.yml`.
   - Verify 100% green across all empirical test suites.
   - Run `Scripts/install_app.sh` to compile release binary and install to `/Applications/YT Music.app`.
   - Report final completion to parent (`78d9200b-75ff-4436-bc5b-4265ebb72456`).

## Key Artifacts
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/ORIGINAL_REQUEST.md` — Original User Request
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/PROJECT.md` — Global Architecture, Milestones, and Contracts
- `/Users/tarungs/PERSONAL/Youtube_Music/TEST_INFRA.md` — E2E Test Infrastructure
- `/Users/tarungs/PERSONAL/Youtube_Music/TEST_READY.md` — E2E Test Readiness Report
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/orchestrator/GATE_STATUS.md` — Gate Status Tracking
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/orchestrator/progress.md` — Orchestrator Liveness and Progress
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/challenger_m2_1/report.md` — Challenger 1 Defect Analysis
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/challenger_m2_2/handoff.md` — Challenger 2 Defect Analysis
