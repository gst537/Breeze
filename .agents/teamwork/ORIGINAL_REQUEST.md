# Original User Request

## Initial Request — 2026-11-05T14:53:21Z

Execute the approved architectural transformation plan (file:///Users/tarungs/.gemini/antigravity/brain/9d25ac9a-bc37-4563-98e0-c79c509901f1/innertube_and_notch_architecture_plan.md) to re-architect YouTubeMusicNative with a direct Swift InnerTube API client, Kaset-identical view models, NotchKit-grade Dynamic Island bezier curvature, active menu bar sound-wave status item, and in-page Apple Music search.

Working directory: /Users/tarungs/PERSONAL/Youtube_Music
Integrity mode: development

## Requirements

### R1. Direct Swift InnerTube API Client & Auth Bridge
Implement `YTMusicClient.swift` directly communicating with `https://music.youtube.com/youtubei/v1/` endpoints (`browse`, `search`, `next`, `player`). Provide shared cookie synchronization from `WKWebsiteDataStore.default().httpCookieStore` and generate the `SAPISIDHASH` authorization header (`SHA1(timestamp + " " + sapisid + " " + origin)`). Implement typed Swift Codable models and parsers for home sections, quick picks, search results, and synchronized lyrics.

### R2. Kaset-Style ViewModels & View Migration
Implement `HomeViewModel.swift`, `SearchViewModel.swift`, and `LibraryViewModel.swift` querying `YTMusicClient` directly. Implement `PlayerService.swift` as a unified state machine driving the headless WebKit playback engine (`#movie_player.loadVideoById`, volume, seeking, queue synchronization).

### R3. In-Page Apple Music Search (Removing Raycast ⌘K Modal)
Remove the floating ⌘K Raycast modal overlay. Implement an integrated native `InPageSearchView.swift` in the main window toolbar and sidebar with instant autocomplete suggestions from InnerTube and segmented result grids (Songs, Albums, Artists).

### R4. NotchKit-Grade Dynamic Island Overhaul
Implement `NotchShape.swift` with mathematical morphing bezier curves (concave upper shoulders matching MacBook bezel radius, convex bottom corners). Polish `DynamicIslandView.swift` with liquid glass materials, live artwork with glow, real-time mini-EQ waveform, fluid spring animations, and robust multi-monitor tracking in `DynamicIslandWindowController.swift`.

### R5. Active Menu Bar Status Item & Popover Card
Implement `MenuBarStatusController.swift` with an active animated mini sound-wave indicator in the macOS menu bar when music is playing. Implement `MenuBarPopoverView.swift` as an Apple Music-grade popover card displaying high-res album artwork, track title, artist, transport controls, and volume slider on status item click.

### R6. Verification & Installation
Verify that all empirical test suites in `./Tests/run_all_tests.sh` pass cleanly with exit code 0. Rebuild the release binary and install to `/Applications/YT Music.app`.

## Acceptance Criteria
- [ ] Direct Swift InnerTube client successfully queries YouTube Music endpoints (`browse`, `search`, `next`) with valid headers.
- [ ] `HomeViewModel` and `SearchViewModel` drive native SwiftUI feeds with real YouTube Music content.
- [ ] In-page search replaces the Raycast ⌘K modal with live autocomplete.
- [ ] Dynamic Island utilizes `NotchShape` bezier curves for smooth hardware notch morphing.
- [ ] Active animated sound-wave indicator renders in the macOS menu bar and opens a popover player card.
- [ ] `./Tests/run_all_tests.sh` passes cleanly (100% green).
- [ ] Release binary installs cleanly to `/Applications/YT Music.app` and runs stably.
