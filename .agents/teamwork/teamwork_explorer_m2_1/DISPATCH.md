# Dispatch: Explorer M2.1 (State Centralization & Lyrics Synchronization)

## Task Assignment
Formulate the exact implementation specifications for lyrics synchronization and state centralization:
1. `YouTubeMusicNative/App/AppState.swift`:
   - In `currentTrack.didSet`, centrally call:
     - `LyricsManager.shared.updateCurrentTime(currentTrack.currentTime)`
     - When track changes (`title`/`artist` divergence), call `LyricsManager.shared.fetchLyrics(for: currentTrack)` and `ColorExtractor.shared.extractPalette(from: currentTrack.artworkUrl)`.
2. `YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift`:
   - Wire `updateCurrentTime` into `onReceive(appState.$currentTrack)` if needed.
   - Fallback to `lyricsManager.rawPlainText` in a scrollable view when `lyricsManager.lines.isEmpty`.
   - Fix seek scrubber snap-back: prevent time display from jumping to old track time on seek release before WebKit acknowledges seek.
3. `YouTubeMusicNative/Views/AppleMusicFullscreenStageView.swift`:
   - Add missing lifecycle hooks (`.onAppear`, `.onReceive(appState.$currentTrack)`) for lyrics and palette extraction.
   - Use line identity rather than array offset for smooth list transitions.
4. `YouTubeMusicNative/Views/MainWindowView.swift`:
   - Support ESC key dismissal for Fullscreen Stage (`appState.isFullscreenStagePresented`).

## Required Reading
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/ORIGINAL_REQUEST.md`
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_orchestrator_2/PROJECT.md`
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_survey2_2/handoff.md`

## Deliverable
Write your report to `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m2_1/handoff.md`.
Include ready-to-implement Swift code snippets for Worker M2.


## 2026-11-04T06:33:06Z
Received message from 1d81fb48-634d-4d33-b04d-853177432117:
You are a read-only exploration agent.
Your working directory is: /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m2_1/
Read /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/ORIGINAL_REQUEST.md, /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_orchestrator_2/PROJECT.md, and /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m2_1/DISPATCH.md before starting.
Investigate lyrics synchronization, state centralization in AppState, Extended Now Playing stage, Fullscreen stage lifecycle, and ESC key dismissal.
Write a structured technical report with ready-to-implement Swift code snippets to /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m2_1/handoff.md.
Send a message back to caller when complete.
