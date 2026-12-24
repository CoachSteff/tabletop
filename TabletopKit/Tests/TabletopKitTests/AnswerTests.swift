import Foundation
import Testing
@testable import TabletopKit

/// B-035: Steff answers a parked question; the item goes back to Ready with her answer recorded.
@Suite struct AnswerTests {
    static let file = """
    ---
    project: demo
    next_id: 4
    ---

    # Backlog

    ## Ready

    ### B-001 Ship the thing  `P2`
    - Added: 2026-12-01 · source: steff
    - Done when: it ships

    ## Blocked

    ### B-002 Pick a name  `P1`
    - Added: 2026-12-02 · source: steff
    - Done when: the name is in the README
    - Notes: two candidates
    - Waiting on: Steff, Tabletop or Backlog Desk?
    - Checked: 2026-12-10

    ### B-003 Wait for the vendor  `P3`
    - Added: 2026-12-03 · source: steff
    - Done when: the vendor replies
    - Waiting on: vendor, the invoice
    - Checked: 2026-12-10

    ## Done

    """

    static func original() -> String { file }

    @Test func answerAddsOneLineAndMovesToTopOfReady() throws {
        let doc = try BacklogDocument(parsing: Self.file).applying(.answer(id: "B-002", text: "Tabletop", date: "2026-12-21"))
        var expected = Self.file
        expected = expected.replacingOccurrences(of: "- Waiting on: Steff, Tabletop or Backlog Desk?\n", with: "- Waiting on: Steff, Tabletop or Backlog Desk?\n- Answer: 2026-12-21 Tabletop\n")
        let block = """
        ### B-002 Pick a name  `P1`
        - Added: 2026-12-02 · source: steff
        - Done when: the name is in the README
        - Notes: two candidates
        - Waiting on: Steff, Tabletop or Backlog Desk?
        - Answer: 2026-12-21 Tabletop
        - Checked: 2026-12-10


        """
        // Expected text: the block removed from Blocked and put first in Ready.
        let removed = expected.replacingOccurrences(of: block, with: "")
        let want = removed.replacingOccurrences(of: "## Ready\n\n", with: "## Ready\n\n" + block.replacingOccurrences(of: "\n\n\n", with: "\n\n"))
        #expect(doc.text == want)
        #expect(doc.sectionKind(of: "B-002") == .ready)
        #expect(doc.items(in: .ready).first?.id == "B-002")
        #expect(doc.item("B-002")?.field("Promoted") == nil)
        #expect(doc.item("B-002")?.field("Waiting on") == "Steff, Tabletop or Backlog Desk?")
        // Every other line is unchanged: only the one added line differs as a multiset.
        let before = Self.file.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let after = doc.text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        var rest = before
        var extra: [String] = []
        for l in after { if let i = rest.firstIndex(of: l) { rest.remove(at: i) } else { extra.append(l) } }
        #expect(extra == ["- Answer: 2026-12-21 Tabletop"])
        #expect(rest.filter { !$0.isEmpty }.isEmpty)
    }

