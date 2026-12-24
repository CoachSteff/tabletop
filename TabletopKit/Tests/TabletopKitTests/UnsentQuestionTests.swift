import Testing
@testable import TabletopKit

/// B-172: a question edited in the item sheet while a refresh took the item out of Blocked is never dropped without a word.
@Suite struct UnsentQuestionTests {
    static let file = """
    ## Doing

    ## Ready

    ## Open

    ## Blocked

    ### B-002 Pick a name  `P1`
    - Done when: the name is in the README
    - Notes: two candidates
    - Waiting on: Steff, which one?
      The domain is free for both.

    ## Done

    ## Dropped

    """
    static let date = "2026-12-24"
    static let stored = "Steff, which one? The domain is free for both."
    static let typed = "Steff, which one before Friday?"

    static func move(_ kind: SectionKind) -> BacklogOp { .move(id: "B-002", to: kind, index: nil, date: date) }

    /// Where the refresh put the item.
    struct Newer: Sendable, CustomTestStringConvertible {
        let name: String, ops: [BacklogOp], sprint: Bool, reason: UnsentReason, refusal: BacklogRuleError
        var testDescription: String { name }

        func open() throws -> (doc: BacklogDocument, item: BacklogItem, kind: SectionKind, locked: Bool) {
            var doc = try ops.reduce(BacklogDocument(parsing: UnsentQuestionTests.file)) { try $0.applying($1) }
            if sprint { doc = BacklogDocument(parsing: doc.text.replacingOccurrences(of: "- Notes:", with: "- Sprint: demo · attempt: 1\n- Notes:")) }
            return (doc, try #require(doc.item("B-002")), try #require(doc.sectionKind(of: "B-002")), doc.isLocked("B-002"))
        }
    }

    static let movable = [SectionKind.ready, .doing, .open].map {
        Newer(name: $0.rawValue, ops: [move($0)], sprint: false, reason: .leftBlocked, refusal: .questionNotBlocked("B-002"))
    }
    static let fixed = [
        Newer(name: "Done", ops: [.markDone(id: "B-002", evidence: "in the README", commit: nil, date: date)], sprint: false,
              reason: .closed, refusal: .itemClosed("B-002")),
        Newer(name: "Dropped", ops: [.drop(id: "B-002", reason: "not wanted", date: date)], sprint: false,
              reason: .closed, refusal: .itemClosed("B-002")),
        Newer(name: "In a sprint", ops: [move(.doing)], sprint: true, reason: .inSprint, refusal: .inSprint("B-002")),
    ]

    private func form(question: String = typed, answer: String = "", notes: String? = nil) throws -> ItemEdit {
        var edit = ItemEdit(try #require(BacklogDocument(parsing: Self.file).item("B-002")))
        edit.waitingOn = question
        edit.answer = answer
        if let notes { edit.notes = notes }
        return edit
    }

    @Test(arguments: movable + fixed)
    func anEditedQuestionOutsideBlockedIsReportedAndRefused(_ newer: Newer) throws {
        let (doc, item, kind, locked) = try newer.open()
        let edit = try form(notes: "three candidates")
        #expect(edit.unsentQuestion(for: item, in: kind, locked: locked) == newer.reason)
        #expect(edit.typedQuestion(on: item) == Self.typed)
        #expect(newer.reason.canSaveTheRest == (newer.reason == .leftBlocked))
        #expect(throws: newer.refusal) { try edit.ops(for: item, in: kind, date: Self.date, name: "Steff") }
        // Status actions and Move to take the same form along, so they refuse too and change nothing.
        for transition in [ItemTransition.block(question: "Steff, which day?", index: nil), .done(evidence: "checked", commit: nil),
                           .drop(reason: "not wanted"), .move(to: .ready), .move(to: .open), .move(to: .doing)] {
            var s = EditSession(base: doc, sha: "rev-a")
            #expect(throws: newer.refusal) {
                try s.perform(s.current.ops(transition, on: "B-002", draft: edit, date: Self.date, name: "Steff"))
            }
            #expect(s.current == doc && s.ops.isEmpty)
        }
    }

    @Test(arguments: movable + fixed)
    func whatIsNoChangeIsNotReported(_ newer: Newer) throws {
        let (_, item, kind, locked) = try newer.open()
        for same in [Self.stored, "  \(Self.stored) \n", "Steff, which one?\nThe domain is free for both.\n", "", " \n"] {
            let edit = try form(question: same)
            #expect(edit.typedQuestion(on: item) == nil)
            #expect(edit.unsentQuestion(for: item, in: kind, locked: locked) == nil)
            #expect(try edit.ops(for: item, in: kind, date: Self.date, name: "Steff") == [])
        }
    }

