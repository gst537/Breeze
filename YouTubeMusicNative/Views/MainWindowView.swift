import SwiftUI
import AppKit

public struct MainWindowView: View {
    @ObservedObject var appState: AppState

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        ZStack {
            // Layer 0: Always-alive WebKit player engine
            WebViewRepresentable(webView: WebViewManager.shared.webView)
                .opacity(appState.isZenMode ? 0.0 : 1.0)
                .allowsHitTesting(!appState.isZenMode)

            // Layer 1: Native Zen Stage
            if appState.isZenMode {
                ZenStageView(appState: appState)
                    .transition(.opacity)
            }

            // Layer 2: Raycast In-Window Modal Overlay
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
        .frame(minWidth: 800, minHeight: 600)
        .background(Color(red: 0.03, green: 0.03, blue: 0.04))
        .animation(.spring(response: 0.32, dampingFraction: 0.8), value: appState.isZenMode)
        .animation(.spring(response: 0.28, dampingFraction: 0.82), value: appState.isQuickSearchPresented)
    }
}

