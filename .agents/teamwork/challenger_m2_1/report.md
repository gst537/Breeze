# Milestone 2: Empirical Challenger Report (R2)

**Evaluator**: Challenger 1 (Milestone 2)  
**Date**: 2026-11-05  
**Verdict**: **REQUEST_CHANGES**

---

## 1. Executive Summary

Milestone 2 introduces Kaset-style ViewModels (`HomeViewModel`, `SearchViewModel`, `LibraryViewModel`) and the unified headless playback engine controller (`PlayerService`). 

Baseline regression verification via `./Tests/run_all_tests.sh` confirmed that all 18 existing test suites pass with 100% green status (exit code 0). Furthermore, empirical verification of `HomeViewModel`, `SearchViewModel`, and `LibraryViewModel` demonstrated robust behavior across feed fetching, 7-chip filter switching, `HomeCachePayload` serialization/deserialization, corrupted `UserDefaults` recovery, 250ms debounced search, scope mapping, categorized result partitioning, and unauthenticated guest fallback.

However, targeted empirical stress-testing of `PlayerService.swift` revealed **two critical bugs** that directly violate the Milestone 2 requirements:
1. **Defect 1 (High Severity - Mathematical Bug)**: Seek upper-bound clamping failure in `PlayerService.swift:206`. The formula `let clamped = max(0.0, min(seconds, max(duration, seconds)))` is a mathematical identity that simplifies to `max(0.0, seconds)`. As an empirical consequence, seeking beyond track duration (e.g. seeking to `500.0s` on a `200.0s` track) sets `currentTime = 500.0s` without clamping to `duration`.
2. **Defect 2 (Medium/High Severity - State Machine Gap)**: `PlaybackEngineState` defines `.idle` and `.ended`, but `PlayerService` cannot transition to `.ended` upon track completion, and incorrectly overwrites `.idle` to `.paused` on an empty player at launch.

Because of these two defects, the verdict is **REQUEST_CHANGES**.

---

## 2. Empirical Verification Matrix

| Target Component | Invariant / Requirement | Challenger Test Scenario | Empirical Result | Status |
|---|---|---|---|---|
| **HomeViewModel** | 7 Mood/Activity Filter Chips | Tested `["All", "Energize", "Relax", "Workout", "Commute", "Focus", "Party"]` | All 7 match specification | **PASS** |
| **HomeViewModel** | Filter Switching | `selectFilter("Relax")`, `selectFilter("All")`, unmatched mood fallback | Switched cleanly; unmatched gracefully retains base shelves | **PASS** |
| **HomeViewModel** | Cache DTO Serialization | `HomeCachePayload`, `CachedShelf`, `CachedCard`, `CachedTrack` round-trip with Unicode & emojis | Decoded fields match source models 100% | **PASS** |
| **HomeViewModel** | Corrupted Cache Resilience | Injected binary garbage, truncated JSON, empty JSON object into `YTM_HomeViewModel_Cache_v1` | Handled gracefully without crash; fallback catalog loaded | **PASS** |
| **HomeViewModel** | Reactive Auth Observation | Subscribed to `AuthManager.shared.$isSignedIn` | Re-fetches on sign-in event via Combine pipeline | **PASS** |
| **SearchViewModel** | Scope Enum Mapping | `.all`, `.songs`, `.albums`, `.artists`, `.playlists` -> `SearchFilter` | Exact 1:1 mapping verified | **PASS** |
| **SearchViewModel** | 250ms Debounced Query | Rapid typing burst into `$query` | Intermediate values debounced; no thrashing | **PASS** |
| **SearchViewModel** | Categorized Result Partitioning | Verified `topResult`, `songs`, `albums`, `artists`, `playlists` | Correctly mapped from `YTMusicClient.SearchResultsPayload` | **PASS** |
| **SearchViewModel** | QuickSearch Sync & Recents | `commitSearch(query:)` and `selectSuggestion(_:)` | Synchronized into `QuickSearchManager.recentSearches` | **PASS** |
| **SearchViewModel** | State Reset | `clearSearch()` | Resets query, suggestions, and all result categories | **PASS** |
| **LibraryViewModel** | Unauthenticated Fallback | `AuthManager.shared.isSignedIn = false; await vm.fetchLibrary()` | Loaded fallback liked tracks and curated playlists; `isLoading == false`, `errorMessage == nil` | **PASS** |
| **LibraryViewModel** | Curated Playlist Invariants | Verified "Top 50 - Global" and "Chill & Focus Beats" | Present in fallback playlists | **PASS** |
| **LibraryViewModel** | Auth Flip Concurrency | 50 rapid `isSignedIn` toggles with concurrent fetch/refresh tasks | No race condition, deadlock, or crash | **PASS** |
| **PlayerService** | Volume Range [0.0, 1.0] | `setVolume(-0.25)` -> `0.0`, `setVolume(1.5)` -> `1.0`, `setVolume(0.42)` | Perfectly clamped; `isMuted` synchronized | **PASS** |
| **PlayerService** | Queue Navigation | `next()` forward, boundary clamp at end of queue; `previous()` with `<= 3.0s` vs `> 3.0s` | Correctly step-advances or seeks to 0.0 without out-of-bounds | **PASS** |
| **PlayerService** | State Machine (.loading, .playing, .paused) | `loadAndPlay` -> `.loading`, `play()` -> `.playing`, `pause()` -> `.paused` | Transitions execute correctly | **PASS** |
| **PlayerService** | Seek Clamping Upper Bound | `ps.seek(to: 500.0)` on track with `duration: 200.0s` | **FAILED**: `currentTime` set to `500.0s` instead of `200.0s` | **FAIL** |
| **PlayerService** | State Machine (.idle on empty track) | Player initialized with `AppState.shared.currentTrack = .empty` | **FAILED**: `engineState` becomes `.paused` instead of `.idle` | **FAIL** |
| **PlayerService** | State Machine (.ended on track completion) | Playback finishes (`currentTime >= duration`, `!isPlaying`) | **FAILED**: `engineState` stays `.paused`, `.ended` never reached | **FAIL** |

