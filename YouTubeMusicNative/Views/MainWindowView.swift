import SwiftUI
import AppKit

public struct MainWindowView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var catalog = CatalogService.shared
    @ObservedObject var authManager = AuthManager.shared

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        ZStack {
            // Layer 0: Headless Audio Streaming Engine (Always active in background, 100% invisible)
            WebViewRepresentable(webView: WebViewManager.shared.webView)
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
                .opacity(0.0001)
                .zIndex(0)

            // Layer 0.5: Dynamic Fluid Aurora Mesh Backdrop
            FluidAuroraMeshView(isPlaying: appState.currentTrack.isPlaying)
                .zIndex(0.5)

            // Layer 1: Native Apple Music Split Layout (100% Native SwiftUI)
            HStack(spacing: 0) {
                // Left Apple Music Sidebar
                NativeSidebarView(appState: appState)
                    .frame(width: 210)
                    .zIndex(2)

                Divider()
                    .background(Color.white.opacity(0.08))

                // Right Content Canvas
                HStack(spacing: 0) {
                    NativeCatalogView(appState: appState)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    if appState.isLyricsDrawerPresented {
                        NativeLyricsDrawerView(appState: appState, onClose: {
                            appState.toggleLyricsDrawer()
                        })
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                        .zIndex(5)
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

            // Layer 4: Fullscreen Apple Music Now Playing Split Stage
            if appState.isFullscreenStagePresented {
                AppleMusicFullscreenStageView(appState: appState, onDismiss: {
                    appState.toggleFullscreenStage()
                })
                .transition(
                    .asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.96)),
                        removal: .opacity.combined(with: .scale(scale: 0.96))
                    )
                )
                .zIndex(200)
            }

            // Layer 5: Extended Now Playing Stage (Slide-Up Stage matching Image 3)
            if appState.isExtendedPlayerPresented {
                ExtendedNowPlayingStageView(appState: appState, onDismiss: {
                    appState.toggleExtendedPlayer()
                })
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(250)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.04, green: 0.04, blue: 0.05))
        .sheet(isPresented: $authManager.isSignInSheetPresented) {
            GoogleSignInSheetView()
        }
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
                Button("") { appState.toggleFullscreenStage() }
                    .keyboardShortcut("f", modifiers: .command)
                    .opacity(0)
                Button("") {
                    if appState.isExtendedPlayerPresented {
                        appState.toggleExtendedPlayer()
                    } else if appState.isFullscreenStagePresented {
                        appState.toggleFullscreenStage()
                    } else if appState.isLyricsDrawerPresented {
                        appState.toggleLyricsDrawer()
                    }
                }
                .keyboardShortcut(.escape, modifiers: [])
                .opacity(0)
            }
        )
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: appState.isQuickSearchPresented)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: appState.isFullscreenStagePresented)
        .animation(.spring(response: 0.36, dampingFraction: 0.82), value: appState.isExtendedPlayerPresented)
        .animation(.spring(response: 0.30, dampingFraction: 0.80), value: appState.isLyricsDrawerPresented)
        .animation(.easeInOut(duration: 0.22), value: catalog.activeSection)
    }
}
