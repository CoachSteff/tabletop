import Foundation

/// A parked question with the answer that settled it.
public struct AnsweredQuestion: Equatable, Sendable {
    public var question: String
    public var answer: String
}

extension BacklogItem {
    /// The question and its own answer: the first one after it in the file. Nil in Blocked, where the
    /// question is still open and any answer belongs to an earlier one.
    public func answered(in kind: SectionKind) -> AnsweredQuestion? {
        guard let line = answerLine(in: kind), let question = wholeQuestion,
              let answer = Self.parseField(body[line])?.1 else { return nil }
        return AnsweredQuestion(question: question, answer: answer)
    }

    /// The question that left Blocked without an answer of its own. Nil in Blocked, where it has its own field.
    public func unanswered(in kind: SectionKind) -> String? {
        kind == .blocked || answerLine(in: kind) != nil ? nil : wholeQuestion
    }

    /// The fields the item sheet lists under Record: those without a place of their own in the sheet.
    public func record(in kind: SectionKind) -> [(key: String, value: String)] {
        let shown = [answerLine(in: kind), dependsOnLine] + ChecklistKind.allCases.map(checklistHeader)
        var rest = self
        rest.body = body.indices.filter { !shown.contains($0) }.map { body[$0] }
        return rest.fields.filter { !["Done when", "Notes", "Waiting on"].contains($0.key) }
    }

    /// The question leaves Blocked without an answer: it goes below the older answers, so that none of them
    /// reads as its own. Without older answers nothing changes.
    mutating func parkUnansweredQuestion() {
        guard let question = line(of: "Waiting on"),
              let answer = body.lastIndex(where: { Self.parseField($0)?.0 == "Answer" }), answer > question else { return }
        let lines = question..<end(ofFieldAt: question)
        body.insert(contentsOf: body[lines], at: end(ofFieldAt: answer))
        body.removeSubrange(lines)
    }

    private func answerLine(in kind: SectionKind) -> Int? {
        guard kind != .blocked, let question = line(of: "Waiting on"), wholeQuestion != nil else { return nil }
        return body[question...].firstIndex { Self.parseField($0)?.0 == "Answer" }
    }

    /// The question with the lines that continue it, joined by spaces. Nil when it is absent or empty.
    private var wholeQuestion: String? {
        guard let line = line(of: "Waiting on"), let first = Self.parseField(body[line])?.1 else { return nil }
        let rest = body[(line + 1)..<end(ofFieldAt: line)].map { $0.trimmingCharacters(in: .whitespaces) }
        let question = ([first] + rest).filter { !BacklogDocument.isBlank($0) }.joined(separator: " ")
        return question.isEmpty ? nil : question
    }

    private func line(of key: String) -> Int? { body.firstIndex { Self.parseField($0)?.0 == key } }

    /// Past the field and any lines that continue it.
    func end(ofFieldAt line: Int) -> Int {
        body[(line + 1)...].firstIndex { $0.hasPrefix("- ") || BacklogDocument.isBlank($0) } ?? body.count
    }
}
