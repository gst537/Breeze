import Foundation
import Security

// MARK: - KeychainCredentialStore

/// Credential store for scrobbling services.
///
/// Uses the macOS Keychain when the app carries a stable signing Team ID and
/// falls back to a `0600` file inside Breeze's sandboxed Application Support
/// container on ad-hoc/unsigned builds so rebuilds never trigger Keychain prompts.
@MainActor
final class KeychainCredentialStore {
    private let servicePrefix: String
    private let usesSandboxedFileStorage: Bool

    /// Creates a credential store with the given service prefix.
    /// - Parameters:
    ///   - servicePrefix: Prefix for Keychain entries (default: "com.breeze.music").
    ///   - usesSandboxedFileStorage: Whether to store credentials in a `0600` sandboxed file instead of legacy Keychain.
    init(
        servicePrefix: String = "com.breeze.music",
        usesSandboxedFileStorage: Bool = KeychainCookieStorage.usesSandboxedFileStorage
    ) {
        self.servicePrefix = servicePrefix
        self.usesSandboxedFileStorage = usesSandboxedFileStorage
    }

    // MARK: - Public API

    /// Saves the Last.fm session key to Keychain.
    func saveLastFMSessionKey(_ sessionKey: String) throws {
        try self.save(key: "lastFMSessionKey", value: sessionKey)
    }

    /// Retrieves the stored Last.fm session key, if any.
    func getLastFMSessionKey() -> String? {
        self.get(key: "lastFMSessionKey")
    }

    /// Saves the Last.fm username to Keychain.
    func saveLastFMUsername(_ username: String) throws {
        try self.save(key: "lastFMUsername", value: username)
    }

    /// Retrieves the stored Last.fm username, if any.
    func getLastFMUsername() -> String? {
        self.get(key: "lastFMUsername")
    }

    /// Removes all Last.fm credentials from Keychain.
    func removeLastFMCredentials() {
        self.delete(key: "lastFMSessionKey")
        self.delete(key: "lastFMUsername")
    }

    // MARK: - Private Helpers

    private var sandboxedFileURL: URL? {
        let safePrefix = String(self.servicePrefix.map {
            $0.isLetter || $0.isNumber || $0 == "." || $0 == "-" || $0 == "_" ? $0 : "_"
        })
        guard let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else {
            return nil
        }
        return appSupport
            .appendingPathComponent("Breeze", isDirectory: true)
            .appendingPathComponent("credentials-\(safePrefix).plist")
    }

    private func loadSandboxedDictionary() -> [String: String] {
        guard let url = self.sandboxedFileURL,
              let data = try? Data(contentsOf: url),
              let dict = try? PropertyListSerialization.propertyList(
                  from: data,
                  options: [],
                  format: nil
              ) as? [String: String]
        else {
            return [:]
        }
        return dict
    }

    private func writeSandboxedDictionary(_ dict: [String: String]) throws {
        guard let url = self.sandboxedFileURL else {
            throw KeychainError.encodingFailed
        }

        if dict.isEmpty {
            if FileManager.default.fileExists(atPath: url.path) {
                try? FileManager.default.removeItem(at: url)
            }
            return
        }

        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let data = try PropertyListSerialization.data(
            fromPropertyList: dict,
            format: .binary,
            options: 0
        )
        try data.write(to: url, options: .atomic)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o600],
            ofItemAtPath: url.path
        )
    }

    private func save(key: String, value: String) throws {
        if self.usesSandboxedFileStorage {
            var dict = self.loadSandboxedDictionary()
            dict[key] = value
            try self.writeSandboxedDictionary(dict)
            return
        }

        guard let data = value.data(using: .utf8) else {
            throw KeychainError.encodingFailed
        }

        let account = "\(self.servicePrefix).\(key)"

        // Try to update existing item first
        let updateQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecAttrService as String: self.servicePrefix,
        ]

        let updateAttributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
        ]

        let updateStatus = SecItemUpdate(updateQuery as CFDictionary, updateAttributes as CFDictionary)

        if updateStatus == errSecItemNotFound {
            // Item doesn't exist, add it
            var addQuery = updateQuery
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock

            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw KeychainError.saveFailed(status: addStatus)
            }
        } else if updateStatus != errSecSuccess {
            throw KeychainError.saveFailed(status: updateStatus)
        }
    }

    private func get(key: String) -> String? {
        if self.usesSandboxedFileStorage {
            return self.loadSandboxedDictionary()[key]
        }

        let account = "\(self.servicePrefix).\(key)"

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecAttrService as String: self.servicePrefix,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8)
        else {
            return nil
        }

        return value
    }

    private func delete(key: String) {
        if self.usesSandboxedFileStorage {
            var dict = self.loadSandboxedDictionary()
            dict.removeValue(forKey: key)
            try? self.writeSandboxedDictionary(dict)
            return
        }

        let account = "\(self.servicePrefix).\(key)"

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecAttrService as String: self.servicePrefix,
        ]

        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - KeychainError

/// Errors that can occur during Keychain operations.
enum KeychainError: Error, LocalizedError {
    case encodingFailed
    case saveFailed(status: OSStatus)

    var errorDescription: String? {
        switch self {
        case .encodingFailed:
            "Failed to encode value for Keychain storage."
        case let .saveFailed(status):
            "Keychain save failed with status: \(status)"
        }
    }
}
