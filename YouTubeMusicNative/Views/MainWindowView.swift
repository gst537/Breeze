import SwiftUI
import AppKit

public struct MainWindowView: View {
    @ObservedObject var appState: AppState

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        ZStack {
            // Layer 0: Dynamic Fluid Aurora Mesh Backdrop
            FluidAuroraMeshView(isPlaying: appState.currentTrack.isPlaying)
                .zIndex(0)

            // Layer 1: Apple Music Desktop Shell (Top Bar + Responsive Catalog)
            VStack(spacing: 0) {
                // Native Apple Music Frosted Header
                AppleMusicTopBarView(appState: appState)
                    .zIndex(10)

                // Responsive YouTube Music Web Catalog
                WebViewRepresentable(webView: WebViewManager.shared.webView, isZenMode: false)
                    .allowsHitTesting(true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .zIndex(5)
            }
            .zIndex(1)

            // Layer 2: Raycast In-Window Quick Search Palette Overlay
            if appState.isQuickSearchPresented {
                QuickSearchModalView(appState: appState)
                    .transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.97)),
                            removal: .opacity.combined(with: .scale(scale: 0.97))
                        )
                    )
                    .zIndex(100)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.03, green: 0.03, blue: 0.04))
        .background(
            Group {
                Button("") { appState.toggleQuickSearch() }
                    .keyboardShortcut("k", modifiers: .command)
                    .opacity(0)
                Button("") { DynamicIslandWindowController.shared.toggle() }
                    .keyboardShortcut("i", modifiers: [.command, .option])
                    .opacity(0)
                Button("") { appState.toggleMiniPlayer() }
                    .keyboardShortcut("m", modifiers: [.command, .option])
                    .opacity(0)
            }
        )
        .animation(.spring(response: 0.28, dampingFraction: 0.82), value: appState.isQuickSearchPresented)
    }
}
