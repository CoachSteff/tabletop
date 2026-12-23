import SwiftUI

/// A hidden field for a token whose binding always holds what the field shows.
/// On the Mac, SwiftUI's SecureField misses text that is put in it without an edit, as an accessibility tool can:
/// the dots show, but the binding stays as it was (B-064).
struct TokenField: View {
    let title: LocalizedStringKey
    @Binding var text: String
    var prompt: Text?
    /// Text inside an empty, bordered field on the Mac; without it the title stands before a plain field, as in a form.
    var placeholder: String?

    var body: some View {
        #if os(macOS)
        if let placeholder {
            MacTokenField(text: $text, placeholder: placeholder).accessibilityLabel(Text(title))
        } else {
            // Not LabeledContent: that leaves the field only part of the row.
            HStack {
                Text(title).accessibilityHidden(true)
                MacTokenField(text: $text).accessibilityLabel(Text(title))
            }
        }
        #else
        SecureField(title, text: $text, prompt: prompt)
            // Not a password: without this iOS offers to save the token in Passwords (B-087).
            .textContentType(.oneTimeCode)
        #endif
    }
}

#if os(macOS)
private struct MacTokenField: NSViewRepresentable {
    @Binding var text: String
    var placeholder: String?

    final class Field: NSSecureTextField {
        var onChange: (String) -> Void = { _ in }

        /// Text put in without an edit sends no change notification, but it does redraw the field.
        override func viewWillDraw() {
            super.viewWillDraw()
            guard currentEditor() == nil else { return }
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                onChange(stringValue)
            }
        }
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        /// The text the binding and the field last agreed on.
        var known: String

        init(known: String) { self.known = known }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? Field else { return }
            field.onChange(field.stringValue)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(known: text) }

    func makeNSView(context: Context) -> Field {
        let field = Field()
        field.stringValue = text
        if placeholder == nil {
            field.isBordered = false
            field.drawsBackground = false
            field.focusRingType = .none
            field.alignment = .right
        } else {
            field.bezelStyle = .roundedBezel
        }
        field.font = .preferredFont(forTextStyle: .body)
        field.delegate = context.coordinator
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    /// The whole width beside the label, as SecureField takes it.
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: Field, context: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite else { return nil }
        return CGSize(width: width, height: nsView.intrinsicContentSize.height)
    }

    func updateNSView(_ field: Field, context: Context) {
        field.placeholderString = placeholder
        // Only a change made by the app goes into the field; the field's own text is never put back to an older one.
        if text != context.coordinator.known {
            context.coordinator.known = text
            if field.stringValue != text { field.stringValue = text }
        }
        field.onChange = { [coordinator = context.coordinator] shown in
            guard shown != coordinator.known else { return }
            coordinator.known = shown
            text = shown
        }
    }
}
#endif
