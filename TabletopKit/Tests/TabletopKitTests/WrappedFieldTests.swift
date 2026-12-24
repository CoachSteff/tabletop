import Testing
@testable import TabletopKit

/// B-173: a question and an answer that run over more lines are read and replaced as a whole.
@Suite struct WrappedFieldTests {
    private func item(_ body: String) -> BacklogItem {
        BacklogItem(id: "B-002", title: "Pick a name", priority: .p1, body: body.split(separator: "\n").map(String.init))
    }

    private func file(_ section: String, _ lines: String) -> String {
        "---\nnext_id: 3\n---\n\n## \(section)\n\n### B-002 Pick a name  `P1`\n\(lines)\n\n### B-001 Other\n- Waiting on: Ines, this stays\n  as it is.\n"
    }

    @Test func theFormGetsTheWholeQuestion() {
        let it = item("- Waiting on: Steff, which name?\n  Tabletop or Board.\n- Checked: 2026-12-19")
        #expect(ItemEdit(it).waitingOn == "Steff, which name? Tabletop or Board.")
    }

    @Test func aTwoLineAnswerAndATwoLineOlderAnswerComeBackWhole() {
        let it = item("""
        - Waiting on: Steff, and the logo?
        - Answer: 2026-12-22 The blue one,
          not the red one.
        - Answer: 2026-12-20 Tabletop
          It is short.
        - Checked: 2026-12-21
        """)
        #expect(it.answered(in: .ready) == AnsweredQuestion(question: "Steff, and the logo?", answer: "2026-12-22 The blue one, not the red one."))
        #expect(it.record(in: .ready).map { "\($0.key): \($0.value)" } == ["Answer: 2026-12-20 Tabletop It is short.", "Checked: 2026-12-21"])
    }

    @Test func linesBelowALineTheRecordLeavesOutDoNotJoinTheAnswerAboveIt() {
        let it = item("- Answer: 2026-12-20 Tabletop\n- Acceptance criteria:\n  - [ ] it has a name\n- Checked: 2026-12-21")
        #expect(it.record(in: .ready).map { "\($0.key): \($0.value)" } == ["Answer: 2026-12-20 Tabletop", "Checked: 2026-12-21"])
    }

    @Test func editingTheQuestionReplacesAllItsLines() throws {
        let doc = BacklogDocument(parsing: file("Blocked", "- Done when: x\n- Waiting on: Steff, which name?\n  Tabletop or Board.\n  - or neither\n- Notes: y\n  z"))
        let it = try #require(doc.item("B-002"))
        var edit = ItemEdit(it)
        edit.waitingOn = "Steff, which colour?"
        let done = try edit.ops(for: it, in: .blocked, date: "2026-12-22").reduce(doc) { try $0.applying($1) }
        #expect(done.text == file("Blocked", "- Done when: x\n- Waiting on: Steff, which colour?\n- Notes: y\n  z"))
    }

    @Test func blockingAgainReplacesATwoLineOldQuestion() throws {
        let doc = BacklogDocument(parsing: file("Blocked", "- Done when: x\n- Waiting on: Steff, which name?\n  Tabletop or Board.\n- Checked: 2026-12-19"))
        let ready = try doc.applying(.move(id: "B-002", to: .ready, index: nil, date: "2026-12-22"))
        let again = try ready.ops(.block(question: "Steff, and the logo?", index: nil), on: "B-002", draft: nil, date: "2026-12-23")
            .reduce(ready) { try $0.applying($1) }
        #expect(again.item("B-002")?.body.filter { !$0.isEmpty } == ["- Done when: x", "- Waiting on: Steff, and the logo?", "- Checked: 2026-12-23"])
        #expect(!again.text.contains("Tabletop or Board."))
    }

    @Test(arguments: [
        ("- Done when: x\n- Waiting on: Steff, which name?\n  Tabletop or Board.\n- Answer: 2026-12-20 Tabletop\n  It is short.", "Steff, which name? Tabletop or Board."),
        ("- Done when: x\n- Waiting on: Steff, which?\n  - Tabletop\n    - or Board\n- Checked: 2026-12-19", "Steff, which? - Tabletop - or Board"),
        ("- Done when: x\n- Waiting on:\n  Steff, which name?\n- Checked: 2026-12-19", "Steff, which name?"),
        ("- Done when: x\n- Waiting on: Steff, which name?\n  Tabletop or Board.\n\nA loose line.", "Steff, which name? Tabletop or Board."),
    ])
    func anUntouchedFormChangesNothing(_ lines: String, _ question: String) throws {
        for (kind, section) in [(SectionKind.blocked, "Blocked"), (.ready, "Ready")] {
            let text = file(section, lines)
            let doc = BacklogDocument(parsing: text)
            let it = try #require(doc.item("B-002"))
            let edit = ItemEdit(it)
            #expect(edit.waitingOn == question)
            #expect(try edit.ops(for: it, in: kind, date: "2026-12-22") == [])
            #expect(doc.text == text)
        }
    }

    @Test func waitingOnMeGivesTheWholeQuestion() {
        let doc = BacklogDocument(parsing: "## Blocked\n\n### B-002 Pick a name\n- Waiting on: Steff, which name?\n  Tabletop or Board.\n")
        let repo = RepoRef(owner: "demo", name: "demo")
        #expect(WaitingOnMe.gather([(repo, doc)], name: "Steff").map(\.question) == ["which name? Tabletop or Board."])
    }
}
