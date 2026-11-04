import AppKit

public final class MenuManager: NSObject, NSMenuItemValidation {
    public static let shared = MenuManager()

    private override init() {
        super.init()
    }

    public static func setupMenu() {
        shared.buildAndInstallMenu()
    }

    public func buildAndInstallMenu() {
        let mainMenu = NSMenu()

        // 1. Application Menu
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: "YouTube Music")

        let aboutItem = appMenu.addItem(
            withTitle: "About YouTube Music",
            action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
            keyEquivalent: ""
        )
        aboutItem.target = nil

        appMenu.addItem(.separator())

        let prefItem = appMenu.addItem(
            withTitle: "Preferences…",
            action: #selector(openPreferences),
            keyEquivalent: ","
        )
        prefItem.target = self

        appMenu.addItem(.separator())

        let hideItem = appMenu.addItem(
            withTitle: "Hide YouTube Music",
            action: #selector(NSApplication.hide(_:)),
            keyEquivalent: "h"
        )
        hideItem.target = nil

        let hideOthersItem = appMenu.addItem(
            withTitle: "Hide Others",
            action: #selector(NSApplication.hideOtherApplications(_:)),
            keyEquivalent: "h"
        )
        hideOthersItem.keyEquivalentModifierMask = [.command, .option]
        hideOthersItem.target = nil

        let showAllItem = appMenu.addItem(
            withTitle: "Show All",
            action: #selector(NSApplication.unhideAllApplications(_:)),
            keyEquivalent: ""
        )
        showAllItem.target = nil

        appMenu.addItem(.separator())

        let quitItem = appMenu.addItem(
            withTitle: "Quit YouTube Music",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        quitItem.target = nil

        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // 2. File Menu
        let fileMenuItem = NSMenuItem()
        let fileMenu = NSMenu(title: "File")

        let closeItem = fileMenu.addItem(
            withTitle: "Close Window",
            action: #selector(closeWindow),
            keyEquivalent: "w"
        )
        closeItem.target = self

        let miniPlayerItem = fileMenu.addItem(
            withTitle: "Mini Player",
            action: #selector(toggleMiniPlayer),
            keyEquivalent: "m"
        )
        miniPlayerItem.keyEquivalentModifierMask = [.command, .shift]
        miniPlayerItem.target = self

        fileMenu.addItem(NSMenuItem.separator())

        let quickSearchItem = fileMenu.addItem(
            withTitle: "Quick Search…",
            action: #selector(openQuickSearch),
            keyEquivalent: "k"
        )
        quickSearchItem.target = self

        fileMenuItem.submenu = fileMenu
        mainMenu.addItem(fileMenuItem)

        // 3. Edit Menu (Standard responder chain selectors for web text editing)
        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")

        let undoItem = editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        undoItem.target = nil

        let redoItem = editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        redoItem.target = nil

        editMenu.addItem(.separator())

        let cutItem = editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        cutItem.target = nil

        let copyItem = editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        copyItem.target = nil

        let pasteItem = editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        pasteItem.target = nil

        let selectAllItem = editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        selectAllItem.target = nil

        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        // 4. Playback Menu
        let playbackMenuItem = NSMenuItem()
        let playbackMenu = NSMenu(title: "Playback")

        let playPauseItem = playbackMenu.addItem(
            withTitle: "Play / Pause",
            action: #selector(togglePlay),
            keyEquivalent: " "
        )
        playPauseItem.keyEquivalentModifierMask = []
        playPauseItem.target = self

        let nextItem = playbackMenu.addItem(
            withTitle: "Next Track",
            action: #selector(nextTrack),
            keyEquivalent: "\u{F703}"
        )
        nextItem.target = self

        let prevItem = playbackMenu.addItem(
            withTitle: "Previous Track",
            action: #selector(previousTrack),
            keyEquivalent: "\u{F702}"
        )
        prevItem.target = self

        playbackMenu.addItem(.separator())

        let likeItem = playbackMenu.addItem(
            withTitle: "Like Track",
            action: #selector(likeTrack),
            keyEquivalent: "l"
        )
        likeItem.target = self

        let shuffleItem = playbackMenu.addItem(
            withTitle: "Toggle Shuffle",
            action: #selector(toggleShuffle),
            keyEquivalent: "s"
        )
        shuffleItem.target = self

        let repeatItem = playbackMenu.addItem(
            withTitle: "Toggle Repeat",
            action: #selector(toggleRepeat),
            keyEquivalent: "t"
        )
        repeatItem.target = self

        playbackMenuItem.submenu = playbackMenu
        mainMenu.addItem(playbackMenuItem)

        // 5. View Menu
        let viewMenuItem = NSMenuItem()
        let viewMenu = NSMenu(title: "View")

        let reloadPageItem = viewMenu.addItem(
            withTitle: "Reload Page",
            action: #selector(reloadPage),
            keyEquivalent: "r"
        )
        reloadPageItem.target = self

        let zenModeItem = viewMenu.addItem(
            withTitle: "Toggle Zen Mode",
            action: #selector(toggleZenMode),
            keyEquivalent: "d"
        )
        zenModeItem.target = self

        let extendedStageItem = viewMenu.addItem(
            withTitle: "Now Playing Stage",
            action: #selector(toggleExtendedStage),
            keyEquivalent: "e"
        )
        extendedStageItem.keyEquivalentModifierMask = [.command, .shift]
        extendedStageItem.target = self

        let actualSizeItem = viewMenu.addItem(
            withTitle: "Actual Size",
            action: #selector(actualSize),
            keyEquivalent: "0"
        )
        actualSizeItem.target = self

        let zoomInItem = viewMenu.addItem(
            withTitle: "Zoom In",
            action: #selector(zoomIn),
            keyEquivalent: "+"
        )
        zoomInItem.target = self

        let zoomOutItem = viewMenu.addItem(
            withTitle: "Zoom Out",
            action: #selector(zoomOut),
            keyEquivalent: "-"
        )
        zoomOutItem.target = self

        viewMenu.addItem(NSMenuItem.separator())

        let toggleTitleItem = viewMenu.addItem(
            withTitle: "Show Track Title in Menu Bar",
            action: #selector(toggleMenuBarTitle),
            keyEquivalent: ""
        )
        toggleTitleItem.target = self

        let toggleNotificationsItem = viewMenu.addItem(
            withTitle: "Track Change Notifications",
            action: #selector(toggleNotifications),
            keyEquivalent: ""
        )
        toggleNotificationsItem.target = self

        viewMenuItem.submenu = viewMenu
        mainMenu.addItem(viewMenuItem)

        // 6. Window Menu
        let windowMenuItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")

        let minimizeItem = windowMenu.addItem(
            withTitle: "Minimize",
            action: #selector(NSWindow.miniaturize(_:)),
            keyEquivalent: "m"
        )
        minimizeItem.target = nil

        let zoomWindowItem = windowMenu.addItem(
            withTitle: "Zoom",
            action: #selector(NSWindow.zoom(_:)),
            keyEquivalent: ""
        )
        zoomWindowItem.target = nil

        let bringAllItem = windowMenu.addItem(
            withTitle: "Bring All to Front",
            action: #selector(NSApplication.arrangeInFront(_:)),
            keyEquivalent: ""
        )
        bringAllItem.target = nil

        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)

