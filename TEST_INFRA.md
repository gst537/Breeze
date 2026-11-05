# Comprehensive Test Infrastructure Specification (TEST_INFRA.md)

**Project**: YouTubeMusicNative Architectural Transformation  
**Location**: `/Users/tarungs/PERSONAL/Youtube_Music/TEST_INFRA.md`  
**Target Platform**: macOS 13.0+ (Ventura, Sonoma, Sequoia)  
**Toolchain**: Xcode 16.0+, Swift 5.9+, `xcodegen`, `xcodebuild`, `swiftc`  
**Execution Harness**: `./Tests/run_all_tests.sh`  

---

## 1. Executive Overview

This document specifies the end-to-end (E2E) empirical test infrastructure for `YouTubeMusicNative`. The test framework adheres to a **4-tier opaque-box verification methodology** designed to guarantee architectural integrity, functional correctness, boundary resilience, cross-feature coherence, and real-world stability across all features enumerated in `PROJECT.md` § Feature Inventory (Requirements R1 through R6).

### Key Architectural Invariants
1. **Opaque-Box Testing**: Tests validate observable public contracts, cryptographic digests, decoded payloads, layout geometry, state transitions, and AppKit/SwiftUI hosting behaviors without coupling to hidden private implementation details.
2. **Empirical Execution**: Every assertion is executed as a standalone compiled Swift binary linked against the debug dynamic library or compiled natively via `swiftc`. Facade tests that unconditionally pass without exercising real execution paths are strictly prohibited.
3. **Deterministic Oracles**: Every test case derives expected values from authoritative mathematical definitions (e.g. Bézier curvature constants $\kappa \approx 0.5522847498$), cryptographic standards (RFC 3174 SHA-1 for `SAPISIDHASH`), or official InnerTube REST API response schemas.
4. **Zero-Regression Safeguard**: Suite 1 through 17 baseline tests must maintain 100% green status alongside newly introduced E2E empirical suites.

---

## 2. Test Runner Execution & Toolchain

### 2.1 The Two-Phase Build & Link Architecture

The primary verification script is located at `./Tests/run_all_tests.sh`. It executes in three distinct phases:

```
[Phase 1: Project Generation]
    xcodegen generate  --> Regenerates YouTubeMusicNative.xcodeproj from project.yml

[Phase 2: Framework Compilation]
    xcodebuild -scheme YouTubeMusicNative -configuration Debug build -quiet
    --> Emits YouTubeMusicNative.debug.dylib and Swift module interfaces in DerivedData

[Phase 3: Sequential Empirical Execution]
    Suite 1:  Direct swiftc compilation of explicit source list (Static Source Trap)
    Suites 2-17: Dynamic linkage against YouTubeMusicNative.debug.dylib (-I $DERIVED_DATA $DYLIB)
    Suite 18: Milestone 14 Comprehensive E2E Empirical Suite (4-Tier Verification Matrix)
```