---

## 3. Defect Analysis & Evidence

### Defect 1: Seek Clamping Upper Bound Defect
- **File**: `YouTubeMusicNative/Services/PlayerService.swift:206`
- **Severity**: **HIGH**
- **Observed Code**:
  ```swift
  public func seek(to seconds: Double) {
      let clamped = max(0.0, min(seconds, max(duration, seconds)))
      self.currentTime = clamped
  ```
- **Mathematical Analysis**:
  For any real numbers $s$ (`seconds`) and $d$ (`duration`):
  $$\max(d, s) \ge s \implies \min(s, \max(d, s)) = s$$
  Therefore:
  $$\max(0.0, \min(s, \max(d, s))) \equiv \max(0.0, s)$$
  The expression simplifies identically to $\max(0.0, s)$, completely eliminating the upper bound clamping against $d$.
- **Empirical Proof**:
  Running `/tmp/test_seek_runner`:
  ```
  PlayerService.duration: 180.0
  PlayerService.seek(to: 300.0) -> ps.currentTime: 300.0
  CONFIRMED BUG: currentTime (300.0) exceeds duration (180.0)!
  ```
- **Consequence**:
  When users drag the scrubber past track end or issue large seek values, `PlayerService.currentTime` overflows track duration, causing desynchronization with UI controls, lyrics, and WebKit playback.
- **Recommended Remediation**:
  Replace line 206 with:
  ```swift
  let maxDuration = duration > 0 ? duration : Double.greatestFiniteMagnitude
  let clamped = max(0.0, min(seconds, maxDuration))
  self.currentTime = clamped
  ```

---

### Defect 2: State Machine Transitions: Missing `.ended` and Erroneous `.idle`
- **File**: `YouTubeMusicNative/Services/PlayerService.swift:306`
- **Severity**: **MEDIUM-HIGH**
- **Observed Code**:
  ```swift
  private func bindWebViewBridge() {
      AppState.shared.$currentTrack
          .receive(on: DispatchQueue.main)
          .sink { [weak self] state in
              ...
              self.engineState = state.isPlaying ? .playing : .paused
          }
          .store(in: &cancellables)
  }
  ```
- **Empirical Proof**:
  Running `/tmp/debug_runner2`:
  ```
  Initial engineState: idle
  After loadAndPlay: loading(videoId: "track_vid")
  After play: playing
  After pause: paused
  After currentTrack = .empty: paused
  After track finished (currentTime == duration, !isPlaying): paused
  ```
- **Defect Symptoms**:
  1. **Unloaded Player shows `.paused`**: When the application launches with an empty track (`TrackState.empty`), `state.isPlaying` is `false`. Line 306 immediately assigns `self.engineState = .paused`, permanently masking `.idle`.
  2. **Track Completion shows `.paused`**: When a track finishes playback (`currentTime >= duration`, `isPlaying == false`), `engineState` is assigned `.paused`. The `.ended` state defined in `PlaybackEngineState` can never be reached anywhere in `PlayerService`.
- **Recommended Remediation**:
  Update `bindWebViewBridge()` to discern empty/idle and track-ended states, and provide a public method `markEnded()` or `handleTrackEnded()`:
  ```swift
  private func bindWebViewBridge() {
      AppState.shared.$currentTrack
          .receive(on: DispatchQueue.main)
          .sink { [weak self] state in
              guard let self = self else { return }
              self.currentTrack = state
              self.currentTime = state.currentTime
              self.duration = state.duration
              self.volume = state.volume
              self.repeatMode = state.repeatMode
              self.isShuffled = state.isShuffled
              self.likeStatus = state.likeStatus

              if state.title.isEmpty && state.artist.isEmpty && state.duration == 0 {
                  self.engineState = .idle
              } else if state.isPlaying {
                  self.engineState = .playing
              } else if state.duration > 0 && state.currentTime >= (state.duration - 0.5) {
                  self.engineState = .ended
              } else {
                  self.engineState = .paused
              }
          }
          .store(in: &cancellables)
  }

  public func markEnded() {
      self.engineState = .ended
  }
  ```

---

## 4. Test Suite Baseline

- `./Tests/run_all_tests.sh` execution result:
  `ALL TEST SUITES PASSED CLEANLY (18/18 GREEN)`
  Exit code: `0`
- Zero regression on existing test suites (Suites 1 through 18).

---

## 5. Required Actions for Worker M2

1. In `YouTubeMusicNative/Services/PlayerService.swift`:
   - Fix seek clamping math on line 206 so seeking above `duration` clamps to `duration`.
   - Update `bindWebViewBridge()` to assign `.idle` when `currentTrack` is empty, and `.ended` when `currentTime >= duration` on paused/stopped tracks.
   - Add `public func markEnded() { self.engineState = .ended }`.
2. Re-run `./Tests/run_all_tests.sh` to confirm zero regression.
3. Notify challenger for re-verification.
