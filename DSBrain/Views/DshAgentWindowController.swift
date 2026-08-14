import AppKit
import WebKit

/// Persistent DSH web UI window. The WKWebView is kept alive when the window
/// hides so IndexedDB / cookies / in-memory SPA state survive reopen.
final class DshAgentWindowController: NSObject, NSWindowDelegate, WKNavigationDelegate, WKUIDelegate {
    static let shared = DshAgentWindowController()

    private static let frameAutosaveName = "DSHAgentWindow"
    private static let lastURLKey = "dsh.agent.lastURL"

    private var window: NSWindow?
    private var webView: WKWebView?
    private var loadedOrigin: String?

    private override init() {
        super.init()
    }

    func show(url: URL) {
        let window = ensureWindow()
        loadIfNeeded(url)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func openInBrowser(url: URL) {
        NSWorkspace.shared.open(url)
    }

    // MARK: - Window

    private func ensureWindow() -> NSWindow {
        if let window { return window }

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        if #available(macOS 13.3, *) {
            config.preferences.isElementFullscreenEnabled = true
        }

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        self.webView = webView

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 760),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "DSH Agent"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.contentView = webView
        window.setFrameAutosaveName(Self.frameAutosaveName)
        if !window.setFrameUsingName(Self.frameAutosaveName) {
            window.center()
        }
        self.window = window
        return window
    }

    private func loadIfNeeded(_ url: URL) {
        let origin = originKey(url)
        let target = restoredURL(matching: url) ?? url
        if loadedOrigin == origin, webView?.url != nil {
            return
        }
        loadedOrigin = origin
        webView?.load(URLRequest(url: target))
    }

    private func restoredURL(matching base: URL) -> URL? {
        guard let raw = UserDefaults.standard.string(forKey: Self.lastURLKey),
              let saved = URL(string: raw),
              originKey(saved) == originKey(base)
        else { return nil }
        return saved
    }

    private func originKey(_ url: URL) -> String {
        "\(url.scheme ?? "http")://\(url.host ?? ""):\(url.port ?? DshLaunchCommand.defaultPort)"
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        sender.orderOut(nil)
        return false
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let url = webView.url, url.scheme == "http" || url.scheme == "https" {
            UserDefaults.standard.set(url.absoluteString, forKey: Self.lastURLKey)
        }
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }
}
