# Milestone 2: Kaset-Style ViewModels & PlayerService (R2) — Challenger 2 Report

## 1. Observation

### Verification of Existing Suites
- Executed `./Tests/run_all_tests.sh`:
  - 18 of 18 test suites passed cleanly with exit code 0.
  - Zero regressions on existing suites (Suite 1 through Suite 18, including Milestone 14 comprehensive E2E 111/111 assertions).

### Empirical Stress Test Harness
- Implemented and executed `Tests/EmpiricalTests/Milestone2Challenger2AdversarialSuite.swift`:
  - Covered all 4 milestone mandate areas:
    - Suite 1: `SearchViewModel` concurrent query flood (50 queries) & in-flight cancellation.
    - Suite 2: `PlayerService` high-frequency playback state transitions (200 concurrent operations), volume/seek/queue clamping, and deadlock freedom.
    - Suite 3: `HomeViewModel` corrupted `UserDefaults` cache injection across 5 distinct corruption formats.
    - Suite 4: `LibraryViewModel` concurrency stress across 50 rapid authentication flips.
  - Results: 68 of 68 assertions passed cleanly (`VERDICT: PASS`) under `@MainActor` dispatch.

### Discovered Vulnerabilities & Bugs (Empirically Reproduced)

#### Finding 1 (CRITICAL): `PlayerService` missing `@MainActor` causes crash (WebKit `EXC_BREAKPOINT` / SIGKILL 137) when initialized off the main thread.
- **Location**: `YouTubeMusicNative/Services/PlayerService.swift:25, 41`
- **Code**:
  ```swift
  public final class PlayerService: ObservableObject {
      public static let shared = PlayerService()
      ...
      private let webViewManager = WebViewManager.shared
  ```
- **Observed Behavior**:
  - `PlayerService` is NOT marked `@MainActor`, unlike `HomeViewModel`, `SearchViewModel`, and `LibraryViewModel`.
  - When `PlayerService.shared` is lazily initialized from any background cooperative thread or detached Task (e.g., `Task.detached { _ = PlayerService.shared }`), `WebViewManager.shared` is initialized on that background thread.
  - `WebViewManager` instantiates `WKWebView` on a non-main thread, causing Apple's WebKit runtime to crash immediately:
    ```text
    * thread #7, name = 'Task 1', queue = 'com.apple.root.default-qos.cooperative', stop reason = EXC_BREAKPOINT (code=1, subcode=0x1af40f43c)
    frame #0: 0x00000001af40f43c WebKit`WebKit::lockdownModeObservers() + 116
    WebKit`WebKit::lockdownModeObservers:
    -> 0x1af40f43c <+116>: brk #0xbb08
    ```
  - Command output: `Command exited with code 137.`
  - **Reproduction**:
    ```bash
    cat << 'EOF' > /tmp/repro_crash.swift
    import Foundation
    import YouTubeMusicNative
    @main struct Repro {
        static func main() async {
            let t = Task.detached { _ = PlayerService.shared }
            await t.value
        }
    }
    EOF
    DERIVED_DATA=$(ls -d /Users/tarungs/Library/Developer/Xcode/DerivedData/YouTubeMusicNative-*/Build/Products/Debug 2>/dev/null | head -n 1)
    DYLIB="$DERIVED_DATA/YouTubeMusicNative.app/Contents/MacOS/YouTubeMusicNative.debug.dylib"
    RPATH="$DERIVED_DATA/YouTubeMusicNative.app/Contents/MacOS"
    swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" /tmp/repro_crash.swift -o /tmp/repro_crash_bin
    /tmp/repro_crash_bin
    # Result: Exits with code 137 (SIGKILL / EXC_BREAKPOINT)
    ```

#### Finding 2 (MEDIUM): `SearchViewModel.clearSearch()` does not cancel in-flight `searchTask` and leaves `isSearching == true`.
- **Location**: `YouTubeMusicNative/ViewModels/SearchViewModel.swift:244-258`
- **Code**:
  ```swift
  public func clearSearch() {
      query = ""
      suggestions = []
      clearResults()
  }
  ```
