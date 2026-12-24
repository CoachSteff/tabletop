import Foundation

/// The six sections of the backlog skill's format. A section is an item's status.
public enum SectionKind: String, CaseIterable, Sendable, Codable {
    case doing = "Doing"
    case ready = "Ready"
    case open = "Open"
    case blocked = "Blocked"
    case done = "Done"
    case dropped = "Dropped"

    public var isClosed: Bool { self == .done || self == .dropped }
}

public enum Priority: String, CaseIterable, Sendable, Codable, Comparable {
    case p1 = "P1"
    case p2 = "P2"
    case p3 = "P3"

    public static func < (a: Priority, b: Priority) -> Bool { a.rawValue < b.rawValue }
}

/// One `### B-005 Title  `P1`` block. The body keeps its raw lines so that anything the app
/// does not understand is written back unchanged.
public struct BacklogItem: Equatable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var priority: Priority?
    public var body: [String]

    public init(id: String, title: String, priority: Priority?, body: [String] = []) {
        self.id = id
        self.title = title
        self.priority = priority
        self.body = body
    }

    /// The heading as it was in the file, reused while id, title and priority are unchanged.
    var rawHeading: String?

    public var heading: String {
        if let rawHeading, let parsed = BacklogDocument.parseHeading(rawHeading),
           parsed.id == id, parsed.title == title, parsed.priority == priority {
            return rawHeading
        }
        var h = "### \(id) \(title)"
        if let priority { h += "  `\(priority.rawValue)`" }
        return h
    }

    /// Keeps its line breaks: its further lines are those indented by two spaces directly under it.
    static let notesKey = "Notes"

    /// A question and its answer may wrap; they read as one line, joined by spaces.
    private static let wrappedKeys: Set = ["Waiting on", "Answer"]

    /// The value of a `- Key: value` line, or nil when the line is absent. Notes, `Waiting on` and `Answer`
    /// include their further lines.
    public func field(_ key: String) -> String? {
        guard let index = body.firstIndex(where: { Self.parseField($0)?.0 == key }),
              let value = field(at: index)?.value else { return nil }
        guard key == Self.notesKey else { return value }
        var lines = [value] + body[(index + 1)..<end(of: key, at: index)].map { String($0.dropFirst(2)) }
        if lines.count > 1, value.isEmpty { lines.removeFirst() }
        return lines.joined(separator: "\n")
    }

    /// Replace the `- Key:` line, append it when missing, or remove it when value is nil. A line break in the
    /// value becomes a space, except in Notes, whose further lines are indented so that none reads as anything else.
    public mutating func setField(_ key: String, _ value: String?) {
        let lines = value.map { value -> [String] in
            let parts = key == Self.notesKey ? BacklogText.lines(value).components(separatedBy: "\n") : [BacklogText.oneLine(value)]
            return ["- \(key): \(parts[0])"] + parts.dropFirst().map { "  " + $0 }
        } ?? []
        if let index = body.firstIndex(where: { Self.parseField($0)?.0 == key }) {
            body.replaceSubrange(index..<end(of: key, at: index), with: lines)
        } else {
            let end = body.lastIndex(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }).map { $0 + 1 } ?? 0
            body.insert(contentsOf: lines, at: end)
        }
    }

    /// Past the field's line and the lines that continue it: what is read is what a new value replaces.
    func end(of key: String, at index: Int) -> Int {
        let rest = body[(index + 1)...]
        if key == Self.notesKey { return rest.firstIndex { !$0.hasPrefix("  ") } ?? body.count }
        guard Self.wrappedKeys.contains(key) else { return index + 1 }
        return rest.firstIndex { $0.hasPrefix("- ") || BacklogDocument.isBlank($0) || Self.isHeadingOrRule($0) } ?? body.count
    }

    /// A Markdown heading or rule, indented or not. It is never part of the text above it, so no edit takes it along.
    private static func isHeadingOrRule(_ line: String) -> Bool {
        let line = line.trimmingCharacters(in: .whitespaces)
        return line.prefixMatch(of: /#{1,6}(\s|$)/) != nil || line.wholeMatch(of: /([-*_])(\s*\1){2,}/) != nil
    }

    /// The field that starts on this line, or nil when none does. Of Notes this is the first line only.
    func field(at index: Int) -> (key: String, value: String)? {
        guard let (key, value) = Self.parseField(body[index]) else { return nil }
        let rest = Self.wrappedKeys.contains(key) ? body[(index + 1)..<end(of: key, at: index)] : []
        if rest.isEmpty { return (key, value) }
        let lines = [value] + rest.map { $0.trimmingCharacters(in: .whitespaces) }
        return (key, lines.filter { !BacklogDocument.isBlank($0) }.joined(separator: " "))
    }

    /// Fields in body order, for display. Lines that are not fields are skipped.
    public var fields: [(key: String, value: String)] {
        body.indices.compactMap { field(at: $0) }
    }

    /// What the `Done when` line holds until there is one.
    static let noDoneWhen = "(not yet defined)"

    public var doneWhen: String? {
        guard let v = field("Done when")?.trimmingCharacters(in: .whitespaces), !v.isEmpty,
              v != Self.noDoneWhen else { return nil }
        return v
    }

    /// The read-only sprint line written by the sprint skill.
    public var sprint: String? { field("Sprint") }

    static func parseField(_ line: String) -> (String, String)? {
        guard line.hasPrefix("- "), let colon = line.firstIndex(of: ":") else { return nil }
        let key = line[line.index(line.startIndex, offsetBy: 2)..<colon]
        guard !key.isEmpty, key.allSatisfy({ $0.isLetter || $0 == " " }) else { return nil }
        var value = line[line.index(after: colon)...]
        if value.hasPrefix(" ") { value = value.dropFirst() }
        return (String(key), String(value))
    }
}

