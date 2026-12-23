import Foundation

/// The two checklists an item can hold, each under a header line of its own (B-121).
public enum ChecklistKind: String, CaseIterable, Sendable {
    /// Is it what was asked? One of these counts as criteria, as a `Done when` does.
    case acceptance = "Acceptance criteria"
    /// Is it finished properly?
    case done = "Definition of Done"
}

public struct ChecklistLine: Equatable, Sendable {
    public var text: String
    public var checked: Bool

    public init(_ text: String, checked: Bool = false) {
        self.text = text
        self.checked = checked
    }
}

/// Which line an edit is about, found by its text so that it can be replayed on a newer file. Lines can share
/// a text: `index` and `count` say which of how many. With another number of them the line is not guessed at.
public struct ChecklistRef: Equatable, Sendable {
    public var text: String
    public var index: Int
    public var count: Int

    public init(_ text: String, index: Int = 0, count: Int = 1) {
        self.text = text
        self.index = index
        self.count = count
    }
}

/// One change to one line.
public enum ChecklistChange: Equatable, Sendable {
    case tick(ChecklistRef, Bool)
    /// At the end of the list. The first line brings the header along.
    case add(ChecklistLine)
    case reword(ChecklistRef, to: String)
    /// The last line takes the header along.
    case remove(ChecklistRef)
}

extension BacklogItem {
    public func checklist(_ kind: ChecklistKind) -> [ChecklistLine] {
        checklistLines(kind).compactMap { Self.parseChecklistLine(body[$0]) }
    }

    /// What Ready and Doing ask for: a `Done when`, or at least one acceptance criterion.
    public var hasCriteria: Bool { doneWhen != nil || !checklistLines(.acceptance).isEmpty }

    /// The first header with a checklist line below it. Any other one is ordinary text.
    func checklistHeader(_ kind: ChecklistKind) -> Int? {
        emptyHeaders(kind).first { !checklistLines(below: $0).isEmpty }
    }

    /// The edit's own lines are changed; every other line of the body stays as it is.
    mutating func apply(_ change: ChecklistChange, to kind: ChecklistKind) throws {
        switch change {
        case let .tick(ref, checked):
            let line = try resolve(ref, in: kind)
            guard Self.parseChecklistLine(body[line])?.checked != checked, let open = body[line].firstIndex(of: "[") else { return }
            body[line].replaceSubrange(body[line].index(after: open)..<body[line].firstIndex(of: "]")!, with: checked ? "x" : " ")
        case let .add(new):
            let text = try criterion(new.text), mark = new.checked ? "x" : " "
            if let header = checklistHeader(kind) ?? emptyHeaders(kind).first {
                let indent = checklistLines(below: header).first.map { body[$0].prefix(while: \.isWhitespace) } ?? "  "
                body.insert("\(indent)- [\(mark)] \(text)", at: end(ofTextBelow: header))
            } else {
                body.insert(contentsOf: ["- \(kind.rawValue):", "  - [\(mark)] \(text)"], at: BacklogDocument.trimTrailingBlank(body).count)
            }
        case let .reword(ref, to):
            let line = try resolve(ref, in: kind), text = try criterion(to)
            guard text != ref.text else { return }
            body[line] = String(body[line][...body[line].firstIndex(of: "]")!]) + " " + text
        case let .remove(ref):
            let line = try resolve(ref, in: kind), header = checklistHeader(kind)
            body.remove(at: line)
            // Not with text left below it, which would then belong to the line above.
            if let header, end(ofTextBelow: header) == header + 1 { body.remove(at: header) }
        }
    }

    /// Whether indented lines follow a field's own line.
    func hasTextBelow(_ key: String) -> Bool {
        guard let index = body.firstIndex(where: { Self.parseField($0)?.0 == key }) else { return false }
        return end(ofTextBelow: index) > index + 1
    }

    // MARK: Lines

    /// `  - [x] text`: indented, a space or an x between the brackets, and some text.
    static func parseChecklistLine(_ line: String) -> ChecklistLine? {
        let rest = line.drop(while: \.isWhitespace)
        guard rest.startIndex > line.startIndex, rest.hasPrefix("- ["), rest.dropFirst(4).first == "]",
              rest.dropFirst(5).first?.isWhitespace == true, let mark = rest.dropFirst(3).first, " xX".contains(mark) else { return nil }
        let text = rest.dropFirst(5).trimmingCharacters(in: .whitespaces)
        return text.isEmpty ? nil : ChecklistLine(text, checked: mark != " ")
    }

    private func emptyHeaders(_ kind: ChecklistKind) -> [Int] {
        body.indices.filter { i in
            Self.parseField(body[i]).map { $0.0 == kind.rawValue && BacklogDocument.isBlank($0.1) } ?? false
        }
    }

