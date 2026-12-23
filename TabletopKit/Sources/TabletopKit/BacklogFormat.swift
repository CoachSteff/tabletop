import Foundation

/// The version of the BACKLOG.md format, in the frontmatter key `format_version` (B-120). A file without the key is
/// from before versions and stays as it is; one with a value this app does not know is shown, never changed.
public struct BacklogFormat: Equatable, Sendable {
    public static let key = "format_version"
    public static let knownVersion = 1

    /// Whether the key and the shapes that came with version 1 may be written. Reading them is always on.
    public let writesNewFormat: Bool

    public init(writesNewFormat: Bool = false) { self.writesNewFormat = writesNewFormat }

    public enum Version: Equatable, Sendable {
        /// No key: a file from before versions.
        case none
        case known
        /// A higher number, or anything that is no version: 0, empty, text, keys that contradict each other.
        case unknown
    }
}

extension BacklogDocument {
    /// What the frontmatter says about the format. Read more loosely than `meta`, with quotes, a comment or a space
    /// before the colon, so that no spelling of a newer version passes for a file without one.
    public var formatVersion: BacklogFormat.Version {
        let values = (frontmatter ?? []).compactMap(Self.formatVersionValue)
        if values.isEmpty { return .none }
        return values.allSatisfy { $0 == String(BacklogFormat.knownVersion) } ? .known : .unknown
    }

    private static func formatVersionValue(_ line: String) -> String? {
        guard line.first?.isWhitespace == false, let colon = line.firstIndex(of: ":"),
              unquoted(line[..<colon]) == BacklogFormat.key else { return nil }
        let value = line[line.index(after: colon)...]
        return unquoted(value.firstRange(of: /\s#/).map { value[..<$0.lowerBound] } ?? value)
    }

    private static func unquoted(_ text: Substring) -> String {
        let text = text.trimmingCharacters(in: .whitespaces)
        guard let quote = text.first, quote == "\"" || quote == "'", text.count > 1, text.last == quote else { return text }
        return String(text.dropFirst().dropLast())
    }
}
