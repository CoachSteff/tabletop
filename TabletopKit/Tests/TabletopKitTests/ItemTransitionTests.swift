import Testing
@testable import TabletopKit

/// B-096: Block, Done and Drop from the item sheet save the form's draft and the new status together, or neither.
@Suite struct ItemTransitionTests {
    static let file = """
    ## Ready

    ### B-001 Ship the thing  `P2`
    - Done when: it ships
    - Notes: old note

    ## Blocked

    ### B-002 Pick a name  `P1`
    - Done when: the name is in the README
    - Waiting on: Steff, which one?

    ### B-003 Wait for the vendor  `P3`
    - Done when: the vendor replies
    - Waiting on: vendor, the invoice

    ## Done

    ## Dropped

    """
    let date = "2026-12-22"

    private func session() -> EditSession { EditSession(base: BacklogDocument(parsing: Self.file), sha: "rev-a") }

    private func draft(_ id: String, in s: EditSession) throws -> ItemEdit {
        var edit = ItemEdit(try #require(s.current.item(id)))
        edit.title = "New title"
        edit.notes = "new note"
        return edit
    }

    @Test(arguments: [
        (ItemTransition.block(question: "Steff, which day?", index: nil), SectionKind.blocked, "Waiting on", "Steff, which day?"),
        (.done(evidence: "checked it", commit: "abc1234"), .done, "Done", "2026-12-22 · evidence: checked it · commit abc1234"),
        (.drop(reason: "not wanted"), .dropped, "Dropped", "2026-12-22 · why: not wanted"),
    ])
    func theDraftAndTheNewStatusAreSavedTogether(_ transition: ItemTransition, _ kind: SectionKind, _ key: String, _ value: String) throws {
        var s = session()
        try s.perform(s.current.ops(transition, on: "B-001", draft: draft("B-001", in: s), date: date))
        let item = try #require(s.current.item("B-001"))
        #expect(item.title == "New title")
        #expect(item.field("Notes") == "new note")
        #expect(item.field(key) == value)
        #expect(s.current.sectionKind(of: "B-001") == kind)
    }

    @Test(arguments: [
        ItemTransition.block(question: "Steff, which day?", index: nil), .done(evidence: "checked it", commit: nil), .drop(reason: "not wanted"),
    ])
    func aRefusedDraftLeavesEverythingAsItWas(_ transition: ItemTransition) throws {
        var s = session()
        try s.perform(.setPriority(id: "B-003", priority: .p2))
        let before = s
        var edit = try draft("B-001", in: s)
        edit.title = " "
        #expect(throws: BacklogRuleError.emptyTitle) {
            try s.perform(s.current.ops(transition, on: "B-001", draft: edit, date: date))
        }
        #expect(s.current == before.current)
        #expect(s.ops == before.ops)
    }

    @Test func aRefusedTransitionLeavesTheDraftOut() throws {
        var s = session()
        for (transition, error) in [(ItemTransition.block(question: " ", index: nil), BacklogRuleError.needsWaitingOn("B-001")),
                                    (.done(evidence: " ", commit: nil), .needsEvidence("B-001")),
                                    (.drop(reason: " "), .needsReason("B-001"))] {
            #expect(throws: error) { try s.perform(s.current.ops(transition, on: "B-001", draft: draft("B-001", in: s), date: date)) }
        }
        #expect(s.current.text == session().current.text)
        #expect(s.ops.isEmpty)
    }

    @Test func aTypedAnswerIsRecordedBeforeTheItemCloses() throws {
        var s = session()
        var edit = try draft("B-002", in: s)
        edit.answer = "Tabletop"
        try s.perform(s.current.ops(.done(evidence: "in the README", commit: nil), on: "B-002", draft: edit, date: date))
        #expect(s.current.item("B-002")?.field("Answer") == "2026-12-22 Tabletop")
        #expect(s.current.sectionKind(of: "B-002") == .done)
    }

