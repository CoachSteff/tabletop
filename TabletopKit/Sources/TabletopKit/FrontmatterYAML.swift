import Foundation

/// The part of YAML that task files use, read strictly: block and inline mappings and lists, plain, quoted, folded (`>`)
/// and literal (`|`) text, and comments. Anything else, such as anchors and tags, throws, and so does what upstream's
/// parser (js-yaml 4) refuses: a file is then shown as unreadable instead of with half its fields.
/// `UpstreamConfig` is the lenient reader for the config; it skips what it does not know.
enum YAMLValue: Equatable, Sendable {
    case null
    /// `quoted` also stands for `>` and `|`: text that is never a number, true or null.
    case text(String, quoted: Bool)
    case list([YAMLValue])
    case map([String: YAMLValue])

    struct Malformed: Error {}

    static func mapping(_ yaml: String) throws -> [String: YAMLValue] {
        var reader = YAMLReader(yaml)
        return try reader.document()
    }

    /// The value as JavaScript's `String()` writes it, as upstream does: `5.10` is the number 5.1. A date stays as written.
    var string: String? {
        switch self {
        case .null: return "null"
        case .text(let text, quoted: true): return text
        case .text(let text, quoted: false):
            if ["true", "True", "TRUE"].contains(text) { return "true" }
            if ["false", "False", "FALSE"].contains(text) { return "false" }
            guard text.range(of: #"^[-+]?([0-9][0-9_]*(\.[0-9_]*)?|\.[0-9][0-9_]*)([eE][-+]?[0-9]+)?$"#, options: .regularExpression) != nil,
                  !text.hasSuffix("_"), let number = Double(text.replacingOccurrences(of: "_", with: "")), abs(number) < 1e15 else { return text }
            return number == number.rounded() ? String(Int(number)) : String(number)
        case .list, .map: return nil
        }
    }

    /// `String(value || "")`: nothing, false and zero become empty.
    var stringOrEmpty: String {
        if self == .null { return "" }
        if case .list(let items) = self { return items.map { $0 == .null ? "" : $0.string ?? "" }.joined(separator: ",") }
        if case .text(_, quoted: false) = self, let string, string == "false" || string == "0" { return "" }
        return string ?? ""
    }
}

private struct YAMLReader {
    typealias Malformed = YAMLValue.Malformed
    private let chars: [Unicode.Scalar]
    private var i = 0

    /// Lines end in \n only.
    init(_ text: String) { chars = Array((text.hasSuffix("\n") ? text : text + "\n").unicodeScalars) }

    private var c: Unicode.Scalar? { i < chars.count ? chars[i] : nil }
    private func at(_ offset: Int) -> Unicode.Scalar? { i + offset < chars.count ? chars[i + offset] : nil }
    /// A space, a tab, the end of a line or of the text.
    private static func isBlank(_ c: Unicode.Scalar?) -> Bool { c == nil || c == " " || c == "\t" || c == "\n" }

    mutating func document() throws -> [String: YAMLValue] {
        guard let indent = try nextLine() else { return [:] }
        let value = try node(at: indent, parent: -1)
        guard case .map(let map) = value, try nextLine() == nil else { throw Malformed() }
        return map
    }

    // MARK: Lines

    /// Moves to the first character of the next line with content, from the start of a line, and gives its indentation.
    private mutating func nextLine() throws -> Int? {
        while c != nil {
            let start = i
            while c == " " { i += 1 }
            let indent = i - start, content = i
            while c == "\t" || c == " " { i += 1 }
            if c == "\n" { i += 1; continue }
            if c == "#" { skipToNextLine(); continue }
            if c == nil { return nil }
            // A tab cannot indent.
            guard i == content else { throw Malformed() }
            return indent
        }
        return nil
    }

    private mutating func skipToNextLine() {
        while let d = c { i += 1; if d == "\n" { return } }
    }

    /// The start of the line `i` is on.
    private var lineStart: Int {
        var s = i
        while s > 0, chars[s - 1] != "\n" { s -= 1 }
        return s
    }

