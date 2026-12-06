import AppKit
import Foundation

/// Persisted preference for the Breeze Dock icon variant.
enum AppIconStyle: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String {
        self.rawValue
    }

    var displayName: String {
        switch self {
        case .system:
            String(
                localized: "Match System",
                bundle: AppLocalization.bundle,
                comment: "App icon option that follows the macOS light or dark setting"
            )
        case .light:
            String(
                localized: "Light",
                bundle: AppLocalization.bundle,
                comment: "Light app icon appearance option"
            )
        case .dark:
            String(
                localized: "Dark",
                bundle: AppLocalization.bundle,
                comment: "Dark app icon appearance option"
            )
        }
    }

    /// Reads the macOS global interface style ("Dark" when Dark Mode is active; nil for Light Mode).
    static func isSystemDark(defaults: UserDefaults = .standard) -> Bool {
        let style = defaults.persistentDomain(forName: UserDefaults.globalDomain)?["AppleInterfaceStyle"] as? String
        return style?.caseInsensitiveCompare("dark") == .orderedSame
    }

    /// Resolves `.system` to `.dark` or `.light` according to the macOS system appearance.
    func resolvedVariant(systemIsDark: Bool) -> AppIconStyle {
        switch self {
        case .system: systemIsDark ? .dark : .light
        case .light: .light
        case .dark: .dark
        }
    }

    /// Name of the asset-catalog image set for a concrete `.light` or `.dark` icon.
    var assetName: String? {
        switch self {
        case .system: nil
        case .light: "AppIconLight"
        case .dark: "AppIconDark"
        }
    }

    @MainActor
    func resolvedImage(systemIsDark: Bool = Self.isSystemDark()) -> NSImage? {
        guard let assetName = self.resolvedVariant(systemIsDark: systemIsDark).assetName else {
            return nil
        }
        return PackageResourceLookup.image(named: assetName)
    }

    /// Applies the selected Dock icon immediately without restarting the app.
    @MainActor
    func apply(systemIsDark: Bool = Self.isSystemDark()) {
        if let image = self.resolvedImage(systemIsDark: systemIsDark) {
            NSApplication.shared.applicationIconImage = image
        }
    }
}

/// Observes macOS global Light/Dark switches so `.system` Dock icons stay in sync live.
@MainActor
final class AppIconObserver {
    static let shared = AppIconObserver()

    private static let systemThemeNotification = Notification.Name("AppleInterfaceThemeChangedNotification")
    private var observerToken: NSObjectProtocol?

    private init() {}

    func startObserving() {
        guard self.observerToken == nil else { return }
        self.observerToken = DistributedNotificationCenter.default().addObserver(
            forName: Self.systemThemeNotification,
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in
                let style = SettingsManager.shared.appIconStyle
                if style == .system {
                    style.apply()
                }
            }
        }
    }
}
