import Testing
@testable import TabletopKit

/// B-073: once answered, the item shows its question with the newest answer.
@Suite struct AnsweredQuestionTests {
    private func item(_ body: String) -> BacklogItem {
        BacklogItem(id: "B-002", title: "Pick a name", priority: .p1, body: body.split(separator: "\n").map(String.init))
    }
    private let twice = """
    - Added: 2026-12-02
    - Done when: the name is in the README
    - Waiting on: Steff, and the logo?
    - Answer: 2026-12-22 The blue one
    - Answer: 2026-12-20 Tabletop
    - Checked: 2026-12-21
    """

    @Test(arguments: [SectionKind.ready, .doing, .open, .done, .dropped])
    func outsideBlockedTheQuestionStandsWithTheNewestAnswer(_ kind: SectionKind) {
        let it = item(twice)
        #expect(it.answered(in: kind) == AnsweredQuestion(question: "Steff, and the logo?", answer: "2026-12-22 The blue one"))
        #expect(it.record(in: kind).map { "\($0.key): \($0.value)" } == ["Added: 2026-12-02", "Answer: 2026-12-20 Tabletop", "Checked: 2026-12-21"])
    }

    @Test func inBlockedAnOldAnswerIsNotPairedWithTheOpenQuestion() {
        let it = item(twice)
        #expect(it.answered(in: .blocked) == nil)
        #expect(it.record(in: .blocked).map(\.key) == ["Added", "Answer", "Answer", "Checked"])
    }

    @Test func withoutAnAnswerOrAQuestionTheRecordIsAsBefore() {
        let open = item("- Added: 2026-12-02\n- Waiting on: Steff, which one?\n- Notes: x")
        #expect(open.answered(in: .ready) == nil)
        #expect(open.record(in: .ready).map(\.key) == ["Added"])
        let orphan = item("- Added: 2026-12-02\n- Answer: 2026-12-20 Tabletop")
        #expect(orphan.answered(in: .ready) == nil)
        #expect(orphan.record(in: .ready).map(\.key) == ["Added", "Answer"])
    }

    @Test func answeringTwicePairsTheSecondQuestionWithTheSecondAnswer() throws {
        var doc = BacklogDocument(parsing: "## Blocked\n\n### B-002 Pick a name  `P1`\n- Done when: x\n- Waiting on: Steff, which name?\n")
        doc = try doc.applying(.answer(id: "B-002", text: "Tabletop", date: "2026-12-20"))
        for op in try doc.ops(.block(question: "Steff, and the logo?", index: nil), on: "B-002", draft: nil, date: "2026-12-21") { doc = try doc.applying(op) }
        doc = try doc.applying(.answer(id: "B-002", text: "The blue one", date: "2026-12-22"))
        let it = try #require(doc.item("B-002"))
        #expect(it.answered(in: .ready) == AnsweredQuestion(question: "Steff, and the logo?", answer: "2026-12-22 The blue one"))
        #expect(it.record(in: .ready).filter { $0.key == "Answer" }.map(\.value) == ["2026-12-20 Tabletop"])
    }

    // MARK: B-112, a question only ever stands beside its own answer

    /// Answered once, then blocked again with a new question.
    private func blockedAgain() throws -> BacklogDocument {
        var doc = BacklogDocument(parsing: "## Blocked\n\n### B-002 Pick a name  `P1`\n- Done when: x\n- Waiting on: Steff, which name?\n- Checked: 2026-12-19\n")
        doc = try doc.applying(.answer(id: "B-002", text: "Tabletop", date: "2026-12-20"))
        return try block(doc, "Steff, and the logo?")
    }

    private func block(_ doc: BacklogDocument, _ question: String) throws -> BacklogDocument {
        try doc.ops(.block(question: question, index: nil), on: "B-002", draft: nil, date: "2026-12-21").reduce(doc) { try $0.applying($1) }
    }

    private static let waysOut: [(BacklogOp, SectionKind)] = [
        (.move(id: "B-002", to: .ready, index: nil, date: "2026-12-22"), .ready),
        (.move(id: "B-002", to: .doing, index: nil, date: "2026-12-22"), .doing),
        (.move(id: "B-002", to: .open, index: nil, date: "2026-12-22"), .open),
        (.markDone(id: "B-002", evidence: "seen", commit: nil, date: "2026-12-22"), .done),
        (.drop(id: "B-002", reason: "not wanted", date: "2026-12-22"), .dropped),
    ]

