import Foundation
import WebKit
import Combine
import CryptoKit

/// Observes WebKit cookies and generates cryptographic InnerTube authentication tokens.
public final class CookieSyncManager: NSObject, ObservableObject, WKHTTPCookieStoreObserver {
    public static let shared = CookieSyncManager()

    @Published public private(set) var isAuthenticated: Bool = false
    @Published public private(set) var userDisplayName: String = ""
    @Published public private(set) var cookies: [HTTPCookie] = []

    private let cookieStore: WKHTTPCookieStore
    private let origin = "https://music.youtube.com"
    private let lock = NSLock()
    private var cachedCookies: [HTTPCookie] = []

    public init(cookieStore: WKHTTPCookieStore = WKWebsiteDataStore.default().httpCookieStore) {
        self.cookieStore = cookieStore
        super.init()

        if Thread.isMainThread {
            self.cookieStore.add(self)
        } else {
            DispatchQueue.main.sync {
                self.cookieStore.add(self)
            }
        }
        refreshCookies()
    }

    deinit {
        let store = self.cookieStore
        if Thread.isMainThread {
            store.remove(self)
        } else {
            DispatchQueue.main.async {
                store.remove(self)
            }
        }
    }

    // MARK: - WKHTTPCookieStoreObserver

    public func cookiesDidChange(in cookieStore: WKHTTPCookieStore) {
        refreshCookies()
    }

    // MARK: - Cookie Refresh & Synchronization

    public func refreshCookies(completion: (() -> Void)? = nil) {
        let store = self.cookieStore
        let fetchBlock = { [weak self] in
            store.getAllCookies { allCookies in
                guard let self = self else {
                    completion?()
                    return
                }
                self.processCookies(allCookies, completion: completion)
            }
        }

        if Thread.isMainThread {
            fetchBlock()
        } else {
            DispatchQueue.main.async {
                fetchBlock()
            }
        }
    }

    public func setCookiesForTesting(_ testCookies: [HTTPCookie]) {
        processCookies(testCookies, completion: nil)
    }

    private func processCookies(_ allCookies: [HTTPCookie], completion: (() -> Void)? = nil) {
        let relevant = allCookies.filter { cookie in
            cookie.domain.contains("youtube.com") || cookie.domain.contains("google.com")
        }

        let sapisidCookie = relevant.first {
            ($0.name == "SAPISID" || $0.name == "__Secure-3PAPISID") && !$0.value.isEmpty
        }
        let signedIn = (sapisidCookie != nil)

        lock.lock()
        self.cachedCookies = relevant
        lock.unlock()

        DispatchQueue.main.async {
            self.cookies = relevant
            self.isAuthenticated = signedIn
            completion?()
        }
    }

    // MARK: - Header Generation

    /// Returns a semicolon-delimited cookie string formatted for the `Cookie` HTTP request header.
    public func cookieHeaderString() -> String {
        lock.lock()
        let currentCookies = cachedCookies
        lock.unlock()

        return currentCookies.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
    }

    /// Computes the cryptographic `Authorization: SAPISIDHASH {timestamp}_{digest}` header.
    /// Formula: SHA1(timestamp + " " + sapisid + " " + origin)
    public func authorizationHeader(timestamp: Int = Int(Date().timeIntervalSince1970)) -> String? {
        lock.lock()
        let sapisidCookie = cachedCookies.first(where: {
            ($0.name == "SAPISID" || $0.name == "__Secure-3PAPISID") && !$0.value.isEmpty
        })
        lock.unlock()

        guard let sapisid = sapisidCookie?.value, !sapisid.isEmpty else {
            return nil
        }

        return CookieSyncManager.computeSAPISIDHash(sapisid: sapisid, timestamp: timestamp, origin: origin)
    }

    /// Pure cryptographic computation for SAPISIDHASH used for dynamic authorization and empirical testing.
    public static func computeSAPISIDHash(sapisid: String, timestamp: Int, origin: String = "https://music.youtube.com") -> String {
        let message = "\(timestamp) \(sapisid) \(origin)"
        let digest = Insecure.SHA1.hash(data: Data(message.utf8))
        let hexString = digest.map { String(format: "%02x", $0) }.joined()
        return "SAPISIDHASH \(timestamp)_\(hexString)"
    }
}