    /// Nothing but a comment may follow on the line a value ends on.
    private mutating func endLine() throws {
        let start = i
        while c == " " || c == "\t" { i += 1 }
        if c == "#", i > start { skipToNextLine(); return }
        guard c == "\n" || c == nil else { throw Malformed() }
        i += 1
    }

    // MARK: Blocks

    private var isDash: Bool { c == "-" && Self.isBlank(at(1)) }

    /// What starts at `i`, in column `column`: a list, a mapping or a single value.
    private mutating func node(at column: Int, parent: Int) throws -> YAMLValue {
        if isDash { return try list(at: column) }
        if startsMapping() { return try mapping(at: column) }
        return try inlineValue(parent: parent)
    }

    private mutating func list(at column: Int) throws -> YAMLValue {
        var items: [YAMLValue] = []
        while true {
            guard isDash else { throw Malformed() }
            i += 1
            items.append(try value(parent: column, afterDash: true))
            let mark = i
            guard let next = try nextLine(), next >= column else { i = mark; return .list(items) }
            guard next == column else { throw Malformed() }
            // A mapping's list may sit in the column of its keys; the next key ends it.
            if !isDash { i = mark; return .list(items) }
        }
    }

    private mutating func mapping(at column: Int) throws -> YAMLValue {
        var map: [String: YAMLValue] = [:]
        while true {
            guard !isDash, startsMapping() else { throw Malformed() }
            let name = try key()
            let value = try value(parent: column, afterDash: false)
            guard map.updateValue(value, forKey: name) == nil else { throw Malformed() }
            let mark = i
            guard let next = try nextLine(), next >= column else { i = mark; return .map(map) }
            guard next == column else { throw Malformed() }
        }
    }

    /// The value after `key:` or `-`: on the same line, or in the lines below it.
    private mutating func value(parent: Int, afterDash: Bool) throws -> YAMLValue {
        while c == " " || c == "\t" { i += 1 }
        if c == "\n" || c == "#" || c == nil {
            skipToNextLine()
            let mark = i
            guard let indent = try nextLine() else { i = mark; return .null }
            if indent > parent { return try node(at: indent, parent: parent) }
            if !afterDash, indent == parent, isDash { return try list(at: indent) }
            i = mark
            return .null
        }
        if afterDash, isDash || startsMapping() { return try node(at: i - lineStart, parent: parent) }
        return try inlineValue(parent: parent)
    }

    /// Whether the line from here is `key:`, without moving.
    private func startsMapping() -> Bool {
        var probe = self
        return (try? probe.key()) != nil
    }

    private mutating func key() throws -> String {
        let name: String
        if c == "\"" || c == "'" {
            let start = i
            name = try quoted()
            guard !chars[start..<i].contains("\n") else { throw Malformed() }
        } else {
            try checkPlainStart()
            let start = i
            while let d = c, d != "\n", !(d == ":" && Self.isBlank(at(1))) {
                if d == "#", i > start, Self.isBlank(chars[i - 1]) { throw Malformed() }
                i += 1
            }
            name = Self.string(chars[start..<i]).trimmingCharacters(in: .whitespaces)
        }
        while c == " " || c == "\t" { i += 1 }
        guard c == ":", Self.isBlank(at(1)) else { throw Malformed() }
        i += 1
        return name
    }

    /// A value that is no block mapping or list, up to and including the end of its last line.
    private mutating func inlineValue(parent: Int) throws -> YAMLValue {
        switch c {
        case "|", ">": return .text(try block(parent: parent), quoted: true)
        case "\"", "'":
            let text = try quoted()
            try endLine()
            return .text(text, quoted: true)
        case "[", "{":
            let value = try flow()
            try endLine()
            return value
        default: return Self.plain(try plain(parent: parent))
        }
    }

    // MARK: Text

    private static func string(_ scalars: some Sequence<Unicode.Scalar>) -> String {
        var view = String.UnicodeScalarView()
        view.append(contentsOf: scalars)
        return String(view)
    }

    private static func plain(_ text: String) -> YAMLValue {
        ["", "~", "null", "Null", "NULL"].contains(text) ? .null : .text(text, quoted: false)
    }

