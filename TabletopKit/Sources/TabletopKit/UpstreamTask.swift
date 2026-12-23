import Foundation

/// One line of a task's Acceptance Criteria or Definition of Done.
public struct UpstreamChecklistItem: Equatable, Sendable {
    /// The position in the list from 1, as upstream counts, whatever number the file has.
    public var index: Int
    public var text: String
    public var checked: Bool
}

/// A task file in the Backlog.md format by MrLesk, with the values its command line gives in JSON
/// (src/markdown/parser.ts and src/formatters/json-output.ts at 6225062). Never written back.
public struct UpstreamTask: Equatable, Sendable {
    /// In upstream's form, `TASK-5.1`: upper case, zeros in front kept.
    public var id: String
    public var title: String
    /// As stored; empty when the file has none.
    public var status: String
    public var dependencies: [String]
    public var description: String?
    public var acceptanceCriteria: [UpstreamChecklistItem]
    public var definitionOfDone: [UpstreamChecklistItem]

    /// Nil when upstream cannot read the file either. It also needs an ID here: without one there is no task to name.
    public init?(file: String) {
        var text = file.hasPrefix("\u{FEFF}") ? String(file.unicodeScalars.dropFirst()) : file
        text = text.replacingOccurrences(of: "\r\n", with: "\n")
        guard let (header, body) = Self.split(text), let fields = try? YAMLValue.mapping(Self.quotingNames(header)) else { return nil }

        let id = fields["id"]?.stringOrEmpty.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !id.isEmpty else { return nil }
        self.id = Self.normalised(id)
        title = fields["title"]?.stringOrEmpty ?? ""
        status = fields["status"]?.stringOrEmpty ?? ""
        switch fields["dependencies"] {
        case .list(let items)?:
            let names = items.compactMap(\.string)
            // A mapping or a list inside the list: upstream refuses the file.
            guard names.count == items.count else { return nil }
            dependencies = names
        case .map?: return nil
        default: dependencies = []
        }

        let sections = UpstreamSections(body)
        description = sections.description
        acceptanceCriteria = sections.checklist(.acceptanceCriteria)
        definitionOfDone = sections.checklist(.definitionOfDone)
    }

