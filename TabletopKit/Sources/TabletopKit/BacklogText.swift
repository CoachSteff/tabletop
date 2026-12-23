import Foundation

/// How typed or pasted text enters BACKLOG.md, where every line means something: a line break in a value could
/// start a section, an item or a field (B-131).
enum BacklogText {
    /// For a value that has one line: each line break becomes a space.
    static func oneLine(_ text: String) -> String {
        lineFeeds(text).replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
    }

    /// For Notes, which may run over more lines: each line break becomes "\n".
    static func lines(_ text: String) -> String {
        lineFeeds(text).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// CR LF is one break, and so are CR, VT, FF, NEL and the Unicode separators on their own.
    private static func lineFeeds(_ text: String) -> String {
        text.replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: CharacterSet.newlines).joined(separator: "\n")
    }
}