    private func checkPlainStart(inFlow: Bool = false) throws {
        guard let c, !"&*!|>'\"%@`#,[]{}".unicodeScalars.contains(c) else { throw Malformed() }
        if c == "-" || c == "?" || c == ":" {
            let next = at(1)
            guard !Self.isBlank(next), !(inFlow && ",[]{}".unicodeScalars.contains(next!)) else { throw Malformed() }
        }
    }

    /// Text without quotes. Deeper lines below continue it, joined by a space; an empty line stays as a line break.
    private mutating func plain(parent: Int) throws -> String {
        try checkPlainStart()
        var text = "", breaks = 0
        while true {
            let start = i
            var comment = false
            while let d = c, d != "\n" {
                if d == ":", Self.isBlank(at(1)) { throw Malformed() }
                if d == "#", i > start, Self.isBlank(chars[i - 1]) { comment = true; break }
                i += 1
            }
            if !text.isEmpty { text += breaks > 1 ? String(repeating: "\n", count: breaks - 1) : " " }
            text += Self.string(chars[start..<i]).trimmingCharacters(in: .whitespaces)
            skipToNextLine()
            if comment { return text }
            breaks = 1
            let mark = i
            while c != nil {
                let line = i
                while c == " " { i += 1 }
                let indent = i - line
                while c == " " || c == "\t" { i += 1 }
                if c == "\n" { i += 1; breaks += 1; continue }
                if c == nil || c == "#" || indent <= parent { i = mark; return text }
                break
            }
            if c == nil { i = mark; return text }
        }
    }

    /// `"…"` or `'…'`, over more lines when need be.
    private mutating func quoted() throws -> String {
        let quote = c!
        i += 1
        var text = String.UnicodeScalarView()
        /// How much of `text` an escape wrote, so that folding does not trim it.
        var kept = 0
        while let d = c {
            i += 1
            if d == quote {
                guard quote == "'", c == "'" else { return String(text) }
                text.append("'")
                i += 1
            } else if d == "\n" {
                while text.count > kept, let last = text.last, last == " " || last == "\t" { text.removeLast() }
                text.append(contentsOf: foldedBreaks().unicodeScalars)
                kept = text.count
            } else if d == "\\", quote == "\"" {
                guard let escaped = c else { throw Malformed() }
                i += 1
                if escaped == "\n" {
                    let breaks = foldedBreaks()
                    if breaks != " " { text.append(contentsOf: breaks.unicodeScalars) }
                } else {
                    text.append(try escape(escaped))
                }
                kept = text.count
            } else {
                text.append(d)
            }
        }
        throw Malformed()
    }

    /// After a line break inside quotes: a space, or the empty lines that follow as line breaks.
    private mutating func foldedBreaks() -> String {
        var empty = 0
        while c == " " || c == "\t" || c == "\n" {
            if c == "\n" { empty += 1 }
            i += 1
        }
        return empty == 0 ? " " : String(repeating: "\n", count: empty)
    }

    private mutating func escape(_ d: Unicode.Scalar) throws -> Unicode.Scalar {
        let digits: Int
        switch d {
        case "0": return "\0"
        case "a": return "\u{07}"
        case "b": return "\u{08}"
        case "t", "\t": return "\t"
        case "n": return "\n"
        case "v": return "\u{0B}"
        case "f": return "\u{0C}"
        case "r": return "\r"
        case "e": return "\u{1B}"
        case " ", "\"", "/", "\\": return d
        case "N": return "\u{85}"
        case "_": return "\u{A0}"
        case "L": return "\u{2028}"
        case "P": return "\u{2029}"
        case "x": digits = 2
        case "u": digits = 4
        case "U": digits = 8
        default: throw Malformed()
        }
        func hex(_ digits: Int) throws -> UInt32 {
            guard i + digits <= chars.count, let code = UInt32(Self.string(chars[i..<(i + digits)]), radix: 16) else { throw Malformed() }
            return code
        }
        var code = try hex(digits)
        i += digits
        // An emoji may be written as two \u escapes.
        if (0xD800..<0xDC00).contains(code), c == "\\", at(1) == "u" {
            i += 2
            let low = try hex(4)
            guard (0xDC00..<0xE000).contains(low) else { throw Malformed() }
            i += 4
            code = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00)
        }
        guard let scalar = Unicode.Scalar(code) else { throw Malformed() }
        return scalar
    }