    /// B-129: the answer goes below the whole question, not between its lines.
    @Test func anAnswerGoesAfterTheLastLineOfTheQuestion() throws {
        let question = "- Waiting on: Steff, Tabletop or Backlog Desk?\n  The domain is free for both,\n  so only the name counts.\n"
        let file = "## Ready\n\n## Blocked\n\n### B-002 Pick a name  `P1`\n- Done when: the name is in the README\n\(question)- Checked: 2026-12-10\n"
        let doc = try BacklogDocument(parsing: file).applying(.answer(id: "B-002", text: "Tabletop", date: "2026-12-21"))
        #expect(doc.text == "## Ready\n\n### B-002 Pick a name  `P1`\n- Done when: the name is in the README\n\(question)- Answer: 2026-12-21 Tabletop\n- Checked: 2026-12-10\n\n## Blocked\n")
        #expect(doc.item("B-002")?.answered(in: .ready) == AnsweredQuestion(
            question: "Steff, Tabletop or Backlog Desk? The domain is free for both, so only the name counts.", answer: "2026-12-21 Tabletop"))
    }

    @Test func multiLineAnswerIsFlattenedAndEmptyIsRefused() throws {
        let doc = try BacklogDocument(parsing: Self.file).applying(.answer(id: "B-002", text: "  Tabletop,\n  because\tit is short \n\n", date: "2026-12-21"))
        #expect(doc.item("B-002")?.field("Answer") == "2026-12-21 Tabletop, because it is short")
        for empty in ["", "   ", "\n \t\n"] {
            #expect(throws: BacklogRuleError.needsAnswer("B-002")) {
                try BacklogDocument(parsing: Self.file).applying(.answer(id: "B-002", text: empty, date: "2026-12-21"))
            }
        }
        #expect(throws: BacklogRuleError.notBlocked("B-001")) {
            try BacklogDocument(parsing: Self.file).applying(.answer(id: "B-001", text: "x", date: "2026-12-21"))
        }
        #expect(throws: BacklogRuleError.noSuchItem("B-099")) {
            try BacklogDocument(parsing: Self.file).applying(.answer(id: "B-099", text: "x", date: "2026-12-21"))
        }
    }

    /// B-071: Apply with a typed answer keeps the form's other edits and sends the answer in the same save.
    @Test func applyWithATypedAnswerKeepsTheOtherEditsAndSendsIt() throws {
        var s = EditSession(base: BacklogDocument(parsing: Self.file), sha: "rev-a")
        let item = try #require(s.current.item("B-002"))
        var edit = ItemEdit(item)
        edit.notes = "three candidates"
        edit.waitingOn = "Steff, which name?"
        edit.answer = " Tabletop\n"
        for op in try edit.ops(for: item, in: .blocked, date: "2026-12-22") { try s.perform(op) }
        #expect(s.current.items(in: .ready).map(\.id) == ["B-002", "B-001"])
        #expect(s.current.text.contains("""
        - Notes: three candidates
        - Waiting on: Steff, which name?
        - Answer: 2026-12-22 Tabletop
        - Checked: 2026-12-10
        """))
        #expect(s.current.text.components(separatedBy: "- Answer:").count == 2)
        #expect(s.commitMessage == "backlog: B-002 notes, B-002 waiting on, answer B-002")
    }

    /// B-079: Send answer uses the same edits as Apply; title and priority travel with the answer.
    @Test func sendingAnAnswerKeepsATypedTitleAndPriority() throws {
        var s = EditSession(base: BacklogDocument(parsing: Self.file), sha: "rev-a")
        let item = try #require(s.current.item("B-002"))
        var edit = ItemEdit(item)
        edit.title = "Pick the name"
        edit.priority = .p3
        edit.answer = "Tabletop"
        for op in try edit.ops(for: item, in: .blocked, date: "2026-12-22") { try s.perform(op) }
        #expect(s.current.text.contains("### B-002 Pick the name  `P3`"))
        #expect(s.current.item("B-002")?.field("Answer") == "2026-12-22 Tabletop")
        #expect(s.current.sectionKind(of: "B-002") == .ready)
        #expect(s.commitMessage == "backlog: B-002 retitled, B-002 P3, answer B-002")
    }

    /// B-079: the item can be refreshed while the sheet is open; fields nobody touched must not go back.
    @Test func untouchedFieldsNeverUndoANewerVersionOfTheItem() throws {
        let opened = try #require(BacklogDocument(parsing: Self.file).item("B-002"))
        var edit = ItemEdit(opened)
        edit.notes = "three candidates"
        edit.answer = "Tabletop"
        let newer = try BacklogDocument(parsing: Self.file)
            .applying(.editTitle(id: "B-002", title: "Pick a short name"))
            .applying(.setPriority(id: "B-002", priority: .p2))
            .applying(.setField(id: "B-002", key: "Waiting on", value: "Steff, Tabletop or Desk?"))
        let ops = try edit.ops(for: try #require(newer.item("B-002")), in: .blocked, date: "2026-12-22")
        #expect(ops == [.setField(id: "B-002", key: "Notes", value: "three candidates"),
                        .answer(id: "B-002", text: "Tabletop", date: "2026-12-22")])
    }

    @Test func aBlankAnswerGivesNoEditAndALateOneIsRefusedNotDropped() throws {
        let doc = BacklogDocument(parsing: Self.file)
        let item = try #require(doc.item("B-002"))
        var edit = ItemEdit(item)
        edit.answer = " \n "
        #expect(try edit.ops(for: item, in: .blocked, date: "2026-12-22") == [])
        edit.answer = "Tabletop"
        let moved = try doc.applying(.move(id: "B-002", to: .ready, index: nil, date: "2026-12-22"))
        let ops = try edit.ops(for: item, in: .ready, date: "2026-12-22")
        #expect(throws: BacklogRuleError.notBlocked("B-002")) { try ops.reduce(moved) { try $0.applying($1) } }
    }

    // MARK: B-127, a typed answer that can no longer be sent

    /// The sheet's form: notes changed and an answer typed while B-002 waited on Steff.
    private func typed() throws -> ItemEdit {
        var edit = ItemEdit(try #require(BacklogDocument(parsing: Self.file).item("B-002")))
        edit.notes = "three candidates"
        edit.answer = "Tabletop"
        return edit
    }

    private static let newer: [(BacklogOp, UnsentReason, BacklogRuleError)] = [
        (.move(id: "B-002", to: .ready, index: nil, date: "2026-12-22"), .leftBlocked, .notBlocked("B-002")),
        (.setField(id: "B-002", key: "Waiting on", value: "vendor, the invoice"), .notForYou, .notWaitingOnYou("B-002")),
    ]

    @Test(arguments: newer)
    func anAnswerThatCanNoLongerBeSentIsClearedOrLeftOutNeverDropped(_ op: BacklogOp, _ reason: UnsentReason, _ refusal: BacklogRuleError) throws {
        let doc = try BacklogDocument(parsing: Self.file).applying(op)
        let item = try #require(doc.item("B-002")), kind = try #require(doc.sectionKind(of: "B-002"))
        var edit = try typed()
        #expect(edit.unsentAnswer(for: item, in: kind, locked: false, name: "Steff") == reason)
        #expect(reason.canSaveTheRest)
        // Apply as it is refuses, and so does an action with the form's draft.
        #expect(throws: refusal) { try edit.ops(for: item, in: kind, date: "2026-12-22", name: "Steff").reduce(doc) { try $0.applying($1) } }
        #expect(throws: refusal) {
            try doc.ops(.drop(reason: "not wanted"), on: "B-002", draft: edit, date: "2026-12-22", name: "Steff").reduce(doc) { try $0.applying($1) }
        }
        // Saving the rest writes the other edit and no answer.
        let rest = try edit.withoutUnsent(for: item, in: kind, locked: false, name: "Steff").ops(for: item, in: kind, date: "2026-12-22", name: "Steff")
        #expect(rest == [.setField(id: "B-002", key: "Notes", value: "three candidates")])
        #expect(try !rest.reduce(doc) { try $0.applying($1) }.text.contains("- Answer:"))
        #expect(edit.answer == "Tabletop")
        // Clearing makes Apply work again.
        edit.answer = ""
        #expect(edit.unsentAnswer(for: item, in: kind, locked: false, name: "Steff") == nil)
        #expect(try edit.ops(for: item, in: kind, date: "2026-12-22", name: "Steff") == rest)
    }

    @Test func anUnsentAnswerIsOnlyReportedWhenThereIsOne() throws {
        let item = try #require(BacklogDocument(parsing: Self.file).item("B-002"))
        var edit = try typed()
        #expect(edit.unsentAnswer(for: item, in: .blocked, locked: false, name: "Steff") == nil)
        #expect(try edit.ops(for: item, in: .blocked, date: "2026-12-22", name: "Steff").last == .answer(id: "B-002", text: "Tabletop", date: "2026-12-22"))
        #expect(edit.unsentAnswer(for: item, in: .done, locked: false, name: "Steff") == .closed)
        #expect(edit.unsentAnswer(for: item, in: .doing, locked: true, name: "Steff") == .inSprint)
        #expect(!UnsentReason.closed.canSaveTheRest && !UnsentReason.inSprint.canSaveTheRest)
        edit.answer = " \n"
        #expect(edit.unsentAnswer(for: item, in: .ready, locked: false, name: "Steff") == nil)
    }

    @Test func commitMessageIsAnswerID() throws {
        var s = EditSession(base: BacklogDocument(parsing: Self.file), sha: "rev-a")
        try s.perform(.answer(id: "B-002", text: "Tabletop", date: "2026-12-21"))
        #expect(s.commitMessage == "backlog: answer B-002")
    }

    @Test func answerIsReplayedOnANewerFileNeverOverwriting() async throws {
        let token = "tok-answer"
        let repo = RepoRef(owner: "CoachSteff", name: "answer-fixture")
        StubForge.seed(token: token, path: "BACKLOG.md", text: Self.file, revision: "rev-a")
        var github = GitHubClient(connection: .gitHub, token: token)
        github.session = StubForge.session
        let provider: any RepositoryProvider = github

        let read = try #require(try await provider.readFile(repo, path: "BACKLOG.md"))
        var session = EditSession(base: BacklogDocument(parsing: read.text), sha: read.revision)
        try session.perform(.answer(id: "B-002", text: "Tabletop", date: "2026-12-21"))

        // Someone else saves in between: another item changes.
        let theirsText = Self.file.replacingOccurrences(of: "- Waiting on: vendor, the invoice", with: "- Waiting on: vendor, the invoice and the date")
        let theirsRev = try await provider.writeFile(repo, path: "BACKLOG.md", text: theirsText, revision: "rev-a", message: "theirs")

        await #expect(throws: RepoError.conflict) {
            try await provider.writeFile(repo, path: "BACKLOG.md", text: session.current.text, revision: session.baseSHA, message: session.commitMessage)
        }
        #expect(StubForge.file(token: token, path: "BACKLOG.md")?.text == theirsText)

        // The existing conflict path: read the newer file, no clash on B-002, replay the answer.
        let newer = try #require(try await provider.readFile(repo, path: "BACKLOG.md"))
        let remote = BacklogDocument(parsing: newer.text)
        #expect(session.conflicts(with: remote).isEmpty)
        #expect(session.rebase(onto: remote, sha: newer.revision, keepTheirs: []).isEmpty)
        #expect(session.ops == [.answer(id: "B-002", text: "Tabletop", date: "2026-12-21")])
        _ = try await provider.writeFile(repo, path: "BACKLOG.md", text: session.current.text, revision: session.baseSHA, message: session.commitMessage)

        let written = try #require(StubForge.file(token: token, path: "BACKLOG.md"))
        #expect(written.revision != theirsRev)
        let want = try BacklogDocument(parsing: theirsText).applying(.answer(id: "B-002", text: "Tabletop", date: "2026-12-21")).text
        #expect(written.text == want)
        #expect(written.text.contains("- Waiting on: vendor, the invoice and the date"))
        #expect(written.text.contains("- Waiting on: Steff, Tabletop or Backlog Desk?\n- Answer: 2026-12-21 Tabletop\n"))
        let puts = StubForge.requests { $0.method == "PUT" && $0.path.hasSuffix("answer-fixture/contents/BACKLOG.md") }
        #expect(puts.count == 3)
    }

    @Test func aRemoteChangeToTheSameItemIsAConflictForSteffToResolve() throws {
        var session = EditSession(base: BacklogDocument(parsing: Self.file), sha: "rev-a")
        try session.perform(.answer(id: "B-002", text: "Tabletop", date: "2026-12-21"))
        let remote = BacklogDocument(parsing: Self.file.replacingOccurrences(of: "two candidates", with: "three candidates"))
        #expect(session.conflicts(with: remote) == ["B-002"])
    }
}