        let app = NSApp ?? NSApplication.shared
        app.mainMenu = mainMenu
        app.windowsMenu = windowMenu
    }

    @objc private func closeWindow() {
        if let keyWindow = (NSApp ?? NSApplication.shared).keyWindow {
            keyWindow.performClose(nil)
        } else {
            WebViewManager.shared.hidePlayerWindow()
        }
    }

    @objc private func toggleMiniPlayer() {
        MiniPlayerWindowController.shared.toggle()
    }

    @objc private func reloadPage() {
        if let url = WebViewManager.shared.webView?.url, url.host?.contains("youtube") == true {
            WebViewManager.shared.webView?.reload()
        } else {
            WebViewManager.shared.loadYouTubeMusic()
        }
    }

    @objc private func togglePlay() {
        AppState.shared.togglePlay()
    }

    @objc private func nextTrack() {
        AppState.shared.next()
    }

    @objc private func previousTrack() {
        AppState.shared.previous()
    }

    @objc private func likeTrack() {
        AppState.shared.toggleLike()
    }

    @objc private func toggleShuffle() {
        AppState.shared.toggleShuffle()
    }

    @objc private func toggleRepeat() {
        AppState.shared.toggleRepeat()
    }

    @objc private func actualSize() {
        WebViewManager.shared.webView?.pageZoom = 1.0
    }

    @objc private func zoomIn() {
        guard let wv = WebViewManager.shared.webView else { return }
        wv.pageZoom += 0.1
    }

    @objc private func zoomOut() {
        guard let wv = WebViewManager.shared.webView else { return }
        wv.pageZoom = max(0.2, wv.pageZoom - 0.1)
    }

    @objc private func toggleMenuBarTitle() {
        let current = UserDefaults.standard.object(forKey: "showTrackTitleInMenuBar") as? Bool ?? true
        UserDefaults.standard.set(!current, forKey: "showTrackTitleInMenuBar")
    }

    @objc private func toggleNotifications() {
        let current = NotificationManager.shared.isEnabled
        NotificationManager.shared.setEnabled(!current)
    }

    @objc private func openPreferences() {
        AppState.shared.showPlayerWindow()
    }

    @objc private func openQuickSearch() {
        AppState.shared.toggleQuickSearch()
    }

    @objc private func toggleZenMode() {
        AppState.shared.toggleZenMode()
    }

    @objc private func toggleExtendedStage() {
        AppState.shared.toggleExtendedPlayer()
    }

    // MARK: - NSMenuItemValidation
    public func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(toggleExtendedStage) {
            menuItem.state = AppState.shared.isExtendedPlayerPresented ? .on : .off
            return true
        }
        if menuItem.action == #selector(toggleZenMode) {
            menuItem.state = AppState.shared.isZenMode ? .on : .off
            return true
        }
        if menuItem.action == #selector(toggleMenuBarTitle) {
            let enabled = UserDefaults.standard.object(forKey: "showTrackTitleInMenuBar") as? Bool ?? true
            menuItem.state = enabled ? .on : .off
            return true
        }
        if menuItem.action == #selector(toggleNotifications) {
            menuItem.state = NotificationManager.shared.isEnabled ? .on : .off
            return true
        }
        return true
    }
}
