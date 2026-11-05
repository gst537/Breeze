import SwiftUI

public struct NativeSidebarView: View {
    @ObservedObject var catalog = CatalogService.shared
    @ObservedObject var appState: AppState
    @ObservedObject var authManager = AuthManager.shared

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header / App Title (Apple Music layout)
            HStack(spacing: 8) {
                Image(systemName: "music.note")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(Color(red: 1.0, green: 0.16, blue: 0.28))
                Text("Music")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 40) // Breathing room below traffic lights
            .padding(.bottom, 14)

            // Google Sign-In Status / Prompt Button
            if !authManager.isSignedIn {
                Button(action: {
                    authManager.promptSignIn()
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "person.crop.circle.badge.plus")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Color(red: 1.0, green: 0.25, blue: 0.35))
                        Text("Sign in with Google")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color(red: 1.0, green: 0.16, blue: 0.28).opacity(0.18))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color(red: 1.0, green: 0.16, blue: 0.28).opacity(0.4), lineWidth: 0.75)
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
            } else {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 6, height: 6)
                    Text("Account Connected")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
            }

            // Search Trigger (⌘K)
            Button(action: {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.78)) {
                    appState.activeSection = .search
                }
            }) {
                let isSearchActive = catalog.activeSection == .search
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(isSearchActive ? Color(red: 1.0, green: 0.16, blue: 0.28) : .white.opacity(0.6))
                    Text("Search")
                        .font(.system(size: 13, weight: isSearchActive ? .semibold : .regular))
                        .foregroundColor(isSearchActive ? .white : .white.opacity(0.6))
                    Spacer()
                    Text("⌘K")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.35))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.08)))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 8).fill(isSearchActive ? Color.white.opacity(0.12) : Color.white.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 14)
            .padding(.bottom, 16)

            // Sidebar Navigation Groups
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // Group 1: Apple Music
                    VStack(alignment: .leading, spacing: 3) {
                        sectionHeader("Apple Music")
                        sidebarItem(section: .home)
                        sidebarItem(section: .explore)
                    }

                    // Group 2: Library
                    VStack(alignment: .leading, spacing: 3) {
                        sectionHeader("Library")
                        sidebarItem(section: .library)
                        sidebarItem(section: .liked)
                    }
                }
                .padding(.horizontal, 10)
            }

            Spacer()

            // Footer: Mode Switcher & Mini Player indicator
            VStack(spacing: 8) {
                Divider()
                    .background(Color.white.opacity(0.08))

                HStack {
                    Button(action: {
                        MiniPlayerWindowController.shared.toggle()
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "pip")
                                .font(.system(size: 12))
                            Text("Mini Player")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(.white.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                    .help("Toggle Mini Player (⌥⌘M)")

                    Spacer()

                    Button(action: {
                        DynamicIslandWindowController.shared.toggle()
                    }) {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color(red: 1.0, green: 0.16, blue: 0.28))
                                .frame(width: 6, height: 6)
                            Text("Island")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(.white.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                    .help("Toggle Dynamic Island (⌥⌘I)")
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 76) // Clearance inset for floating AppleMusicPlayerBarView (height 72pt)
            }
        }
        .frame(width: 210)
        .background(
            Color(red: 0.08, green: 0.08, blue: 0.10).opacity(0.92)
        )
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(.white.opacity(0.35))
            .padding(.horizontal, 8)
            .padding(.bottom, 4)
    }

    private func sidebarItem(section: NavigationSection) -> some View {
        let isSelected = catalog.activeSection == section
        return Button(action: {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.78)) {
                catalog.selectSection(section)
            }
        }) {
            HStack(spacing: 10) {
                Image(systemName: section.iconName)
                    .font(.system(size: 13, weight: isSelected ? .bold : .medium))
                    .foregroundColor(isSelected ? Color(red: 1.0, green: 0.16, blue: 0.28) : .white.opacity(0.75))
                    .frame(width: 18)

                Text(section.rawValue)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? .white : .white.opacity(0.85))

                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6.5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isSelected ? Color.white.opacity(0.12) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }
}

