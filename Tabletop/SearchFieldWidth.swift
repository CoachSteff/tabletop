#if os(macOS)
import SwiftUI

/// Keeps the search field of a small board a field, at a width that leaves the save state and the view control on
/// the bar. By itself it grows to 240 pt for a search, which pushes them behind ">>", and shrinks to a button when
/// room is short. SwiftUI has no width for `.searchable`; AppKit's toolbar item lets the field carry one.
struct SearchFieldWidth: NSViewRepresentable {
    /// Only beside the short save state; the bar of a wider board is left to AppKit.
    let on: Bool
    /// How many views the control beside it offers.
    let views: Int
    /// What VoiceOver says for the empty field, whatever shorter prompt it shows.
    let name: String

    func makeNSView(context: Context) -> Holder { Holder() }
    func updateNSView(_ view: Holder, context: Context) {
        view.on = on
        view.others = 376 + 36 * Double(views)
        view.name = name
        view.applySoon()
    }
    static func dismantleNSView(_ view: Holder, coordinator: ()) { view.release() }

    /// As wide as the board, so its own size says how much room the bar has.
    final class Holder: NSView {
        /// AppKit draws a magnifier button in a field under 160 pt, and needs no help from 240 pt on.
        private static let widths = 160.0..<240.0

        var on = false
        /// The points the bar needs beside the field at its fullest: title, add, More, Not saved, Retry and the views.
        var others = 0.0
        var name = ""
        private var constraint: NSLayoutConstraint?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func setFrameSize(_ size: NSSize) {
            super.setFrameSize(size)
            apply()
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            NotificationCenter.default.removeObserver(self)
            guard window != nil else { return release() }
            // SwiftUI makes the field after the board, and again when the bar changes.
            NotificationCenter.default.addObserver(self, selector: #selector(applySoon), name: NSToolbar.willAddItemNotification, object: nil)
            applySoon()
        }

        @objc func applySoon() {
            DispatchQueue.main.async { [weak self] in self?.apply() }
        }

        func release() {
            constraint?.isActive = false
            constraint = nil
        }

        private func apply() {
            guard let field = window?.toolbar?.items.lazy.compactMap({ $0 as? NSSearchToolbarItem }).first?.searchField else { return release() }
            field.setAccessibilityPlaceholderValue(name)
            let width = frame.width - others
            guard on, Self.widths.contains(width) else { return release() }
            if let constraint, constraint.firstItem === field {
                if constraint.constant != width { constraint.constant = width }
            } else {
                release()
                constraint = field.widthAnchor.constraint(equalToConstant: width)
                constraint?.isActive = true
            }
        }
    }
}
#endif