    @Test(arguments: waysOut)
    func movedOutUnansweredTheNewQuestionIsNotPairedWithTheOldAnswer(_ op: BacklogOp, _ kind: SectionKind) throws {
        let before = try blockedAgain()
        let doc = try before.applying(op)
        let it = try #require(doc.item("B-002"))
        #expect(doc.sectionKind(of: "B-002") == kind)
        #expect(it.answered(in: kind) == nil)
        #expect(it.record(in: kind).filter { $0.key == "Answer" }.map(\.value) == ["2026-12-20 Tabletop"])
        // Only the order changed: every line is still there, but for the Checked date that Open renews.
        let lines = Set(doc.text.split(separator: "\n"))
        #expect(before.text.split(separator: "\n").allSatisfy { lines.contains($0) || $0.hasPrefix("- Checked:") })
        #expect(it.field("Waiting on") == "Steff, and the logo?")
    }

    @Test func anAnswerAfterAnUnansweredRoundGoesWithItsOwnQuestion() throws {
        var doc = try blockedAgain().applying(.move(id: "B-002", to: .ready, index: nil, date: "2026-12-22"))
        doc = try block(doc, "Steff, which colour?")
        doc = try doc.applying(.answer(id: "B-002", text: "Blue", date: "2026-12-23"))
        let it = try #require(doc.item("B-002"))
        #expect(it.answered(in: .ready) == AnsweredQuestion(question: "Steff, which colour?", answer: "2026-12-23 Blue"))
        #expect(it.record(in: .ready).filter { $0.key == "Answer" }.map(\.value) == ["2026-12-20 Tabletop"])
    }

    @Test(arguments: waysOut)
    func withoutOlderAnswersTheOrderStays(_ op: BacklogOp, _ kind: SectionKind) throws {
        let doc = BacklogDocument(parsing: "## Blocked\n\n### B-002 Pick a name  `P1`\n- Waiting on: Steff, which name?\n- Done when: x\n- Notes: y\n")
        #expect(try doc.applying(op).item("B-002")?.body.prefix(3) == ["- Waiting on: Steff, which name?", "- Done when: x", "- Notes: y"])
    }

    // MARK: B-128, a question that left Blocked unanswered stays readable

    @Test(arguments: [SectionKind.ready, .doing, .open, .done, .dropped])
    func outsideBlockedAnUnansweredQuestionIsGivenWhole(_ kind: SectionKind) {
        #expect(item("- Waiting on: Steff, which one?\n- Notes: x").unanswered(in: kind) == "Steff, which one?")
        #expect(item("- Waiting on: Steff, which one?\n  Blue or red.\n- Notes: x").unanswered(in: kind) == "Steff, which one? Blue or red.")
        let older = item("- Answer: 2026-12-20 Tabletop\n- Waiting on: Steff, and the logo?\n- Notes: x")
        #expect(older.unanswered(in: kind) == "Steff, and the logo?")
        #expect(older.answered(in: kind) == nil)
    }

    @Test func thereIsNoUnansweredQuestionInBlockedOrWhenItIsAnsweredOrEmpty() {
        #expect(item("- Waiting on: Steff, which one?").unanswered(in: .blocked) == nil)
        #expect(item(twice).unanswered(in: .ready) == nil)
        #expect(item("- Waiting on: \n- Notes: x").unanswered(in: .ready) == nil)
        #expect(item("- Waiting on:\n- Answer: 2026-12-20 Tabletop").unanswered(in: .ready) == nil)
        #expect(item("- Notes: x").unanswered(in: .ready) == nil)
    }

    @Test(arguments: waysOut)
    func movedOutUnansweredTheQuestionIsStillThere(_ op: BacklogOp, _ kind: SectionKind) throws {
        #expect(try blockedAgain().applying(op).item("B-002")?.unanswered(in: kind) == "Steff, and the logo?")
    }

    @Test func linesThatContinueAQuestionOrAnswerStayWithIt() throws {
        let doc = BacklogDocument(parsing: "## Blocked\n\n### B-002 Pick a name\n- Done when: x\n- Waiting on: Steff, and the logo?\n  Blue or red.\n- Answer: 2026-12-20 Tabletop\n  It is short.\n- Notes: y\n")
        let moved = try doc.applying(.move(id: "B-002", to: .ready, index: nil, date: "2026-12-22"))
        #expect(moved.item("B-002")?.body.prefix(6) == ["- Done when: x", "- Answer: 2026-12-20 Tabletop", "  It is short.",
                                                        "- Waiting on: Steff, and the logo?", "  Blue or red.", "- Notes: y"])
    }
}
