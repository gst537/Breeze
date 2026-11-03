import Foundation
import Carbon

public final class GlobalHotkeyManager {
    public static let shared = GlobalHotkeyManager()

    public var onTogglePlay: (() -> Void)?
    public var onNextTrack: (() -> Void)?
    public var onPreviousTrack: (() -> Void)?
    public var onVolumeUp: (() -> Void)?
    public var onVolumeDown: (() -> Void)?
    public var onToggleLike: (() -> Void)?
    public var onToggleWindow: (() -> Void)?
    public var onToggleMiniPlayer: (() -> Void)?
    public var onQuickSearch: (() -> Void)?
    public var onToggleDynamicIsland: (() -> Void)?

    private var eventHandlerRef: EventHandlerRef?
    private var hotKeyRefs: [EventHotKeyRef] = []

    private enum HotKeyAction: UInt32 {
        case togglePlay = 1
        case nextTrack = 2
        case previousTrack = 3
        case volumeUp = 4
        case volumeDown = 5
        case toggleLike = 6
        case toggleWindow = 7
        case toggleMiniPlayer = 8
        case quickSearch = 9
        case quickSearchK = 10
        case toggleDynamicIsland = 11
        case toggleMiniPlayerShift = 12
    }

    private init() {}

    public func registerHotkeys() {
        unregisterHotkeys()

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: OSType(kEventHotKeyPressed)
        )

        let handler: EventHandlerUPP = { _, theEvent, _ in
            guard let theEvent = theEvent else { return noErr }
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                theEvent,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )

            if status == noErr {
                DispatchQueue.main.async {
                    GlobalHotkeyManager.shared.handleHotKey(id: hotKeyID.id)
                }
            }
            return noErr
        }

        InstallEventHandler(
            GetApplicationEventTarget(),
            handler,
            1,
            &eventType,
            nil,
            &eventHandlerRef
        )

        // Key Codes:
        // Space = 49 (0x31)
        // Right Arrow = 124 (0x7C)
        // Left Arrow = 123 (0x7B)
        // Up Arrow = 126 (0x7E)
        // Down Arrow = 125 (0x7D)
        // L = 37 (0x25)
        // Y = 16 (0x10)
        // M = 46 (0x2E)
        // F = 3 (0x03)
        // K = 40 (0x28)
        // I = 34 (0x22)
        let modifiers = UInt32(cmdKey | optionKey)

        registerSingleHotKey(keyCode: 49, modifiers: modifiers, id: .togglePlay)
        registerSingleHotKey(keyCode: 124, modifiers: modifiers, id: .nextTrack)
        registerSingleHotKey(keyCode: 123, modifiers: modifiers, id: .previousTrack)
        registerSingleHotKey(keyCode: 126, modifiers: modifiers, id: .volumeUp)
        registerSingleHotKey(keyCode: 125, modifiers: modifiers, id: .volumeDown)
        registerSingleHotKey(keyCode: 37, modifiers: modifiers, id: .toggleLike)
        registerSingleHotKey(keyCode: 16, modifiers: modifiers, id: .toggleWindow)
        registerSingleHotKey(keyCode: 46, modifiers: modifiers, id: .toggleMiniPlayer)
        registerSingleHotKey(keyCode: 46, modifiers: UInt32(cmdKey | shiftKey), id: .toggleMiniPlayerShift)
        registerSingleHotKey(keyCode: 3, modifiers: modifiers, id: .quickSearch)
        registerSingleHotKey(keyCode: 40, modifiers: modifiers, id: .quickSearchK)
        registerSingleHotKey(keyCode: 34, modifiers: modifiers, id: .toggleDynamicIsland)
    }

    private func registerSingleHotKey(keyCode: UInt32, modifiers: UInt32, id: HotKeyAction) {
        let hotKeyID = EventHotKeyID(signature: OSType(0x59544D43), id: id.rawValue) // 'YTMC'
        var hotKeyRef: EventHotKeyRef?
        let status = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        if status == noErr, let ref = hotKeyRef {
            hotKeyRefs.append(ref)
        }
    }

    private func handleHotKey(id: UInt32) {
        guard let action = HotKeyAction(rawValue: id) else { return }
        switch action {
        case .togglePlay:
            onTogglePlay?()
        case .nextTrack:
            onNextTrack?()
        case .previousTrack:
            onPreviousTrack?()
        case .volumeUp:
            onVolumeUp?()
        case .volumeDown:
            onVolumeDown?()
        case .toggleLike:
            onToggleLike?()
        case .toggleWindow:
            onToggleWindow?()
        case .toggleMiniPlayer, .toggleMiniPlayerShift:
            onToggleMiniPlayer?()
        case .quickSearch, .quickSearchK:
            onQuickSearch?()
        case .toggleDynamicIsland:
            onToggleDynamicIsland?()
        }
    }

    public func unregisterHotkeys() {
        for ref in hotKeyRefs {
            UnregisterEventHotKey(ref)
        }
        hotKeyRefs.removeAll()

        if let handler = eventHandlerRef {
            RemoveEventHandler(handler)
            eventHandlerRef = nil
        }
    }

    deinit {
        unregisterHotkeys()
    }
}