- **Observed Behavior**:
  - `clearSearch()` resets `query` and clears local result arrays, but DOES NOT call `searchTask?.cancel()` nor set `self.isSearching = false`.
  - If a network request is in-flight when `clearSearch()` is called, `isSearching` remains `true`.
  - When the late in-flight network request finishes, it overwrites the cleared search results with the stale query's results.
  - **Reproduction**:
    ```bash
    cat << 'EOF' > /tmp/repro_search_leak.swift
    import Foundation
    import YouTubeMusicNative
    @main struct Repro {
        static func main() async {
            await MainActor.run {
                let vm = SearchViewModel.shared
                vm.commitSearch(query: "SlowQuery")
            }
            try? await Task.sleep(nanoseconds: 10_000_000)
            await MainActor.run {
                let vm = SearchViewModel.shared
                vm.clearSearch()
                assert(vm.isSearching == false, "BUG: isSearching is true after clearSearch()!")
            }
        }
    }
    EOF
    # Result: Assertion failure (isSearching is true)
    ```

#### Finding 3 (MEDIUM): `LibraryViewModel.fetchLibrary()` lacks post-await `isSignedIn` guard, wiping fallback playlists if user signs out during fetch.
- **Location**: `YouTubeMusicNative/ViewModels/LibraryViewModel.swift:26-47`
- **Code**:
  ```swift
  public func fetchLibrary() async {
      guard AuthManager.shared.isSignedIn else {
          self.loadFallbackLibrary()
          self.isLoading = false
          self.errorMessage = nil
          return
      }
      ...
      let (liked, lists, hist) = await (fetchedLiked, fetchedPlaylists, fetchedHistory)

      self.likedTracks = liked.isEmpty ? CatalogService.shared.likedTracks : liked
      self.playlists = lists
      self.historyTracks = hist
      self.isLoading = false
  }
  ```
- **Observed Behavior**:
  - `fetchLibrary()` checks `AuthManager.shared.isSignedIn` before launching concurrent network requests, but DOES NOT check `isSignedIn` after the `await`.
  - If a user signs out while the network requests are awaiting InnerTube responses, upon completion `self.playlists = lists` sets `playlists` to empty arrays (`[]`), wiping out the curated fallback library and leaving guest users with an empty screen.
  - **Reproduction**:
    ```bash
    cat << 'EOF' > /tmp/repro_auth_race.swift
    import Foundation
    import YouTubeMusicNative
    @main struct Repro {
        static func main() async {
            await MainActor.run { AuthManager.shared.isSignedIn = true }
            let t = Task { @MainActor in await LibraryViewModel.shared.fetchLibrary() }
            await MainActor.run { AuthManager.shared.isSignedIn = false }
            await t.value
            await MainActor.run {
                assert(!LibraryViewModel.shared.playlists.isEmpty, "BUG: playlists wiped to 0 when signed out during fetch!")
            }
        }
    }
    EOF
    # Result: Assertion failure (playlists count is 0)
    ```

---

## 2. Logic Chain

1. *From WebKit Concurrency Invariant*: AppKit and WebKit mandate that all `WKWebView` and WebKit data store objects be accessed exclusively on the main thread (`@MainActor`). In `PlayerService.swift`, missing `@MainActor` allows `PlayerService.shared` to be initialized on arbitrary worker threads. This directly causes `WebViewManager.shared` to instantiate `WKWebView` on thread #7, triggering WebKit's fatal assertion `WebKit::lockdownModeObservers() + 116` (`brk #0xbb08`).
2. *From Search Cancellation Lifecycle*: An active search begins by spawning an asynchronous `searchTask`. If a user clears the search via `clearSearch()`, user intent is to abort the query. Omitting `searchTask?.cancel()` and omitting `isSearching = false` allows the cancelled query's asynchronous continuation to complete and overwrite `self.searchResults`.
3. *From Authentication State Invariant*: In guest mode (`isSignedIn == false`), `LibraryViewModel` must guarantee fallback content (`playlists.count >= 2`). If a fetch initiated during authentication finishes after the user signs out, failing to re-verify `isSignedIn` post-await causes `self.playlists` to be set to `lists` (empty), violating the guest fallback invariant.