    /// The description without HTML comments, which are notes to tools. One quoted as code (`<!--`) is text.
    public var plainDescription: String? {
        guard let description else { return nil }
        let plain = description.replacingOccurrences(of: #"(?<!`)<!--[\s\S]*?-->"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\n[ \t]*\n([ \t]*\n)+"#, with: "\n\n", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return plain.isEmpty ? nil : plain
    }

    /// The lines between `---` and `---`, and what follows. A header may say `--- yaml`; a header that never ends is all header.
    private static func split(_ text: String) -> (header: String, body: String)? {
        let lines = text.components(separatedBy: "\n")
        guard lines[0].hasPrefix("---"), !lines[0].hasPrefix("----"),
              ["", "yaml", "yml"].contains(lines[0].dropFirst(3).trimmingCharacters(in: .whitespaces).lowercased()) else { return nil }
        let end = lines.dropFirst().firstIndex { $0.hasPrefix("---") } ?? lines.count
        var body = lines[min(end, lines.count)...].joined(separator: "\n")
        if end < lines.count { body.removeFirst(3) }
        return (lines[1..<end].joined(separator: "\n"), body.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    /// Upstream quotes `assignee: @name` before it parses, which plain YAML refuses. The names are not shown here, so they go.
    private static func quotingNames(_ header: String) -> String {
        header.replacingOccurrences(of: #"(?m)^(\s*(?:assignee|reporter):)[ \t]*(?:[^\s\['"-].*|\[.*\][ \t]*(?:#.*)?)$"#, with: "$1 ''", options: .regularExpression)
    }

    /// `normalizeTaskId`: a number alone gets `TASK-`, and the whole ID becomes upper case.
    static func normalised(_ id: String) -> String {
        (id.range(of: "^[a-zA-Z]+-.", options: .regularExpression) == nil ? "TASK-" + id : id).uppercased()
    }
}

/// The sections of a task's text, found the way upstream does (src/markdown/structured-sections.ts at 6225062):
/// between marker comments, or under a bare heading in older files. Offsets are UTF-16, as in JavaScript.
struct UpstreamSections {
    enum Checklist: String {
        case acceptanceCriteria = "AC", definitionOfDone = "DOD"
        var title: String { self == .acceptanceCriteria ? "Acceptance Criteria" : "Definition of Done" }
    }

    private enum Section: String, CaseIterable {
        case description = "DESCRIPTION", plan = "PLAN", notes = "NOTES", summary = "FINAL_SUMMARY"
        var title: String {
            switch self {
            case .description: "Description"
            case .plan: "Implementation Plan"
            case .notes: "Implementation Notes"
            case .summary: "Final Summary"
            }
        }
    }

    /// A `<!-- AC:BEGIN -->` or `:END` on a line of its own.
    private struct Marker { let family: String; let begins: Bool; let range: Range<Int> }

    /// Every heading that ends a section without markers.
    private static let titles = ["Description", "Acceptance Criteria", "Acceptance Criteria (Optional)", "Definition of Done",
                                 "Implementation Plan", "Implementation Plan (Optional)",
                                 "Implementation Notes", "Implementation Notes (Optional)", "Notes", "Notes & Comments (Optional)",
                                 "Comments", "Final Summary"]
    private static let questions = "SECTION:QUESTIONS"

    private let text: NSString
    private let markers: [Marker]

    init(_ body: String) {
        text = body as NSString
        let line = Self.regex(#"^<!-- (SECTION:[A-Z][A-Z0-9_]*|COMMENTS|COMMENT|AC|DOD):(BEGIN|END) -->[\t ]*$"#, [.anchorsMatchLines])
        let text = text
        markers = line.matches(in: body, range: NSRange(location: 0, length: text.length)).map {
            Marker(family: text.substring(with: $0.range(at: 1)), begins: text.substring(with: $0.range(at: 2)) == "BEGIN",
                   range: $0.range.location..<NSMaxRange($0.range))
        }
    }

    private static func regex(_ pattern: String, _ options: NSRegularExpression.Options = []) -> NSRegularExpression {
        try! NSRegularExpression(pattern: pattern, options: options.union(.useUnixLineSeparators))
    }

    private func matches(_ regex: NSRegularExpression, in range: Range<Int>) -> [NSTextCheckingResult] {
        regex.matches(in: text as String, range: NSRange(range))
    }

    private func substring(_ range: Range<Int>) -> String { text.substring(with: NSRange(range)) }

    /// What the markers of these families enclose, innermost pairs first; a marker without its other half encloses nothing.
    private func enclosed(_ include: (String) -> Bool) -> [Range<Int>] {
        Set(markers.map(\.family)).filter(include).flatMap { family in
            var open: [Marker] = [], ranges: [Range<Int>] = []
            for marker in markers where marker.family == family {
                if marker.begins { open.append(marker) } else if let begin = open.popLast() {
                    ranges.append(begin.range.lowerBound..<marker.range.upperBound)
                }
            }
            return ranges
        }
    }

    // MARK: Checklists

    /// The items between the list's markers. Without any there, those under its heading. Markers that do not pair up give none.
    func checklist(_ list: Checklist) -> [UpstreamChecklistItem] {
        let foreign = enclosed { $0 != list.rawValue }
        var pairs: [(begin: Marker, end: Marker)] = [], open: Marker?
        for marker in markers where marker.family == list.rawValue && !foreign.contains(marker.range.lowerBound) {
            if marker.begins {
                guard open == nil else { return [] }
                open = marker
            } else {
                guard let begin = open else { return [] }
                pairs.append((begin, marker))
                open = nil
            }
        }
        guard open == nil else { return [] }

        // Only markers right under the heading count; a pair elsewhere is an example in the text.
        let header = Self.regex("(?:^|\\n)(## \(list.title))[\\t ]*\\n(?:[\\t ]*\\n)*[\\t ]*\\z", [.caseInsensitive])
        let marked = pairs.filter { pair in
            matches(header, in: 0..<pair.begin.range.lowerBound).first.map { !foreign.contains($0.range(at: 1).location) } ?? false
        }
        if !marked.isEmpty {
            let numbered = Self.regex(#"^- \[([ x])\] (?:#[0-9]+ )?(.+)$"#, [.anchorsMatchLines])
            return items(numbered, in: marked.map { $0.begin.range.upperBound..<$0.end.range.lowerBound }, except: foreign)
        }

        let headings = matches(Self.regex(#"^##[\t ]+(.+?)[\t ]*$"#, [.anchorsMatchLines]), in: 0..<text.length)
            .filter { !foreign.contains($0.range.location) }
        let bodies = headings.indices.filter {
            text.substring(with: headings[$0].range(at: 1)).trimmingCharacters(in: .whitespaces).lowercased() == list.title.lowercased()
        }.map { NSMaxRange(headings[$0].range)..<($0 + 1 < headings.count ? headings[$0 + 1].range.location : text.length) }
        return items(Self.regex(#"^- \[([ x])\] (.+)$"#, [.anchorsMatchLines]), in: bodies, except: foreign)
    }

    private func items(_ line: NSRegularExpression, in bodies: [Range<Int>], except foreign: [Range<Int>]) -> [UpstreamChecklistItem] {
        bodies.flatMap { matches(line, in: $0) }.filter { !foreign.contains($0.range.location) }.enumerated().map { i, match in
            UpstreamChecklistItem(index: i + 1, text: text.substring(with: match.range(at: 2)),
                                  checked: text.substring(with: match.range(at: 1)) == "x")
        }
    }

    // MARK: Description

    var description: String? {
        // Another section's text may hold a heading or markers that look like the description's.
        var ranges: [(section: Section, range: Range<Int>)] = []
        for section in Section.allCases {
            ranges += blocks(section).map { (section, $0.whole) }
            for match in unmarked(section, leading: "(\\n|^)") {
                let range = match.range.location..<NSMaxRange(match.range)
                if !ranges.contains(where: { $0.range.overlaps(range) }) { ranges.append((section, range)) }
            }
        }
        let others = ranges.filter { $0.section != .description }.map(\.range)
        let body = blocks(.description).first { !others.contains($0.whole.lowerBound) }.map { substring($0.body) }
            ?? unmarked(.description, leading: "(?:^|\\n)()").first { !others.contains($0.range.location) }.map { text.substring(with: $0.range(at: 2)) }
        guard let body = body?.trimmingCharacters(in: .whitespacesAndNewlines), !body.isEmpty else { return nil }
        // Under an empty heading upstream takes the next section for the description; here that would show it twice.
        let first = body.prefix { $0 != "\n" }.trimmingCharacters(in: .whitespaces).lowercased()
        return Self.titles.contains { first == "## " + $0.lowercased() } ? nil : body
    }

    /// The heading with its marker lines. The same markers inside it are counted, so it ends at its own last one.
    private func blocks(_ section: Section) -> [(whole: Range<Int>, body: Range<Int>)] {
        let family = "SECTION:" + section.rawValue
        let own = markers.filter { $0.family == family }
        let header = Self.regex("(?:^|\\n)(## \(section.title))\\s*\\n\\s*\\z", [.caseInsensitive])
        var blocks: [(whole: Range<Int>, body: Range<Int>)] = [], from = 0
        while let first = own.indices.first(where: { $0 >= from && own[$0].begins }) {
            from = first + 1
            guard let start = matches(header, in: 0..<own[first].range.lowerBound).first?.range(at: 1).location else { continue }
            var depth = 0
            guard let last = own.indices.first(where: {
                guard $0 >= first else { return false }
                depth += own[$0].begins ? 1 : -1
                return depth == 0
            }) else { continue }
            blocks.append((start..<own[last].range.upperBound, own[first].range.upperBound..<own[last].range.lowerBound))
            from = last + 1
        }
        return blocks
    }

    /// The heading and the text up to the next heading upstream knows, or the end. The questions block is not part of any.
    private func unmarked(_ section: Section, leading: String) -> [NSTextCheckingResult] {
        let next = Self.titles.filter { $0 != section.title }.map(NSRegularExpression.escapedPattern).joined(separator: "|")
        let pattern = Self.regex("\(leading)## \(section.title)\\s*\\n([\\s\\S]*?)(?=\\n+## (?:\(next))(?:\\s|\\z)|\\n*\\z)", [.caseInsensitive])
        guard let block = questionsBlock else { return matches(pattern, in: 0..<text.length) }
        return matches(pattern, in: 0..<block.lowerBound) + matches(pattern, in: block.upperBound..<text.length)
    }

    private var questionsBlock: Range<Int>? {
        let others = enclosed { $0 != Self.questions }
        let own = markers.filter { $0.family == Self.questions && !others.contains($0.range.lowerBound) }
        guard own.count == 2, own[0].begins, !own[1].begins else { return nil }
        let header = Self.regex("(?:^|\\n)(## Questions & answers)\\s*\\z")
        let start = matches(header, in: 0..<own[0].range.lowerBound).first?.range(at: 1).location ?? own[0].range.lowerBound
        return start..<own[1].range.upperBound
    }
}

private extension [Range<Int>] {
    func contains(_ index: Int) -> Bool { contains { $0.contains(index) } }
}