    @Test(arguments: movable + fixed)
    func whatIsAlreadyStoredNowIsNotReported(_ newer: Newer) throws {
        let (_, before, kind, locked) = try newer.open()
        var item = before
        item.setField("Waiting on", Self.typed)
        let edit = try form(question: Self.typed + "\n")
        #expect(edit.unsentQuestion(for: item, in: kind, locked: locked) == nil)
        #expect(try edit.ops(for: item, in: kind, date: Self.date, name: "Steff") == [])
        // A form nobody touched does not report the newer question either.
        #expect(try form(question: Self.stored).unsentQuestion(for: item, in: kind, locked: locked) == nil)
    }

    @Test func inBlockedTheQuestionIsSavedAsBefore() throws {
        let doc = BacklogDocument(parsing: Self.file), item = try #require(doc.item("B-002"))
        let edit = try form()
        #expect(edit.unsentQuestion(for: item, in: .blocked, locked: false) == nil)
        #expect(edit.withoutUnsent(for: item, in: .blocked, locked: false, name: "Steff") == edit)
        #expect(try edit.ops(for: item, in: .blocked, date: Self.date, name: "Steff") == [.setField(id: "B-002", key: "Waiting on", value: Self.typed)])
        // An emptied question is still refused aloud.
        let emptied = try form(question: " ").ops(for: item, in: .blocked, date: Self.date, name: "Steff")
        #expect(throws: BacklogRuleError.needsWaitingOn("B-002")) { try emptied.reduce(doc) { try $0.applying($1) } }
    }

    @Test(arguments: movable)
    func theQuestionIsClearedOrLeftOutAndTheRestSaved(_ newer: Newer) throws {
        let (doc, item, kind, _) = try newer.open()
        var edit = try form(notes: "three candidates")
        let rest = try edit.withoutUnsent(for: item, in: kind, locked: false, name: "Steff").ops(for: item, in: kind, date: Self.date, name: "Steff")
        #expect(rest == [.setField(id: "B-002", key: "Notes", value: "three candidates")])
        #expect(try rest.reduce(doc) { try $0.applying($1) }.item("B-002")?.field("Waiting on") == Self.stored)
        #expect(edit.waitingOn == Self.typed)
        edit.clearQuestion()
        #expect(edit.unsentQuestion(for: item, in: kind, locked: false) == nil)
        #expect(try edit.ops(for: item, in: kind, date: Self.date, name: "Steff") == rest)
    }

    @Test(arguments: movable)
    func aQuestionAndAnAnswerAreEachNamedAndClearedOnTheirOwn(_ newer: Newer) throws {
        let (_, item, kind, _) = try newer.open()
        let both = try form(answer: "Tabletop", notes: "three candidates")
        #expect(both.unsentQuestion(for: item, in: kind, locked: false) == .leftBlocked)
        #expect(both.unsentAnswer(for: item, in: kind, locked: false, name: "Steff") == .leftBlocked)
        #expect(try both.withoutUnsent(for: item, in: kind, locked: false, name: "Steff").ops(for: item, in: kind, date: Self.date, name: "Steff")
            == [.setField(id: "B-002", key: "Notes", value: "three candidates")])

        var noQuestion = both
        noQuestion.clearQuestion()
        #expect(noQuestion.unsentAnswer(for: item, in: kind, locked: false, name: "Steff") == .leftBlocked)
        var noAnswer = both
        noAnswer.answer = ""
        #expect(noAnswer.unsentQuestion(for: item, in: kind, locked: false) == .leftBlocked)
        #expect(throws: BacklogRuleError.questionNotBlocked("B-002")) { try noAnswer.ops(for: item, in: kind, date: Self.date, name: "Steff") }
    }

    /// The question can still be saved here, so leaving out the answer keeps it.
    @Test func onlyWhatIsReportedIsLeftOut() throws {
        let doc = try BacklogDocument(parsing: Self.file).applying(.setField(id: "B-002", key: "Waiting on", value: "vendor, the invoice"))
        let item = try #require(doc.item("B-002"))
        let edit = try form(answer: "Tabletop")
        #expect(edit.unsentAnswer(for: item, in: .blocked, locked: false, name: "Steff") == .notForYou)
        #expect(edit.unsentQuestion(for: item, in: .blocked, locked: false) == nil)
        #expect(try edit.withoutUnsent(for: item, in: .blocked, locked: false, name: "Steff").ops(for: item, in: .blocked, date: Self.date, name: "Steff")
            == [.setField(id: "B-002", key: "Waiting on", value: Self.typed)])
    }

    @Test func whenTheItemIsGoneTheTypedQuestionIsStillKnown() throws {
        #expect(try form().typedQuestion(on: nil) == Self.typed)
        #expect(try form(question: Self.stored + "\n").typedQuestion(on: nil) == nil)
        #expect(try form(question: " ").typedQuestion(on: nil) == nil)
    }
}
