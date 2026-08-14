import AppKit

/// Menu-bar (accessory) apps do not reliably key titled windows. SwiftUI
/// `Toggle` then ignores clicks. Promote to `.regular` while a chrome window
/// is up; restore accessory when the last one closes.
enum AppActivation {
    static func present(_ window: NSWindow) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window.collectionBehavior.insert(.moveToActiveSpace)
        window.makeKeyAndOrderFront(nil)
        window.makeMain()
    }

    static func restoreAccessoryIfIdle(closing closingWindow: NSWindow? = nil) {
        DispatchQueue.main.async {
            let titledVisible = NSApp.windows.contains { window in
                if window === closingWindow { return false }
                return window.isVisible
                    && window.styleMask.contains(.titled)
                    && window.level == .normal
            }
            if !titledVisible {
                NSApp.setActivationPolicy(.accessory)
            }
        }
    }
}

/// Accessory `NSWindow` instances can refuse key/main status; force both.
final class ChromeWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
