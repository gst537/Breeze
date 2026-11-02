import Foundation
import UserNotifications
import AppKit

public final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    public static let shared = NotificationManager()

    private var lastNotifiedKey: String = ""
    private var notificationCenter: UNUserNotificationCenter?
    private let queue = DispatchQueue(label: "com.tarungs.YouTubeMusicNative.notifications")
    private var currentDownloadTask: URLSessionDownloadTask?

    public var isEnabled: Bool {
        if UserDefaults.standard.object(forKey: "enableNotifications") == nil {
            return true
        }
        return UserDefaults.standard.bool(forKey: "enableNotifications")
    }

    public func setEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: "enableNotifications")
    }

    public override init() {
        super.init()
        // UNUserNotificationCenter requires a bundle identifier; in CLI/test environments Bundle.main.bundleIdentifier is nil
        if Bundle.main.bundleIdentifier != nil {
            let center = UNUserNotificationCenter.current()
            self.notificationCenter = center
            center.delegate = self
            requestAuthorization()
        }
    }

    public func requestAuthorization() {
        guard let center = notificationCenter else { return }
        center.requestAuthorization(options: [.alert, .sound]) { _, error in
            if let error = error {
                print("[NotificationManager] Authorization error: \(error.localizedDescription)")
            }
        }
    }

    public func notifyTrackChange(track: TrackState) {
        queue.async { [weak self] in
            guard let self = self else { return }

            guard self.isEnabled else { return }

            guard !track.title.isEmpty else {
                self.lastNotifiedKey = ""
                self.currentDownloadTask?.cancel()
                self.currentDownloadTask = nil
                return
            }

            let trackKey = "\(track.title)-\(track.artist)"
            guard trackKey != self.lastNotifiedKey else { return }
            self.lastNotifiedKey = trackKey

            self.currentDownloadTask?.cancel()
            self.currentDownloadTask = nil

            let content = UNMutableNotificationContent()
            content.title = track.title
            content.subtitle = track.artist
            if !track.album.isEmpty {
                content.body = track.album
            }

            // Download and attach artwork if present
            if let url = URL(string: track.artworkUrl), !track.artworkUrl.isEmpty {
                let task = URLSession.shared.downloadTask(with: url) { [weak self] localURL, _, _ in
                    guard let self = self else { return }
                    self.queue.async {
                        guard self.lastNotifiedKey == trackKey else { return }
                        if let localURL = localURL {
                            let ext = url.pathExtension.isEmpty ? "jpg" : url.pathExtension
                            let tempDir = URL(fileURLWithPath: NSTemporaryDirectory())
                                .appendingPathComponent(UUID().uuidString)
                            try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
                            let targetURL = tempDir.appendingPathComponent("artwork.\(ext)")
                            do {
                                try FileManager.default.copyItem(at: localURL, to: targetURL)
                                if let attachment = try? UNNotificationAttachment(identifier: "artwork", url: targetURL, options: nil) {
                                    content.attachments = [attachment]
                                }
                            } catch {
                                // Deliver without attachment
                            }
                        }
                        self.deliver(content: content)
                    }
                }
                self.currentDownloadTask = task
                task.resume()
            } else {
                self.deliver(content: content)
            }
        }
    }

    private func deliver(content: UNMutableNotificationContent) {
        guard let center = notificationCenter else { return }
        let request = UNNotificationRequest(
            identifier: "ytm_track_change",
            content: content,
            trigger: nil
        )
        center.removeDeliveredNotifications(withIdentifiers: ["ytm_track_change"])
        center.add(request) { error in
            if let error = error {
                print("[NotificationManager] Delivery error: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - UNUserNotificationCenterDelegate
    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        if #available(macOS 11.0, *) {
            completionHandler([.banner, .sound])
        } else {
            completionHandler([.alert, .sound])
        }
    }
}
