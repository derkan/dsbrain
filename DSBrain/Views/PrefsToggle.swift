import AppKit
import SwiftUI

/// AppKit checkbox. SwiftUI `Toggle` inside a `ScrollView` in an accessory
/// window often fails to commit clicks even when the control draws a highlight.
struct PrefsToggle: View {
    var title: String
    @Binding var isOn: Bool

    init(_ title: String, isOn: Binding<Bool>) {
        self.title = title
        self._isOn = isOn
    }

    var body: some View {
        Representable(title: title, isOn: $isOn)
            .fixedSize(horizontal: title.isEmpty, vertical: true)
            .frame(maxWidth: title.isEmpty ? nil : .infinity, alignment: .leading)
    }

    private struct Representable: NSViewRepresentable {
        var title: String
        @Binding var isOn: Bool

        func makeCoordinator() -> Coordinator {
            Coordinator(isOn: $isOn)
        }

        func makeNSView(context: Context) -> NSButton {
            let button = NSButton(
                checkboxWithTitle: title,
                target: context.coordinator,
                action: #selector(Coordinator.changed(_:))
            )
            button.allowsMixedState = false
            button.font = .systemFont(ofSize: NSFont.systemFontSize)
            button.lineBreakMode = .byTruncatingTail
            button.setContentHuggingPriority(.defaultHigh, for: .vertical)
            button.setContentHuggingPriority(title.isEmpty ? .required : .defaultLow, for: .horizontal)
            return button
        }

        func updateNSView(_ button: NSButton, context: Context) {
            context.coordinator.isOn = $isOn
            if button.title != title {
                button.title = title
            }
            let state: NSControl.StateValue = isOn ? .on : .off
            if button.state != state {
                button.state = state
            }
            button.isEnabled = context.environment.isEnabled
        }

        final class Coordinator: NSObject {
            var isOn: Binding<Bool>

            init(isOn: Binding<Bool>) {
                self.isOn = isOn
            }

            @objc func changed(_ sender: NSButton) {
                isOn.wrappedValue = sender.state == .on
            }
        }
    }
}
