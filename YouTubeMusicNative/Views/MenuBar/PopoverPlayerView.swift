import SwiftUI

/// Backward-compatibility wrapper for legacy test suites and views.
/// Delegates directly to `MenuBarPopoverView`.
public struct PopoverPlayerView: View {
    @ObservedObject var appState: AppState

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        MenuBarPopoverView(appState: appState)
    }
}