### 2.2 Suite 1 Compilation Constraint ("The Static Source Trap")
Unlike Suites 2–18 which dynamically link against `$DYLIB` (where Xcode's directory glob automatically incorporates newly created Swift files), **Suite 1 (`Milestone 2 Empirical Tests`) compiles an explicit, hardcoded list of source files** via `swiftc -parse-as-library`.
- **Constraint**: If any file referenced in lines 27–67 of `Tests/run_all_tests.sh` is deleted or renamed, or if any existing file references newly introduced types not present in that explicit argument list, Suite 1 will immediately abort with a compilation error.
- **Rule**: Implementers and test authors must keep lines 27–67 of `Tests/run_all_tests.sh` synchronized with any new or modified files.

---

## 3. Four-Tier Opaque-Box Testing Methodology

```
+-----------------------------------------------------------------------+
|  Tier 4: Real-World Scenarios                                          |
|  - Guest Onboarding, Auth Session Handoff, Full Playback & Scrubbing   |
+-----------------------------------------------------------------------+
                                    |
+-----------------------------------------------------------------------+
|  Tier 3: Cross-Feature Combinations                                    |
|  - Auth Sync -> InnerTube -> ViewModels -> UI -> Island -> Menu Bar   |
+-----------------------------------------------------------------------+
                                    |
+-----------------------------------------------------------------------+
|  Tier 2: Boundary & Corner Cases                                      |
|  - Zero/Extreme Values, Missing Fields, Malformed LRC, Race Conditions  |
+-----------------------------------------------------------------------+
                                    |
+-----------------------------------------------------------------------+
|  Tier 1: Feature Coverage (Isolated Happy Path)                        |
|  - >=5 Test Cases per Feature across R1 through R6                     |
+-----------------------------------------------------------------------+
```

### Tier 1: Feature Coverage (Isolated Happy Path)
- **Goal**: Minimum 5 dedicated test cases per feature verifying baseline functionality against documented specifications.
- **Scope**: Features 1 through 22 from `PROJECT.md` § Feature Inventory.
- **Isolation**: Each test operates on a self-contained instance or mock environment, with state cleanups between assertions.

### Tier 2: Boundary & Corner Cases
- **Goal**: Verify robustness under stress, limits, corrupted data, and extreme boundary conditions.
- **Coverage**:
  - Empty, whitespace, or nil tokens (`SAPISID`, search queries, lyrics text).
  - Extreme numeric inputs (timestamps: 0, Int.max; volume: -1.0, 2.5, NaN; durations: 0.0, 999999.0).
  - Malformed payloads (missing InnerTube renderers, corrupted LRC timestamp formatting).
  - Geometry degenerate bounds ($0 \times 0$ rects, oversized corner radii exceeding frame dimensions).
  - Rapid concurrency (50 rapid hover enter/exit events, rapid popover toggles).

### Tier 3: Cross-Feature Combinations
- **Goal**: Validate pairwise and multi-feature interaction contracts across subsystem boundaries.
- **Interaction Matrix**:
  1. `CookieSyncManager` $\leftrightarrow$ `YTMusicClient`: Dynamic insertion of `Authorization: SAPISIDHASH` upon cookie change.
  2. `YTMusicClient` $\leftrightarrow$ `HomeViewModel` / `SearchViewModel`: Model parsing and reactive state dispatch.
  3. `SearchViewModel` $\leftrightarrow$ `InPageSearchView`: Live autocomplete flyout and segmented results rendering.
  4. `InPageSearchView` $\leftrightarrow$ `PlayerService`: Track selection triggering headless playback state machine.
  5. `PlayerService` $\leftrightarrow$ `DynamicIslandWindowController`: State transitions driving island auto-show and mini-EQ waveform.
  6. `PlayerService` $\leftrightarrow$ `MenuBarStatusController`: Playback state animating the menu bar sound-wave indicator.
  7. `DynamicIsland` $\leftrightarrow$ `NotchShape`: Morphing from attached concave shoulder fillets to detached convex floating card while enforcing $\ge 6.0\text{pt}$ camera notch clearance.
  8. `MenuBarPopoverView` $\leftrightarrow$ `PlayerService`: Scrubber dragging and volume adjustment bi-directionally synchronizing state.

### Tier 4: Real-World Scenarios
- **Goal**: Exercise complete end-to-end user journeys that simulate actual daily listening patterns.
- **Scenarios**:
  - **Scenario 1 (Guest First-Launch)**: Launch app without cookies, verify fallback guest catalog, search for a song, initiate playback, verify Dynamic Island and Menu Bar react.
  - **Scenario 2 (Authenticated Library & Liked Music Flow)**: Cookie arrival triggers `isAuthenticated = true`, `LibraryViewModel` retrieves user playlists and liked songs (`VLLM`), and enqueues next items.
  - **Scenario 3 (Deep Playback Lifecycle with Synchronized Lyrics & Dynamic Island)**: Track playback starts, island expands on hover, user pins to expanded mode, lyrics drawer highlights current timestamped lyric line, user scrubs scrubber and lyrics re-align, track finishes and advances queue.
  - **Scenario 4 (Headless Background Audio & Multi-Monitor Workspace)**: Main window closes, playback continues seamlessly, menu bar active sound-wave reflects playback, popover controls track, screen resolution change triggers notch geometry adaptation without crashing.

---

## 4. Feature Inventory & Test Coverage Mapping

| Feature ID | Feature Name | Tier 1 (Happy Path) | Tier 2 (Boundary/Corner) | Tier 3 (Cross-Feature) | Tier 4 (Real-World) |
|---|---|---|---|---|---|
| **F1** | WebKit Cookie Sync (`CookieSyncManager`) | 5 test cases | 5 test cases | Pairs with F3, F8 | In Scenario 2 |
| **F2** | Cryptographic SAPISIDHASH Header | 5 test cases | 5 test cases | Pairs with F1, F3 | In Scenario 2 |
| **F3** | InnerTube Direct HTTP Client (`YTMusicClient`) | 5 test cases | 5 test cases | Pairs with F4, F6, F7 | In Scenarios 1, 2 |
| **F4** | Codable InnerTube Models & Parsers | 5 test cases | 5 test cases | Pairs with F3, F6 | In Scenarios 1, 3 |
| **F5** | Synchronized & Plain Lyrics Engine | 5 test cases | 5 test cases | Pairs with F9, F15 | In Scenario 3 |
| **F6** | Kaset-Style HomeViewModel | 5 test cases | 5 test cases | Pairs with F3, F9 | In Scenario 1 |
| **F7** | Kaset-Style SearchViewModel | 5 test cases | 5 test cases | Pairs with F10, F11 | In Scenarios 1, 2 |
| **F8** | Kaset-Style LibraryViewModel | 5 test cases | 5 test cases | Pairs with F1, F3 | In Scenario 2 |
| **F9** | Unified PlayerService State Machine | 5 test cases | 5 test cases | Pairs with F15, F17 | In Scenarios 1, 3, 4 |
| **F10** | In-Page Apple Music Search Canvas | 5 test cases | 5 test cases | Pairs with F7, F11 | In Scenario 1 |
| **F11** | Live Autocomplete Flyout & Segments | 5 test cases | 5 test cases | Pairs with F7, F10 | In Scenario 1 |
| **F12** | Raycast ⌘K Modal Decoupling | 5 test cases | 5 test cases | Pairs with F10 | In Scenario 1 |
| **F13** | NotchShape Bézier Curvature Math | 5 test cases | 5 test cases | Pairs with F14, F15 | In Scenario 3 |
| **F14** | Dynamic Island Hardware Clearance ($\ge 6\text{pt}$) | 5 test cases | 5 test cases | Pairs with F13, F16 | In Scenario 3 |
| **F15** | Liquid Glass & Waveform Polish | 5 test cases | 5 test cases | Pairs with F9, F13 | In Scenario 3 |
| **F16** | DynamicIslandWindowController Updates | 5 test cases | 5 test cases | Pairs with F14, F15 | In Scenario 4 |
| **F17** | Active Menu Bar Sound-Wave Status Item | 5 test cases | 5 test cases | Pairs with F9, F18 | In Scenarios 1, 4 |
| **F18** | MenuBarPopoverView Player Card | 5 test cases | 5 test cases | Pairs with F9, F17 | In Scenario 4 |
| **F19** | Popover & Status Backward Compatibility | 5 test cases | 5 test cases | Pairs with F17, F18 | In Baseline Suites |
| **F20** | Test Suite Source Synchronization | 5 test cases | 5 test cases | Pairs with Suite 1 | In All Suites |
| **F21** | Full Empirical Regression Verification | 17 baseline suites | All edge suites | All suites combined | Full Runner |
| **F22** | Release Build & /Applications Install | 5 test cases | 5 test cases | Pairs with Scripts | In Production |

---

## 5. Authoritative Oracles & Test Derivation

For every test case, assertions compare runtime outputs against independent, authoritative oracles:

### 5.1 Cryptographic Oracle: RFC 3174 SHA-1
- **Source**: Native `CryptoKit.Insecure.SHA1`.
- **Standard**: FIPS PUB 180-1 / RFC 3174.
- **Test Vector**:
  $$\text{Input: } \texttt{"1700000000 test\_sapisid\_12345 https://music.youtube.com"}$$
  $$\text{Expected Digest: } \texttt{"5c46b5a1cfdf62bbfddcf436a5c2d30807bce256"}$$
  $$\text{Expected Header: } \texttt{"SAPISIDHASH 1700000000\_5c46b5a1cfdf62bbfddcf436a5c2d30807bce256"}$$

### 5.2 Geometric Oracle: Cubic Bézier Curvature Constants
- **Source**: Standard Computer Graphics Arc Approximation Formula.
- **Factor**: $\kappa = \frac{4(\sqrt{2}-1)}{3} \approx 0.5522847498307936$.
- **Invariants**:
  - Concave shoulder transition: Tangent at $y = 0$ is $(1, 0)$ or $(-1, 0)$; tangent at vertical edge is $(0, 1)$.
  - Detached notch clearance: $\Delta y = (\text{screen.maxY} - \text{notchHeight}) - (\text{frame.y} + \text{frame.height}) \ge 6.0\text{pt}$.

### 5.3 InnerTube Model Schema Oracle
- **Source**: YouTube Music InnerTube Web Remix API Specification.
- **Key Renderer Schemas**:
  - `sectionListRenderer` $\to$ `musicCarouselShelfRenderer` $\to$ `CatalogShelf`
  - `musicResponsiveListItemRenderer` $\to$ `CatalogTrack`
  - `musicTwoRowItemRenderer` $\to$ `CatalogCard`
  - `playlistPanelRenderer` $\to$ `PlaybackQueuePayload`

---

## 6. Verification Commands & Execution Guide

### Running the Entire Empirical Verification Suite
```bash
./Tests/run_all_tests.sh
```

### Running the Milestone 14 E2E Suite Standalone
```bash
DERIVED_DATA=$(ls -d /Users/tarungs/Library/Developer/Xcode/DerivedData/YouTubeMusicNative-*/Build/Products/Debug 2>/dev/null | head -n 1)
DYLIB="$DERIVED_DATA/YouTubeMusicNative.app/Contents/MacOS/YouTubeMusicNative.debug.dylib"
RPATH="$DERIVED_DATA/YouTubeMusicNative.app/Contents/MacOS"

swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone14E2ETestSuite.swift -o /tmp/m14_e2e_tests
/tmp/m14_e2e_tests
```

### Expected Output
- Exit code: `0`
- Zero failed assertions (`0 Failures`).
- Terminal summary reporting 100% green status across all suites.