    @Test func withoutADraftADragKeepsItsPlace() throws {
        var s = session()
        try s.perform(s.current.ops(.block(question: "Steff, which day?", index: 1), on: "B-001", draft: nil, date: date))
        #expect(s.current.items(in: .blocked).map(\.id) == ["B-002", "B-001", "B-003"])
        #expect(s.ops == [.setField(id: "B-001", key: "Waiting on", value: "Steff, which day?"),
                          .move(id: "B-001", to: .blocked, index: 1, date: date)])
    }

    @Test func anItemThatIsGoneIsRefused() throws {
        let edit = ItemEdit(BacklogItem(id: "B-099", title: "Gone", priority: nil))
        #expect(throws: BacklogRuleError.noSuchItem("B-099")) {
            try session().current.ops(.drop(reason: "x"), on: "B-099", draft: edit, date: date)
        }
    }

    // MARK: B-113, a typed answer never holds up Done or Drop

    /// Blocked, with an answer typed and no Done when to go back to Ready with.
    private func answeredWithoutDoneWhen() throws -> (EditSession, ItemEdit) {
        let file = "## Ready\n\n### B-001 Ship it\n- Done when: x\n\n## Blocked\n\n### B-002 Pick a name\n- Done when: (not yet defined)\n- Waiting on: Steff, which one?\n- Checked: 2026-12-10\n"
        let s = EditSession(base: BacklogDocument(parsing: file), sha: "rev-a")
        var edit = ItemEdit(try #require(s.current.item("B-002")))
        edit.answer = "Tabletop"
        return (s, edit)
    }

    @Test(arguments: [(ItemTransition.done(evidence: "in the README", commit: nil), SectionKind.done, "B-002 done"),
                      (.drop(reason: "not wanted"), .dropped, "drop B-002")])
    func withoutADoneWhenTheItemClosesAndKeepsTheAnswer(_ transition: ItemTransition, _ kind: SectionKind, _ summary: String) throws {
        var (s, edit) = try answeredWithoutDoneWhen()
        try s.perform(s.current.ops(transition, on: "B-002", draft: edit, date: date))
        let item = try #require(s.current.item("B-002"))
        #expect(s.current.sectionKind(of: "B-002") == kind)
        #expect(item.answered(in: kind) == AnsweredQuestion(question: "Steff, which one?", answer: "2026-12-22 Tabletop"))
        #expect(s.commitMessage == "backlog: answer B-002, \(summary)")
    }

    @Test func undoingTheDropLeavesTheAnsweredItemInOpen() throws {
        var (s, edit) = try answeredWithoutDoneWhen()
        try s.perform(s.current.ops(.drop(reason: "not wanted"), on: "B-002", draft: edit, date: date))
        s.undo()
        #expect(s.current.sectionKind(of: "B-002") == .open)
        #expect(s.current.item("B-002")?.field("Dropped") == nil)
        #expect(s.current.item("B-002")?.field("Checked") == date)
        #expect(s.current.item("B-002")?.answered(in: .open)?.answer == "2026-12-22 Tabletop")
        #expect(s.commitMessage == "backlog: answer B-002")
        s.undo()
        #expect(s.current == s.base)
    }

    @Test func theDropWithItsAnswerIsReplayedOnANewerFile() throws {
        var (s, edit) = try answeredWithoutDoneWhen()
        try s.perform(s.current.ops(.drop(reason: "not wanted"), on: "B-002", draft: edit, date: date))
        let newer = try s.base.applying(.setField(id: "B-001", key: "Notes", value: "theirs"))
        #expect(s.conflicts(with: newer).isEmpty)
        #expect(s.rebase(onto: newer, sha: "rev-b", keepTheirs: []).isEmpty)
        #expect(s.current.item("B-001")?.field("Notes") == "theirs")
        #expect(s.current.sectionKind(of: "B-002") == .dropped)
        #expect(s.current.item("B-002")?.field("Answer") == "2026-12-22 Tabletop")
    }

    @Test func applyAndSendAnswerWithoutADoneWhenAreStillRefused() throws {
        var (s, edit) = try answeredWithoutDoneWhen()
        edit.title = "New title"
        let item = try #require(s.current.item("B-002"))
        #expect(throws: BacklogRuleError.needsDoneWhen("B-002")) { try s.perform(edit.ops(for: item, in: .blocked, date: date)) }
        #expect(s.current == s.base)
        #expect(s.ops.isEmpty)
    }

    @Test func aDoneWhenTypedAlongStillSendsTheAnswerToReady() throws {
        var (s, edit) = try answeredWithoutDoneWhen()
        edit.doneWhen = "the name is in the README"
        try s.perform(s.current.ops(.drop(reason: "not wanted"), on: "B-002", draft: edit, date: date))
        #expect(s.ops.contains(.answer(id: "B-002", text: "Tabletop", date: date)))
        #expect(s.current.sectionKind(of: "B-002") == .dropped)
    }

    // MARK: B-111, Move to in the item sheet counts what was typed

    @Test(arguments: [SectionKind.ready, .doing])
    func aTypedDoneWhenCountsForMoveTo(_ target: SectionKind) throws {
        var s = EditSession(base: BacklogDocument(parsing: "## Open\n\n### B-007 Look into it\n- Checked: 2026-12-10\n"), sha: "rev-a")
        var edit = ItemEdit(try #require(s.current.item("B-007")))
        edit.doneWhen = "a note says yes or no"
        try s.perform(s.current.ops(.move(to: target), on: "B-007", draft: edit, date: date))
        #expect(s.ops == [.setField(id: "B-007", key: "Done when", value: "a note says yes or no"),
                          .move(id: "B-007", to: target, index: nil, date: date)])
        let item = try #require(s.current.item("B-007"))
        #expect(s.current.sectionKind(of: "B-007") == target)
        #expect(item.doneWhen == "a note says yes or no")
        // The form starts again from the saved item, so Apply has nothing left to do.
        #expect(try ItemEdit(item).ops(for: item, in: target, date: date) == [])
    }

    @Test func moveToOpenTakesTheDraftAlong() throws {
        var s = session()
        try s.perform(s.current.ops(.move(to: .open), on: "B-001", draft: draft("B-001", in: s), date: date))
        #expect(s.current.sectionKind(of: "B-001") == .open)
        #expect(s.current.item("B-001")?.title == "New title")
        #expect(s.current.item("B-001")?.field("Notes") == "new note")
    }

    @Test func aRefusedMoveLeavesTheDraftOut() throws {
        var s = EditSession(base: BacklogDocument(parsing: "## Open\n\n### B-007 Look into it\n"), sha: "rev-a")
        #expect(throws: BacklogRuleError.needsDoneWhen("B-007")) {
            try s.perform(s.current.ops(.move(to: .ready), on: "B-007", draft: draft("B-007", in: s), date: date))
        }
        #expect(s.current == s.base)
        #expect(s.ops.isEmpty)
    }

    /// The answer lands where Move to points; only what `.answer` cannot reach by itself needs a move after it.
    @Test(arguments: [(SectionKind.ready, [BacklogOp.answer(id: "B-002", text: "Tabletop", date: "2026-12-22")]),
                      (.open, [.answer(id: "B-002", text: "Tabletop", date: "2026-12-22", to: .open)]),
                      (.doing, [.answer(id: "B-002", text: "Tabletop", date: "2026-12-22"), .move(id: "B-002", to: .doing, index: nil, date: "2026-12-22")])])
    func aTypedAnswerIsRecordedAndTheItemLandsInTheChosenSection(_ target: SectionKind, _ expected: [BacklogOp]) throws {
        var s = session()
        var edit = ItemEdit(try #require(s.current.item("B-002")))
        edit.answer = "Tabletop"
        try s.perform(s.current.ops(.move(to: target), on: "B-002", draft: edit, date: date))
        #expect(s.ops == expected)
        #expect(s.current.sectionKind(of: "B-002") == target)
        let item = try #require(s.current.item("B-002"))
        #expect(item.answered(in: target) == AnsweredQuestion(question: "Steff, which one?", answer: "2026-12-22 Tabletop"))
        #expect(try ItemEdit(item).ops(for: item, in: target, date: date) == [])
    }

    @Test(arguments: [(SectionKind.ready, false), (.doing, false), (.open, true)])
    func withoutADoneWhenAnAnsweredItemCanOnlyMoveToOpen(_ target: SectionKind, _ allowed: Bool) throws {
        var (s, edit) = try answeredWithoutDoneWhen()
        if allowed {
            try s.perform(s.current.ops(.move(to: target), on: "B-002", draft: edit, date: date))
            #expect(s.current.sectionKind(of: "B-002") == target)
            #expect(s.current.item("B-002")?.field("Answer") == "2026-12-22 Tabletop")
        } else {
            #expect(throws: BacklogRuleError.needsDoneWhen("B-002")) {
                try s.perform(s.current.ops(.move(to: target), on: "B-002", draft: edit, date: date))
            }
            #expect(s.current == s.base)
        }
    }

    /// None of this writes a new shape (B-120), so the file comes out the same whether that is allowed or not.
    @Test(arguments: [ItemTransition.move(to: .open), .done(evidence: "seen", commit: nil), .drop(reason: "not wanted")])
    func theFormatSwitchChangesNothing(_ transition: ItemTransition) throws {
        let (start, edit) = try answeredWithoutDoneWhen()
        let texts = try [false, true].map { on in
            var s = EditSession(base: start.base, sha: "rev-a", format: BacklogFormat(writesNewFormat: on))
            try s.perform(s.current.ops(transition, on: "B-002", draft: edit, date: date, format: s.format))
            return s.current.text
        }
        #expect(texts[0] == texts[1])
        #expect(!texts[1].contains(BacklogFormat.key))
    }
}