    /// `|` keeps its line breaks, `>` joins its lines with spaces. `-` drops the last line break, `+` keeps all.
    private mutating func block(parent: Int) throws -> String {
        let folds = c == ">"
        i += 1
        var chomp: Unicode.Scalar?, indent = parent + 1, isKnown = false
        while let d = c, !Self.isBlank(d) {
            if d == "-" || d == "+", chomp == nil {
                chomp = d
            } else if !isKnown, ("1"..."9").contains(d) {
                indent = parent + Int(d.value - 48)
                isKnown = true
            } else {
                throw Malformed()
            }
            i += 1
        }
        try endLine()
        var text = "", empty = 0, started = false, afterDeeper = false
        while c != nil {
            let start = i
            while c == " ", !isKnown || i - start < indent { i += 1 }
            let found = i - start
            if c == "\n" { i += 1; empty += 1; continue }
            if !isKnown, found >= indent {
                indent = found
                isKnown = true
            }
            guard c != nil, found >= indent else { i = start; break }
            let breaks = String(repeating: "\n", count: started ? empty + 1 : empty)
            if !folds {
                text += breaks
            } else if c == " " || c == "\t" {
                afterDeeper = true
                text += breaks
            } else if afterDeeper {
                afterDeeper = false
                text += String(repeating: "\n", count: empty + 1)
            } else if empty == 0 {
                if started { text += " " }
            } else {
                text += String(repeating: "\n", count: empty)
            }
            started = true
            empty = 0
            let from = i
            while let d = c, d != "\n" { i += 1; _ = d }
            text += Self.string(chars[from..<i])
            i += 1
        }
        if chomp == "+" {
            text += String(repeating: "\n", count: started ? empty + 1 : empty)
        } else if chomp == nil, started {
            text += "\n"
        }
        return text
    }

    // MARK: Inline lists and mappings

    private mutating func skipSpaceInFlow() {
        while let d = c {
            if d == "#", i > 0, Self.isBlank(chars[i - 1]) { skipToNextLine() } else if Self.isBlank(d) { i += 1 } else { return }
        }
    }

    private mutating func flow() throws -> YAMLValue {
        let isMap = c == "{", close: Unicode.Scalar = isMap ? "}" : "]"
        i += 1
        var items: [YAMLValue] = [], map: [String: YAMLValue] = [:]
        while true {
            skipSpaceInFlow()
            guard let d = c else { throw Malformed() }
            if d == close {
                i += 1
                return isMap ? .map(map) : .list(items)
            }
            let item = try flowNode()
            skipSpaceInFlow()
            var pair: YAMLValue?
            if c == ":" {
                i += 1
                skipSpaceInFlow()
                pair = c == "," || c == close ? .null : try flowNode()
                skipSpaceInFlow()
            }
            if isMap {
                guard map.updateValue(pair ?? .null, forKey: item.string ?? "") == nil else { throw Malformed() }
            } else {
                items.append(pair.map { .map([item.string ?? "": $0]) } ?? item)
            }
            if c == "," { i += 1 } else if c != close { throw Malformed() }
        }
    }

    private mutating func flowNode() throws -> YAMLValue {
        if c == "[" || c == "{" { return try flow() }
        if c == "\"" || c == "'" { return .text(try quoted(), quoted: true) }
        try checkPlainStart(inFlow: true)
        let start = i
        while let d = c, !",[]{}".unicodeScalars.contains(d) {
            if d == ":", Self.isBlank(at(1)) || ",[]{}".unicodeScalars.contains(at(1)!) { break }
            if d == "#", Self.isBlank(chars[i - 1]) { break }
            i += 1
        }
        let words = Self.string(chars[start..<i]).components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        return Self.plain(words.filter { !$0.isEmpty }.joined(separator: " "))
    }
}