    private func checklistLines(_ kind: ChecklistKind) -> [Int] { checklistHeader(kind).map(checklistLines(below:)) ?? [] }

    private func checklistLines(below header: Int) -> [Int] {
        (header + 1..<end(ofTextBelow: header)).filter { Self.parseChecklistLine(body[$0]) != nil }
    }

    /// Past the last indented line below a line at the margin. In a list, what the app does not know is part of it.
    private func end(ofTextBelow header: Int) -> Int {
        let next = body[(header + 1)...].firstIndex { !BacklogDocument.isBlank($0) && $0.first?.isWhitespace == false } ?? body.count
        return BacklogDocument.trimTrailingBlank(Array(body[..<next])).count
    }

    private func resolve(_ ref: ChecklistRef, in kind: ChecklistKind) throws -> Int {
        let same = checklistLines(kind).filter { Self.parseChecklistLine(body[$0])?.text == ref.text }
        guard same.count == ref.count, same.indices.contains(ref.index) else { throw BacklogRuleError.noSuchCriterion(id, ref.text) }
        return same[ref.index]
    }

    private func criterion(_ text: String) throws -> String {
        let line = BacklogText.oneLine(text)
        guard !line.isEmpty else { throw BacklogRuleError.emptyCriterion(id) }
        return line
    }
}

extension BacklogDocument {
    mutating func editChecklist(_ kind: ChecklistKind, of id: String, _ change: ChecklistChange) throws {
        guard var item = item(id) else { throw BacklogRuleError.noSuchItem(id) }
        let section = sectionKind(of: id), had = item.hasCriteria
        if section?.isClosed == true { throw BacklogRuleError.itemClosed(id) }
        try item.apply(change, to: kind)
        if section == .ready || section == .doing, had, !item.hasCriteria { throw BacklogRuleError.needsDoneWhen(id) }
        try mutateOpen(id) { $0 = item }
    }
}

/// A checklist as the item form holds it: lines keep their identity while their text changes.
public struct ChecklistDraft: Equatable, Sendable {
    public struct Line: Equatable, Sendable, Identifiable {
        public let id: Int
        public var text: String
        public var checked: Bool
    }

    public var lines: [Line]
    private let start: [ChecklistLine]
    private var nextID: Int

    init(_ list: [ChecklistLine]) {
        start = list
        nextID = list.count
        lines = list.enumerated().map { Line(id: $0.offset, text: $0.element.text, checked: $0.element.checked) }
    }

    /// An empty line at the end, to type in. Left empty it gives no edit. Returns its id.
    @discardableResult
    public mutating func add() -> Int {
        defer { nextID += 1 }
        lines.append(Line(id: nextID, text: "", checked: false))
        return nextID
    }

    /// The lines that will be there after Apply.
    public var filled: [ChecklistLine] {
        lines.map { ChecklistLine(BacklogText.oneLine($0.text), checked: $0.checked) }.filter { !$0.text.isEmpty }
    }

    /// Line by line what the form changed, removals last. A change `item` already has, made elsewhere meanwhile, is left out.
    func changes(for item: BacklogItem, in kind: ChecklistKind) -> [ChecklistChange] {
        var now: [(id: Int, line: ChecklistLine)] = Array(start.enumerated()).map { (id: $0.offset, line: $0.element) }
        let live = item.checklist(kind)
        var changes: [ChecklistChange] = []

        func ref(_ id: Int) -> ChecklistRef {
            let text = now.first { $0.id == id }!.line.text
            let same = now.filter { $0.line.text == text }
            return ChecklistRef(text, index: same.firstIndex { $0.id == id }!, count: same.count)
        }
        for line in lines where line.id < start.count {
            let at = now.firstIndex { $0.id == line.id }!
            if line.checked != now[at].line.checked {
                let ref = ref(line.id), same = live.filter { $0.text == ref.text }
                if same.count != ref.count || same[ref.index].checked != line.checked { changes.append(.tick(ref, line.checked)) }
                now[at].line.checked = line.checked
            }
            let text = BacklogText.oneLine(line.text)
            if text != now[at].line.text {
                let ref = ref(line.id), texts = live.map(\.text)
                if texts.contains(ref.text) || !texts.contains(text) { changes.append(.reword(ref, to: text)) }
                now[at].line.text = text
            }
        }
        for line in lines where line.id >= start.count {
            let new = ChecklistLine(BacklogText.oneLine(line.text), checked: line.checked)
            guard !new.text.isEmpty else { continue }
            changes.append(.add(new))
            now.append((line.id, new))
        }
        for id in start.indices where !lines.contains(where: { $0.id == id }) {
            let ref = ref(id)
            if live.contains(where: { $0.text == ref.text }) { changes.append(.remove(ref)) }
            now.removeAll { $0.id == id }
        }
        return changes
    }
}
