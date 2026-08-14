import AppKit
import SwiftUI

/// Native split control: main click opens the DSH window; the chevron lists Window / Browser.
struct AgentSplitButton: NSViewRepresentable {
    var onWindow: () -> Void
    var onBrowser: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onWindow: onWindow, onBrowser: onBrowser)
    }

    func makeNSView(context: Context) -> NSSegmentedControl {
        let control = NSSegmentedControl()
        control.segmentCount = 2
        control.trackingMode = .momentary
        control.segmentStyle = .rounded
        control.controlSize = .small
        control.setLabel("Agent", forSegment: 0)
        control.setWidth(52, forSegment: 0)
        control.setImage(
            NSImage(systemSymbolName: "chevron.down", accessibilityDescription: "Agent destination"),
            forSegment: 1
        )
        control.setWidth(22, forSegment: 1)
        control.target = context.coordinator
        control.action = #selector(Coordinator.clicked(_:))

        let menu = NSMenu()
        let windowItem = NSMenuItem(
            title: "Window",
            action: #selector(Coordinator.openWindow),
            keyEquivalent: ""
        )
        windowItem.target = context.coordinator
        let browserItem = NSMenuItem(
            title: "Browser",
            action: #selector(Coordinator.openBrowser),
            keyEquivalent: ""
        )
        browserItem.target = context.coordinator
        menu.addItem(windowItem)
        menu.addItem(browserItem)
        control.setMenu(menu, forSegment: 1)

        control.setAccessibilityLabel("Agent")
        control.setAccessibilityHelp("Open the DSH web UI in a window or the default browser")
        return control
    }

    func updateNSView(_ control: NSSegmentedControl, context: Context) {
        context.coordinator.onWindow = onWindow
        context.coordinator.onBrowser = onBrowser
        if let menu = control.menu(forSegment: 1) {
            for item in menu.items {
                item.target = context.coordinator
            }
        }
        control.target = context.coordinator
    }

    final class Coordinator: NSObject {
        var onWindow: () -> Void
        var onBrowser: () -> Void

        init(onWindow: @escaping () -> Void, onBrowser: @escaping () -> Void) {
            self.onWindow = onWindow
            self.onBrowser = onBrowser
        }

        @objc func clicked(_ sender: NSSegmentedControl) {
            if sender.selectedSegment == 0 {
                onWindow()
            }
        }

        @objc func openWindow() {
            onWindow()
        }

        @objc func openBrowser() {
            onBrowser()
        }
    }
}
