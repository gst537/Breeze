import AppKit
import Testing
@testable import Breeze

/// Tests for the persisted app icon style and system-theme resolution.
@Suite(.serialized, .tags(.service))
@MainActor
struct AppIconStyleTests {
    @Test("Saved app icon style loads, falling back to system")
    func restoresSavedChoiceAndFallsBackToSystem() throws {
        let suiteName = "AppIconStyleTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        #expect(SettingsManager.loadAppIconStyle(from: defaults) == .system)
        for style in AppIconStyle.allCases {
            defaults.set(style.rawValue, forKey: SettingsManager.Keys.appIconStyle)
            #expect(SettingsManager.loadAppIconStyle(from: defaults) == style)
        }
        defaults.set("unknown", forKey: SettingsManager.Keys.appIconStyle)
        #expect(SettingsManager.loadAppIconStyle(from: defaults) == .system)
    }

    @Test("System mode resolves dynamically between light and dark")
    func systemResolvesToLightOrDarkVariant() {
        #expect(AppIconStyle.system.resolvedVariant(systemIsDark: false) == .light)
        #expect(AppIconStyle.system.resolvedVariant(systemIsDark: true) == .dark)
        #expect(AppIconStyle.light.resolvedVariant(systemIsDark: true) == .light)
        #expect(AppIconStyle.dark.resolvedVariant(systemIsDark: false) == .dark)
    }

    @Test("Both light and dark app icon images load from bundle resources")
    func lightAndDarkAssetsLoad() {
        let lightImage = AppIconStyle.light.resolvedImage(systemIsDark: false)
        let darkImage = AppIconStyle.dark.resolvedImage(systemIsDark: false)

        #expect(lightImage != nil)
        #expect(darkImage != nil)
        #expect(lightImage?.tiffRepresentation != darkImage?.tiffRepresentation)
    }

    @Test("Changing app icon style persists it and updates application icon")
    func changingStylePersistsAndApplies() {
        let manager = SettingsManager.shared
        let application = NSApplication.shared
        let originalStyle = manager.appIconStyle
        let originalIcon = application.applicationIconImage
        defer {
            manager.appIconStyle = originalStyle
            application.applicationIconImage = originalIcon
        }

        manager.appIconStyle = .light
        #expect(UserDefaults.standard.string(forKey: SettingsManager.Keys.appIconStyle) == AppIconStyle.light.rawValue)
        let lightAppliedData = application.applicationIconImage?.tiffRepresentation

        manager.appIconStyle = .dark
        #expect(UserDefaults.standard.string(forKey: SettingsManager.Keys.appIconStyle) == AppIconStyle.dark.rawValue)
        let darkAppliedData = application.applicationIconImage?.tiffRepresentation

        #expect(lightAppliedData != nil)
        #expect(darkAppliedData != nil)
        #expect(lightAppliedData != darkAppliedData)

        manager.appIconStyle = .system
        #expect(UserDefaults.standard.string(forKey: SettingsManager.Keys.appIconStyle) == AppIconStyle.system.rawValue)
        let expectedSystemData = AppIconStyle.isSystemDark() ? darkAppliedData : lightAppliedData
        #expect(application.applicationIconImage?.tiffRepresentation == expectedSystemData)
    }

    @Test("Launch applies the saved app icon style")
    func launchAppliesSavedStyle() {
        let manager = SettingsManager.shared
        let application = NSApplication.shared
        let originalStyle = manager.appIconStyle
        let originalAppearance = manager.appearance
        let originalIcon = application.applicationIconImage
        defer {
            manager.appearance = originalAppearance
            manager.appIconStyle = originalStyle
            application.applicationIconImage = originalIcon
        }

        // Apply opposite variant first so we can verify launch restores the saved style's icon.
        let savedStyle: AppIconStyle = originalStyle == .dark ? .light : .dark
        let oppositeImage = (savedStyle == .light ? AppIconStyle.dark : AppIconStyle.light).resolvedImage()
        manager.appIconStyle = savedStyle
        application.applicationIconImage = oppositeImage
        let oppositeAppliedData = application.applicationIconImage?.tiffRepresentation

        AppDelegate().applicationWillFinishLaunching(
            Notification(name: NSApplication.willFinishLaunchingNotification)
        )

        #expect(application.applicationIconImage?.tiffRepresentation != oppositeAppliedData)
    }
}
