import SwiftUI
import WebKit
import AppKit

public struct GoogleSignInSheetView: View {
    @ObservedObject var authManager = AuthManager.shared
    @Environment(\.presentationMode) var presentationMode

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            // Header Bar
            HStack(spacing: 12) {
                Image(systemName: "person.crop.circle.badge.checkmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Color(red: 1.0, green: 0.16, blue: 0.28))

                Text("Sign In to YouTube Music")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)

                Spacer()

                Button(action: {
                    authManager.isSignInSheetPresented = false
                }) {
                    Text("Done")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.white.opacity(0.12))
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(red: 0.10, green: 0.10, blue: 0.12))

            Divider()
                .background(Color.white.opacity(0.10))

            // Google Sign-In Web View
            SignInWebRepresentable(onAuthSuccess: {
                authManager.handleLoginSuccess()
            })
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 520, height: 640)
        .background(Color(red: 0.08, green: 0.08, blue: 0.10))
    }
}

struct SignInWebRepresentable: NSViewRepresentable {
    let onAuthSuccess: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onAuthSuccess: onAuthSuccess)
    }

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Safari/605.1.15"

        if let loginURL = URL(string: "https://accounts.google.com/ServiceLogin?continue=https://music.youtube.com") {
            webView.load(URLRequest(url: loginURL))
        }

        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        let onAuthSuccess: () -> Void
        private var hasHandledSuccess: Bool = false

        init(onAuthSuccess: @escaping () -> Void) {
            self.onAuthSuccess = onAuthSuccess
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            guard let url = webView.url else { return }
            if url.host == "music.youtube.com" && !hasHandledSuccess {
                hasHandledSuccess = true
                onAuthSuccess()
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let url = navigationAction.request.url, url.host == "music.youtube.com" && !hasHandledSuccess {
                hasHandledSuccess = true
                onAuthSuccess()
            }
            decisionHandler(.allow)
        }
    }
}