public struct BacklogSection: Equatable, Sendable {
    public var title: String
    public var intro: [String]
    public var items: [BacklogItem]

    public var kind: SectionKind? { SectionKind(rawValue: title.trimmingCharacters(in: .whitespaces)) }
}

public struct BacklogDocument: Equatable, Sendable {
    public var endsWithNewline = true
    public var frontmatter: [String]?
    public var preamble: [String]
    public var sections: [BacklogSection]

    // MARK: Parsing

    public init(parsing text: String) {
        var lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        endsWithNewline = text.isEmpty || text.hasSuffix("\n")
        if text.hasSuffix("\n") || text.isEmpty { lines.removeLast() }
        frontmatter = nil
        if lines.first == "---", let end = lines.dropFirst().firstIndex(of: "---") {
            frontmatter = Array(lines[1..<end])
            lines = Array(lines[(end + 1)...])
        }

        var preamble: [String] = []
        var sections: [BacklogSection] = []
        for line in lines {
            if line.hasPrefix("## ") {
                sections.append(BacklogSection(title: String(line.dropFirst(3)), intro: [], items: []))
            } else if sections.isEmpty {
                preamble.append(line)
            } else if line.hasPrefix("### "), let item = Self.parseHeading(line) {
                sections[sections.count - 1].items.append(item)
            } else if sections[sections.count - 1].items.isEmpty {
                sections[sections.count - 1].intro.append(line)
            } else {
                let s = sections.count - 1
                sections[s].items[sections[s].items.count - 1].body.append(line)
            }
        }

        self.preamble = preamble
        self.sections = sections
    }

    static func parseHeading(_ line: String) -> BacklogItem? {
        let rest = line.dropFirst(4).trimmingCharacters(in: .whitespaces)
        guard let space = rest.firstIndex(of: " ") ?? Optional(rest.endIndex) else { return nil }
        let id = String(rest[..<space])
        guard id.hasPrefix("B-"), Int(id.dropFirst(2)) != nil else { return nil }
        var title = rest[space...].trimmingCharacters(in: .whitespaces)
        var priority: Priority?
        for p in Priority.allCases where title.hasSuffix("`\(p.rawValue)`") {
            priority = p
            title = String(title.dropLast(p.rawValue.count + 2)).trimmingCharacters(in: .whitespaces)
        }
        var item = BacklogItem(id: id, title: title, priority: priority)
        item.rawHeading = line
        return item
    }

    /// Whether this is a backlog at all: frontmatter, or at least one of the six sections. A blank file is
    /// one that still has to be filled. Anything else is text Tabletop must not write on top of (B-068).
    public var isRecognisable: Bool {
        frontmatter != nil || sections.contains { $0.kind != nil } || (sections.isEmpty && preamble.allSatisfy(Self.isBlank))
    }

    static func isBlank(_ line: String) -> Bool { line.trimmingCharacters(in: .whitespaces).isEmpty }

    static func trimTrailingBlank(_ lines: [String]) -> [String] {
        var l = lines[...]
        while let b = l.last, isBlank(b) { l = l.dropLast() }
        return Array(l)
    }

    // MARK: Writing

    /// Lines are stored raw, blank lines included, so an untouched file is written back byte for byte.
    public var text: String {
        var out: [String] = []
        if let frontmatter { out += ["---"] + frontmatter + ["---"] }
        out += preamble
        for section in sections {
            out.append("## \(section.title)")
            out += section.intro
            for item in section.items {
                out.append(item.heading)
                out += item.body
            }
        }
        return out.joined(separator: "\n") + (endsWithNewline ? "\n" : "")
    }

    // MARK: Layout

    /// How this file spaces things, so new and moved items match the rest of it.
    struct Style {
        var blankBetweenItems = false
        var blankAfterHeading = false
    }

    var style: Style {
        var between = (yes: 0, no: 0)
        var afterHeading = (yes: 0, no: 0)
        for section in sections where !section.items.isEmpty {
            if section.intro.last.map(Self.isBlank) == true { afterHeading.yes += 1 } else { afterHeading.no += 1 }
            for item in section.items.dropLast() {
                if item.body.last.map(Self.isBlank) == true { between.yes += 1 } else { between.no += 1 }
            }
        }
        return Style(blankBetweenItems: between.yes > between.no, blankAfterHeading: afterHeading.yes > afterHeading.no)
    }

