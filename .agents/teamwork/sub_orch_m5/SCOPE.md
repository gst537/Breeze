# Scope: Milestone 5 - Active Menu Bar Status Item & Popover Card (R5)

## Architecture
- `MenuBarStatusController.swift`:
  - Singleton `MenuBarStatusController.shared` managing macOS status bar item.
  - Active animated sound-wave indicator displayed when `appState.currentTrack.isPlaying`.
  - Coordinates `NSPopover` anchored to the status bar button displaying `MenuBarPopoverView`.
  - Context menu on secondary click (Play/Pause, Next, Previous, Open App, Quit).
- `MenuBarPopoverView.swift`:
  - Apple Music-grade popover card layout:
    - High-res album artwork with ambient drop shadow / glow.
    - Track title (with marquee or clean truncation), artist, and album.
    - Scrubber bar with elapsed and remaining time.
    - Full transport controls: shuffle, previous, hero play/pause, next, repeat.
    - Volume slider with speaker icons.
    - Keyboard shortcut hint and Quit button.
- Backward-Compatibility Invariant:
  - Preserve `PopoverPlayerView.swift` and `StatusItemView.swift` with identical public initializers and properties so existing test suites (Suites 2, 3, 4, 5, 7) compile and pass with 0 regressions.

## Code Layout Ownership
- `YouTubeMusicNative/Views/MenuBar/MenuBarStatusController.swift`
- `YouTubeMusicNative/Views/MenuBar/MenuBarPopoverView.swift`
- `YouTubeMusicNative/Views/MenuBar/PopoverPlayerView.swift`
- `YouTubeMusicNative/Views/MenuBar/StatusItemView.swift`
