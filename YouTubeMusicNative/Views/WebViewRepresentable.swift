import SwiftUI
import WebKit
import AppKit

public struct WebViewRepresentable: NSViewRepresentable {
    public let webView: WKWebView
    public let isZenMode: Bool

    public init(webView: WKWebView, isZenMode: Bool = false) {
        self.webView = webView
        self.isZenMode = isZenMode
    }

    public func makeNSView(context: Context) -> WKWebView {
        webView.alphaValue = isZenMode ? 0.0 : 1.0
        return webView
    }

    public func updateNSView(_ nsView: WKWebView, context: Context) {
        nsView.alphaValue = isZenMode ? 0.0 : 1.0
    }
}

