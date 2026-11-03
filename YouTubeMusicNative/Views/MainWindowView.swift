import SwiftUI
import AppKit

public struct MainWindowView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var catalog = CatalogService.shared

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        ZStack {
            // Layer 0: Dynamic Fluid Aurora Mesh Backdrop
            FluidAuroraMeshView(isPlaying: appState.currentTrack.isPlaying)
                .zIndex(0)

            // Layer 1: Native Apple Music Split Layout
            HStack(spacing: 0) {
                // Left Apple Music Sidebar
                NativeSidebarView(appState: appState)
                    .frame(width: 210)
                    .zIndex(2)

                Divider()
                    .background(Color.white.opacity(0.08))

                // Right Content Canvas
                ZStack {
                    if catalog.activeSection == .webView {
                        // Full Web Client View (for Google Sign In and web features)
                        WebViewRepresentable(webView: WebViewManager.shared.webView, isZenMode: false)
                            .allowsHitTesting(true)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        // 100% Native SwiftUI Apple Music Content Canvas
                        NativeCatalogView(appState: appState)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        // Headless background player webview to maintain unbroken audio streaming
                        WebViewRepresentable(webView: WebViewManager.shared.webView, isZenMode: false)
                            .allowsHitTesting(false)
                            .frame(width: 1, height: 1)
                            .opacity(0.001)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .zIndex(1)
            }
            .zIndex(1)

            // Layer 2: Apple Music Liquid Glass Bottom Player Bar
            VStack {
                Spacer()
                AppleMusicPlayerBarView(appState: appState)
            }
            .zIndex(10)

            // Layer 3: Raycast In-Window Quick Search Palette Overlay (⌘K)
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
        .background(Color(red: 0.04, green: 0.04, blue: 0.05))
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
        .animation(.easeInOut(duration: 0.22), value: catalog.activeSection)
    }
}