    /// Re-space one section after items were added, removed or moved.
    mutating func normalize(section s: Int, style: Style) {
        let isLast = s == sections.count - 1
        let gapAfterSection = isLast ? [] : [""]
        var section = sections[s]
        let intro = Self.trimTrailingBlank(section.intro)
        if section.items.isEmpty {
            section.intro = intro + gapAfterSection
        } else {
            section.intro = intro.isEmpty ? (style.blankAfterHeading ? [""] : []) : intro + [""]
            for i in section.items.indices {
                let body = Self.trimTrailingBlank(section.items[i].body)
                let isLastItem = i == section.items.count - 1
                section.items[i].body = body + (isLastItem ? gapAfterSection : (style.blankBetweenItems ? [""] : []))
            }
        }
        sections[s] = section
    }

    /// Re-space every section whose items changed compared with `old`, and the one above it.
    mutating func normalizeChanged(from old: BacklogDocument) {
        let style = old.sections.isEmpty ? Style() : old.style
        let before = Dictionary(old.sections.map { ($0.title, $0.items.map(\.id)) }, uniquingKeysWith: { a, _ in a })
        var touched = Set<Int>()
        for (i, section) in sections.enumerated() where before[section.title] != section.items.map(\.id) {
            touched.insert(i)
            if i > 0 { touched.insert(i - 1) }
        }
        if old.sections.count != sections.count, let last = sections.indices.last { touched.insert(last) }
        for i in touched.sorted() { normalize(section: i, style: style) }
    }

    // MARK: Frontmatter

    public func meta(_ key: String) -> String? {
        frontmatter?.compactMap { line -> String? in
            guard line.hasPrefix("\(key):") else { return nil }
            return line.dropFirst(key.count + 1).trimmingCharacters(in: .whitespaces)
        }.first
    }

    public mutating func setMeta(_ key: String, _ value: String) {
        var fm = frontmatter ?? []
        if let i = fm.firstIndex(where: { $0.hasPrefix("\(key):") }) {
            fm[i] = "\(key): \(value)"
        } else {
            fm.append("\(key): \(value)")
        }
        frontmatter = fm
    }

    /// `next_id` from the frontmatter, never lower than one past the highest item ID in the file, and past any
    /// number the text already uses as `B-<digits>`: in the preamble, a note or a heading that is no item here.
    /// A high number that is only mentioned is stepped over when it is reached; it does not raise the numbering.
    public var nextID: Int {
        let declared = meta("next_id").flatMap { Int($0) } ?? 1
        let highest = allItems.compactMap { Int($0.item.id.dropFirst(2)) }.max() ?? 0
        let mentioned = Set(text.matches(of: /B-([0-9]+)/).compactMap { Int($0.1) })
        var next = max(declared, highest + 1)
        while mentioned.contains(next) { next += 1 }
        return next
    }

    public var title: String? { meta("title") }

    // MARK: Lookup

    public var allItems: [(section: SectionKind?, item: BacklogItem)] {
        sections.flatMap { s in s.items.map { (s.kind, $0) } }
    }

    public func locate(_ id: String) -> (section: Int, index: Int)? {
        for (s, section) in sections.enumerated() {
            if let i = section.items.firstIndex(where: { $0.id == id }) { return (s, i) }
        }
        return nil
    }

    public func item(_ id: String) -> BacklogItem? {
        locate(id).map { sections[$0.section].items[$0.index] }
    }

    public func sectionKind(of id: String) -> SectionKind? {
        locate(id).flatMap { sections[$0.section].kind }
    }

    public func items(in kind: SectionKind) -> [BacklogItem] {
        sections.first { $0.kind == kind }?.items ?? []
    }

    /// Index of the section for `kind`, inserting it in canonical order when missing.
    public mutating func ensureSection(_ kind: SectionKind) -> Int {
        if let i = sections.firstIndex(where: { $0.kind == kind }) { return i }
        let order = SectionKind.allCases
        let rank = order.firstIndex(of: kind)!
        let insertAt = sections.firstIndex { s in
            guard let k = s.kind else { return false }
            return order.firstIndex(of: k)! > rank
        } ?? sections.count
        sections.insert(BacklogSection(title: kind.rawValue, intro: [], items: []), at: insertAt)
        return insertAt
    }

    // MARK: New file

    public static func empty(project: String, date: String, format: BacklogFormat = BacklogFormat()) -> BacklogDocument {
        var doc = BacklogDocument(parsing: "")
        doc.frontmatter = [
            "title: Backlog — \(BacklogText.oneLine(project))",
            "project: \(BacklogText.oneLine(project))",
            "next_id: 1",
            "last_groomed: \(date)",
        ]
        if format.writesNewFormat { doc.setMeta(BacklogFormat.key, String(BacklogFormat.knownVersion)) }
        doc.preamble = [""]
        doc.sections = SectionKind.allCases.map { BacklogSection(title: $0.rawValue, intro: [""], items: []) }
        doc.sections[doc.sections.count - 1].intro = []
        return doc
    }

    public static func formatID(_ n: Int) -> String { String(format: "B-%03d", n) }
}
