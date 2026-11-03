import Foundation
import WebKit
import Combine

public final class AuthManager: ObservableObject {
    public static let shared = AuthManager()

    @Published public var isSignedIn: Bool = false
    @Published public var isSignInSheetPresented: Bool = false
    @Published public var userDisplayName: String = ""

    private let cookieStore = WKWebsiteDataStore.default().httpCookieStore

    private init() {
        checkAuthStatus()
    }

    public func checkAuthStatus(completion: ((Bool) -> Void)? = nil) {
        cookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            let hasSapisid = cookies.contains { $0.name == "SAPISID" || $0.name == "LOGIN_INFO" || $0.name == "SSID" }
            DispatchQueue.main.async {
                self.isSignedIn = hasSapisid
                if hasSapisid && self.isSignInSheetPresented {
                    self.isSignInSheetPresented = false
                    CatalogService.shared.fetchAuthenticatedLibrary()
                }
                completion?(hasSapisid)
            }
        }
    }

    public func promptSignIn() {
        if Thread.isMainThread {
            self.isSignInSheetPresented = true
        } else {
            DispatchQueue.main.async {
                self.isSignInSheetPresented = true
            }
        }
    }

    public func handleLoginSuccess() {
        if Thread.isMainThread {
            self.isSignedIn = true
            self.isSignInSheetPresented = false
            CatalogService.shared.fetchAuthenticatedLibrary()
            WebViewManager.shared.loadYouTubeMusic()
        } else {
            DispatchQueue.main.async {
                self.isSignedIn = true
                self.isSignInSheetPresented = false
                CatalogService.shared.fetchAuthenticatedLibrary()
                WebViewManager.shared.loadYouTubeMusic()
            }
        }
    }
}