---

## 3. Caveats
- WebKit headless JavaScript playback commands (`#movie_player.loadVideoById`, `seekTo`, `setVolume`) were verified through JS string evaluation dispatching to `evaluateScript`, but actual audio output from YouTube Music requires an active web session with valid media codecs in an active window.
- The 18 pre-existing test suites in `./Tests/run_all_tests.sh` execute sequentially on the main thread, which is why Finding 1 (off-main-thread lazy initialization crash) was not caught by the legacy test runner.

---

## 4. Conclusion
**Verdict: REQUEST_CHANGES**

Milestone 2 implementation is structurally sound and passes all baseline test suites (18/18 green). However, adversarial stress testing uncovered three concrete, reproducible defects:
1. **Critical Crash**: `PlayerService` crashes with SIGKILL 137 if initialized on a background thread.
2. **Medium Flaw**: `SearchViewModel.clearSearch()` fails to cancel in-flight tasks and leaves `isSearching == true`.
3. **Medium Flaw**: `LibraryViewModel.fetchLibrary()` wipes out guest fallback playlists if sign-out occurs during fetch.

### Actionable Remediation:
1. **`PlayerService.swift`**: Add `@MainActor` attribute:
   ```swift
   @MainActor
   public final class PlayerService: ObservableObject { ... }
   ```
2. **`SearchViewModel.swift`**: In `clearSearch()`, cancel task and reset search state:
   ```swift
   public func clearSearch() {
       searchTask?.cancel()
       searchTask = nil
       isSearching = false
       query = ""
       suggestions = []
       clearResults()
   }
   ```
3. **`LibraryViewModel.swift`**: In `fetchLibrary()`, add post-await check:
   ```swift
   let (liked, lists, hist) = await (fetchedLiked, fetchedPlaylists, fetchedHistory)
   guard AuthManager.shared.isSignedIn else {
       self.loadFallbackLibrary()
       self.isLoading = false
       return
   }
   ```

---

## 5. Verification Method

To verify these findings and their subsequent fixes:
1. **Off-Main-Thread Initialization**:
   ```bash
   swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" /tmp/repro_crash.swift -o /tmp/repro_crash_bin
   /tmp/repro_crash_bin
   ```
   *Current*: Crashes with code 137. *Expected after fix*: Exits cleanly with code 0.
2. **Search Cancellation**:
   ```bash
   swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" /tmp/repro_search_leak.swift -o /tmp/repro_search_leak_bin
   /tmp/repro_search_leak_bin
   ```
   *Current*: Assertion failure (`isSearching == true`). *Expected after fix*: Exits cleanly with code 0.
3. **Auth State Race**:
   ```bash
   swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" /tmp/repro_auth_race.swift -o /tmp/repro_auth_race_bin
   /tmp/repro_auth_race_bin
   ```
   *Current*: Assertion failure (`playlists.isEmpty`). *Expected after fix*: Exits cleanly with code 0.
4. **Milestone 2 Adversarial Stress Suite**:
   ```bash
   swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
     Tests/EmpiricalTests/Milestone2Challenger2AdversarialSuite.swift -o /tmp/m2_challenger2_runner
   /tmp/m2_challenger2_runner
   ```
   *Expected*: 68/68 assertions pass cleanly.
5. **Full Regression Suite**:
   ```bash
   ./Tests/run_all_tests.sh
   ```
   *Expected*: All 18 suites pass cleanly (100% green).
