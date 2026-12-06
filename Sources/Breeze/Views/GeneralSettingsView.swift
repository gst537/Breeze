import SwiftUI

/// Settings view for general app preferences.
struct GeneralSettingsView: View {
    @Environment(AuthService.self) private var authService
    @State private var settings = SettingsManager.shared
    @State private var cacheSize: String = .init(localized: "Calculating...")
    @State private var isClearing = false
    @State private var signOutFailurePresented = false

    var body: some View {
        Form {
            // MARK: - Account Section

            Section {
                // Account status
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "Account"))
                            .font(.headline)
                        Text(self.accountStatusText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if self.authService.state.isLoggedIn {
                        Button(String(localized: "Sign Out")) {
                            Task {
                                if await self.authService.signOut() == false {
                                    self.signOutFailurePresented = true
                                }
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text(String(localized: "Account"))
            }

            // MARK: - Appearance Section

            Section {
                Picker(String(localized: "App Appearance"), selection: self.$settings.appearance) {
                    ForEach(AppAppearance.allCases) { appearance in
                        Text(appearance.displayName).tag(appearance)
                    }
                }
                .help(String(localized: "Choose light or dark mode for Breeze, or match the macOS setting"))

                LabeledContent {
                    AppIconSelectorStrip(selection: self.$settings.appIconStyle)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("App Icon")
                        Text("Follows macOS System Settings by default")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text(String(localized: "Appearance"))
            }

            // MARK: - Behavior Section

            Section {
                // Haptic Feedback
                Toggle("Haptic Feedback", isOn: self.$settings.hapticFeedbackEnabled)
                    .help(String(localized: "Provide tactile feedback for actions on Force Touch trackpads"))

                // Default Launch Page
                Picker(String(localized: "Default Page on Launch"), selection: self.$settings.defaultLaunchPage) {
                    ForEach(SettingsManager.LaunchPage.allCases) { page in
                        Text(page.displayName).tag(page)
                    }
                }
            } header: {
                Text(String(localized: "Behavior"))
            }

            // MARK: - Language Section

            Section {
                // Content Language
                Picker(String(localized: "Content Language"), selection: self.$settings.contentLanguage) {
                    ForEach(SettingsManager.ContentLanguage.allCases) { language in
                        Text(language.displayName).tag(language)
                    }
                }
                .help(String(localized: "Choose the language for content and search results from YouTube Music"))
            } header: {
                Text(String(localized: "Language"))
            }

            // MARK: - Storage Section

            Section {
                // Image Cache
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "Image Cache"))
                        Text(self.cacheSize)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(self.isClearing ? String(localized: "Clearing...") : String(localized: "Clear Cache")) {
                        Task {
                            await self.clearCache()
                        }
                    }
                    .disabled(self.isClearing)
                }
                .padding(.vertical, 4)
            } header: {
                Text(String(localized: "Storage"))
            }

            #if DEBUG

                // MARK: - Debug Section

                Section {
                    Toggle(String(localized: "Use Legacy macOS 15 UI"), isOn: self.$settings.useLegacyMacOS15UI)
                        .help(String(localized: "Force macOS 15 fallback views and materials while running on macOS 26+ for compatibility debugging"))

                    Text(String(localized: "Disables Liquid Glass, the Command Bar, and Apple Intelligence UI surfaces until toggled off."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text(String(localized: "Debug"))
                }
            #endif

            // MARK: - About Section

            Section {
                HStack {
                    Text(String(localized: "Version"))
                    Spacer()
                    Text(self.appVersion)
                        .foregroundStyle(.secondary)
                }

                Link(destination: URL(string: "https://github.com/gst537/YT_music")!) {
                    HStack {
                        Text(String(localized: "GitHub"))
                        Spacer()
                        Image(systemName: "arrow.up.forward.square")
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text(String(localized: "About"))
            }
        }
        .formStyle(.grouped)
        .alert(
            String(localized: "Sign Out Incomplete"),
            isPresented: self.$signOutFailurePresented
        ) {
            Button(String(localized: "Retry")) {
                Task {
                    self.signOutFailurePresented = await self.authService.signOut() == false
                }
            }
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text(
                "Breeze could not remove saved sign-in data. Try signing out again before quitting.",
                comment: "Sign-out durable storage failure message"
            )
        }
        .frame(minWidth: 400, minHeight: 300)
        .localizedNavigationTitle("General")
        .task {
            await self.updateCacheSize()
        }
    }

    // MARK: - Computed Properties

    private var accountStatusText: String {
        self.authService.state.isLoggedIn ? String(localized: "Signed in to YouTube") : String(localized: "Not signed in")
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        return build.isEmpty ? version : "\(version) (\(build))"
    }

    // MARK: - Actions

    private func updateCacheSize() async {
        let size = await ImageCache.shared.diskCacheSize()
        self.cacheSize = ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }

    private func clearCache() async {
        self.isClearing = true
        await ImageCache.shared.clearAllCaches()
        await self.updateCacheSize()
        self.isClearing = false
    }
}

// MARK: - App Icon Selector

private struct AppIconSelectorStrip: View {
    @Binding var selection: AppIconStyle

    private static let lightImage = AppIconStyle.light.resolvedImage()
    private static let darkImage = AppIconStyle.dark.resolvedImage()

    var body: some View {
        HStack(spacing: 12) {
            ForEach(AppIconStyle.allCases) { style in
                let isSelected = self.selection == style
                Button {
                    self.selection = style
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            self.previewImage(for: style)
                                .frame(width: 52, height: 52)
                        }
                        .frame(width: 48, height: 48)
                        .overlay {
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(
                                    isSelected ? Color.accentColor : Color.clear,
                                    lineWidth: 2
                                )
                        }

                        Text(self.shortLabel(for: style))
                            .font(.caption2)
                            .foregroundStyle(isSelected ? .primary : .secondary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(style.displayName)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    @ViewBuilder
    private func previewImage(for style: AppIconStyle) -> some View {
        switch style {
        case .system:
            if let light = Self.lightImage, let dark = Self.darkImage {
                ZStack {
                    Image(nsImage: light)
                        .resizable()
                        .interpolation(.high)
                    Image(nsImage: dark)
                        .resizable()
                        .interpolation(.high)
                        .clipShape(DiagonalBottomRightTriangle())
                }
            } else {
                Image(systemName: "circle.lefthalf.filled")
                    .font(.title2)
            }
        case .light:
            if let light = Self.lightImage {
                Image(nsImage: light)
                    .resizable()
                    .interpolation(.high)
            } else {
                Image(systemName: "sun.max")
                    .font(.title2)
            }
        case .dark:
            if let dark = Self.darkImage {
                Image(nsImage: dark)
                    .resizable()
                    .interpolation(.high)
            } else {
                Image(systemName: "moon.fill")
                    .font(.title2)
            }
        }
    }

    private func shortLabel(for style: AppIconStyle) -> String {
        switch style {
        case .system: String(localized: "System")
        case .light: style.displayName
        case .dark: style.displayName
        }
    }
}

private struct DiagonalBottomRightTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
