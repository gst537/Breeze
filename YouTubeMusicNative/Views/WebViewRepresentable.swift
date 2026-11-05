import SwiftUI
import WebKit
import AppKit

public struct WebViewRepresentable: NSViewRepresentable {
    public let webView: WKWebView
    public var isVisible: Bool

    public init(webView: WKWebView = WebViewManager.shared.webView, isVisible: Bool = false) {
        self.webView = webView
        self.isVisible = isVisible
    }

    public func makeNSView(context: Context) -> WKWebView {
        webView.alphaValue = isVisible ? 1.0 : 0.0001
        return webView
    }

    public func updateNSView(_ nsView: WKWebView, context: Context) {
        nsView.alphaValue = isVisible ? 1.0 : 0.0001
    }
}
