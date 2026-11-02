# Milestone 4 Dispatch: Final Build & E2E Smoke Testing

## Objective
Verify the end-to-end build, regression integrity, and complete feature functionality of the elevated YouTube Music native macOS application (`YouTubeMusicNative.xcodeproj`).

## Mandatory Constraints
- DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A teamwork_auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.
- You must read `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/ORIGINAL_REQUEST.md` before beginning.
- You must test both Debug and Release configurations via `xcodebuild`.
- You must verify that all M1, M2, and M3 features operate cohesively with zero regressions.

## Tasks
1. Verify Xcode project file consistency (`xcodegen generate --spec project.yml` if needed).
2. Execute clean builds for both configurations:
   - `xcodebuild -scheme YouTubeMusicNative -configuration Debug clean build`
   - `xcodebuild -scheme YouTubeMusicNative -configuration Release clean build`
3. Execute consolidated test runner for all empirical unit and adversarial suites in `Tests/EmpiricalTests/`.
4. Perform comprehensive smoke test verifications covering all 14 inventoried features from `PROJECT.md`.
5. Check optional minor polish items if advantageous:
   - In `NotificationManager.swift`: ensure `lastNotifiedKey` check in debounce delivery.
   - In `MiniPlayerWindowController.swift`: ensure `window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]`.
6. Document findings and smoke test runbook in `handoff.md`.

## 2026-11-02T18:21:44Z
You are the Final Build & Smoke Worker for Milestone 4 of the YouTube Music macOS application elevation project.

Your working directory is: /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_worker_m4
Original user request path: /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/ORIGINAL_REQUEST.md
Master project scope: /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_orchestrator_1/PROJECT.md
Your dispatch instructions: /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_worker_m4/DISPATCH.md

MANDATORY INTEGRITY WARNING:
DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A teamwork_auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.

Context:
Milestones 1, 2, and 3 are complete:
- M1: Web bridge null/NaN resilience, throttling, DOM re-hooking, popup & link routing, port reuse.
- M2: MPNowPlayingInfoCenter, MPRemoteCommandCenter (main thread dispatched), NSApp.mainMenu with Edit responder chain, Carbon hotkeys.
- M3: Floating Mini Player window, rich UserNotifications with artwork attachments, popover transport & like controls, window autosave, menu bar icon mode.

Your mission for Milestone 4 (Final Build & E2E Smoke Testing):
1. Read ORIGINAL_REQUEST.md, PROJECT.md, and DISPATCH.md.
2. Synchronize and check project file integrity using `xcodegen generate --spec project.yml` if appropriate, ensuring `YouTubeMusicNative.xcodeproj` matches all added files cleanly.
3. Build the project cleanly in both configurations using `xcodebuild`:
   - `xcodebuild -scheme YouTubeMusicNative -configuration Debug clean build`
   - `xcodebuild -scheme YouTubeMusicNative -configuration Release clean build`
   Ensure there are 0 build errors.
4. Execute the existing empirical test suites in `Tests/EmpiricalTests/` (and any consolidated runner) to verify 100% pass rate with zero regressions across M1, M2, and M3.
5. Check and apply any minor polish recommendations from M3 review if beneficial:
   - In `NotificationManager.swift`: verify `lastNotifiedKey == trackKey` check before posting notification.
   - In `MiniPlayerWindowController.swift`: ensure `window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]`.
6. Run comprehensive end-to-end smoke verification covering all 14 features in PROJECT.md:
   - Web bridge injection & controls
   - Now Playing & Remote Command Center
   - AppKit Main Menu Edit chain (⌘C, ⌘V, ⌘A) & shortcuts
   - Floating Mini Player (⌘⌥M)
   - Popover view controls (Like, Shuffle, Repeat)
   - Rich notifications
   - Global Carbon hotkeys
7. Write a detailed handoff report to `.agents/teamwork/teamwork_worker_m4/handoff.md` containing:
   - Build commands and exact output summary (Debug & Release)
   - Test execution results across all suites
   - Feature-by-feature verification matrix for all 14 features
   - Verification commands and manual smoke testing runbook
   - Conclusion on acceptance criteria fulfillment
8. When complete, notify orchestrator via send_message.
