# Scope: Milestone 3 - Native In-Page Apple Music Search (R3)

## Architecture
- `InPageSearchView.swift`:
  - Renders directly in main window canvas when `appState.activeSection == .search`.
  - Apple Music-grade frosted search bar with instant autocomplete flyout (from `SearchViewModel.shared.suggestions`).
  - Scope pills: All, Songs, Albums, Artists, Playlists (binding to `SearchViewModel.shared.selectedScope`).
  - Empty-state discovery view: recent searches, pinned shortcuts, genre cards.
  - Segmented result grids:
    - Top Result hero card with artwork and instant play.
    - Songs table with index, artwork, title, artist, duration, and play action.
    - Albums horizontal carousel/grid.
    - Artists circular avatars grid.
    - Playlists grid.
- `MainWindowView.swift`:
  - Displays `InPageSearchView` in the main content area when `activeSection == .search`.
  - Decouples center floating modal overlay `QuickSearchModalView` from foreground presentation.
  - `⌘K` hotkey navigates seamlessly to `activeSection = .search`.
- Compatibility Invariant:
  - Preserve `QuickSearchModalView.swift`, `QuickSearchWindowController.swift`, `QuickSearchManager.swift`, and `appState.isQuickSearchPresented` intact to ensure zero regression across test suites.

## Code Layout Ownership
- `YouTubeMusicNative/Views/Search/InPageSearchView.swift`
- `YouTubeMusicNative/Views/MainWindowView.swift`
- `YouTubeMusicNative/Views/Sidebar/NativeSidebarView.swift` (or toolbar search entry)
