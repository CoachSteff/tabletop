import Foundation
import Testing
@testable import TabletopKit

/// Edits undone or discarded while the save that writes them is on its way (B-167).
@Suite struct UndoDuringSaveTests {
    let repo = RepoRef(owner: "steff", name: "demo")
    static let p1 = BacklogOp.setPriority(id: "B-006", priority: .p1)
    static let checked = BacklogOp.stampChecked(id: "B-007", date: today)

    static func add(_ id: String, _ title: String) -> BacklogOp {
        .add(id: id, title: title, priority: .p2, doneWhen: nil, notes: nil, source: "app", date: today)
    }

    /// A session whose save of `edits` is on its way.
    static func saving(_ edits: [BacklogOp], text: String = sample) throws -> EditSession {
        var session = EditSession(base: BacklogDocument(parsing: text), sha: "r1")
        for edit in edits { try session.perform(edit) }
        session.startSave()
        return session
    }

    /// `saving`, with the last edit undone before the save landed.
    static func undone(_ edits: [BacklogOp], then more: [BacklogOp] = [], text: String = sample) throws -> EditSession {
        var session = try saving(edits, text: text)
        session.undo()
        for edit in more { try session.perform(edit) }
        session.saved(sha: "r2")
        return session
    }

    // MARK: Undo

    @Test func anEditAfterTheUndoStaysAndTheUndoneOneLeavesTheFile() async throws {
        let file = SlowFile(sample)
        var session = EditSession(base: BacklogDocument(parsing: sample), sha: "r1")
        try session.perform(Self.p1)
        session.startSave()
        let writing = session
        session.undo()
        try session.perform(Self.checked)
        let shown = session.current.text
        guard case .saved(let sha) = try await BacklogWriter(file).save(writing, to: repo) else { Issue.record("not saved"); return }
        #expect(await file.text.contains("empty-state message  `P1`"))
        session.saved(sha: sha)
        #expect(session.ops == [Self.checked] && session.takenBack == [Self.p1] && session.canSave)
        #expect(session.current.text == shown)

        session.startSave()
        guard case .saved(let next) = try await BacklogWriter(file).save(session, to: repo) else { Issue.record("not saved"); return }
        session.saved(sha: next)
        #expect(await file.text == sample.replacingOccurrences(of: "2026-11-26, still wanted per spec section 4.", with: today))
        #expect(await file.messages == ["backlog: B-006 P1", "backlog: undo B-006 P1, B-007 checked"])
        #expect(!session.hasChanges && session.base.text == shown)
    }

    @Test func anUndoThatLeavesNoEditsStillSaves() throws {
        var session = try Self.saving([Self.p1])
        session.undo()
        // Leaving the app right now must know there is something left to save.
        #expect(session.canSave && session.ops.isEmpty && !session.canUndo && session.unsavedCount == 1)
        session.saved(sha: "r2")
        #expect(session.canSave && session.unsavedCount == 1 && session.current.text == sample && session.base.text != sample)
        #expect(session.commitMessage == "backlog: undo B-006 P1")
        // Undoing or discarding more does not bring the edit back.
        session.undo()
        session.discard()
        #expect(session.canSave && session.current.text == sample)
        session.startSave()
        session.saved(sha: "r3")
        #expect(!session.hasChanges && session.base.text == sample && session.baseSHA == "r3")
    }

    @Test func aNewAddMayReuseTheIDOfTheUndoneOne() throws {
        let session = try Self.undone([Self.add("B-008", "Old")], then: [Self.add("B-008", "New")])
        #expect(session.ops == [Self.add("B-008", "New")])
        #expect(session.base.item("B-008")?.title == "Old" && session.current.item("B-008")?.title == "New")
        #expect(session.current.allItems.count { $0.item.id == "B-008" } == 1 && !session.current.text.contains("Old"))
        #expect(session.commitMessage == "backlog: undo add B-008, add B-008")
    }

    @Test(arguments: [
        BacklogOp.markDone(id: "B-006", evidence: "seen", commit: nil, date: today), .drop(id: "B-007", reason: "no", date: today),
        .answer(id: "B-003", text: "a comma", date: today), .move(id: "B-006", to: .doing, index: 0, date: today),
        .setField(id: "B-006", key: "Notes", value: "one\ntwo"), .setAutopilot(AutopilotPause.byHand(on: "Mac", by: "Steff").changes),
    ])
    func whateverWasUndoneTheFileEndsUpAsShown(_ op: BacklogOp) throws {
        let session = try Self.undone([Self.p1, op], then: [Self.checked])
        var expected = EditSession(base: BacklogDocument(parsing: sample), sha: nil)
        try expected.perform([Self.p1, Self.checked])
        #expect(session.current.text == expected.current.text && session.base.item("B-006")?.priority == .p1)
        // Undoing the later edit goes back to the board without the undone one, not to the file.
        var back = session
        back.undo()
        #expect(back.current.item("B-007") == BacklogDocument(parsing: sample).item("B-007") && back.takenBack == [op] && back.canSave)
    }

    @Test func theSameEditTwiceIsNotTakenForOne() throws {
        // Undone and done again: the file has it already.
        let again = try Self.undone([Self.p1], then: [Self.p1])
        #expect(!again.hasChanges && again.current.item("B-006")?.priority == .p1 && again.current.text == again.base.text)
        let more = try Self.undone([Self.p1], then: [Self.p1, Self.checked])
        #expect(more.canSave && more.ops == [Self.p1, Self.checked])
        #expect(more.current.item("B-006")?.priority == .p1 && more.current.item("B-007")?.field("Checked") == today)
        // Only the copy made during the save is undone: nothing to take back.
        var second = try Self.saving([Self.p1])
        try second.perform(Self.p1)
        second.undo()
        second.saved(sha: "r2")
        #expect(!second.hasChanges && second.current.item("B-006")?.priority == .p1)
    }

    @Test func aSecondUndoDuringTheNextSaveCounts() throws {
        var session = try Self.undone([Self.p1, Self.checked])
        #expect(session.takenBack == [Self.checked])
        try session.perform(Self.add("B-008", "New"))
        session.startSave()
        session.undo()
        session.saved(sha: "r3")
        #expect(session.takenBack == [Self.add("B-008", "New")])
        #expect(session.current.text == sample.replacingOccurrences(of: "message  `P2`", with: "message  `P1`"))
    }

    @Test func aFileBeingCreatedIsNotUndone() throws {
        var session = try Self.saving([.createFile(project: "demo", date: today), Self.add("B-001", "First")], text: "")
        session.undo()
        #expect(!session.canUndo)
        session.undo()
        session.discard()
        session.saved(sha: "r2")
        #expect(session.current.isRecognisable && session.current.allItems.isEmpty && session.takenBack == [Self.add("B-001", "First")])
    }

    // MARK: Discard

    @Test func anEditAfterADiscardDuringASaveStays() throws {
        var session = try Self.saving([Self.p1, Self.add("B-008", "Old")])
        try session.perform(Self.add("B-009", "During"))
        session.discard()
        #expect(session.current.text == sample && session.canSave)
        try session.perform(Self.checked)
        session.saved(sha: "r2")
        #expect(session.ops == [Self.checked] && session.canSave)
        #expect(session.current.text == sample.replacingOccurrences(of: "2026-11-26, still wanted per spec section 4.", with: today))
        // The discarded edits that were written come out of the file with it.
        #expect(session.commitMessage == "backlog: undo add B-008, undo B-006 P1, B-007 checked")
    }

    // MARK: Nothing undone, nothing written

    @Test func editsDuringASaveWithoutAnUndoAreAsBefore() throws {
        var session = try Self.saving([Self.p1])
        let written = session.current.text
        try session.perform(Self.checked)
        try session.perform(Self.add("B-008", "New"))
        session.undo()
        session.saved(sha: "r2")
        #expect(session.base.text == written && session.baseSHA == "r2" && !session.isSaving)
        #expect(session.ops == [Self.checked] && session.takenBack.isEmpty && session.commitMessage == "backlog: B-007 checked")
        session.discard()
        #expect(!session.hasChanges && session.current.text == written)

        // Then someone else changes the file: their edit and ours both stay.
        var merged = try Self.saving([Self.p1])
        try merged.perform(Self.checked)
        merged.saved(sha: "r2")
        let theirs = BacklogDocument(parsing: written.replacingOccurrences(of: "Switch the export", with: "Turn the export"))
        #expect(merged.conflicts(with: theirs).isEmpty && merged.rebase(onto: theirs, sha: "r3", keepTheirs: []).isEmpty)
        #expect(merged.ops == [Self.checked] && merged.current.item("B-006")?.priority == .p1)
        #expect(merged.current.item("B-003")?.title == "Turn the export to CSV")
        let clash = BacklogDocument(parsing: written.replacingOccurrences(of: "Look into", with: "Check"))
        #expect(merged.conflicts(with: clash) == ["B-007"])
        // An item edited in the last save and again now was not changed by anyone else.
        try merged.perform(.editTitle(id: "B-006", title: "Again"))
        #expect(merged.conflicts(with: theirs).isEmpty)
    }

    @Test func aSaveThatWroteNothingLeavesNothingToTakeBack() throws {
        var session = try Self.saving([Self.p1])
        session.undo()
        session.saveStopped()
        #expect(!session.hasChanges && !session.isSaving && session.current.text == sample && session.baseSHA == "r1")
        // Refused because of a newer file: the edits go on top of that, the undone one does not.
        var refused = try Self.saving([Self.p1])
        refused.undo()
        try refused.perform(Self.checked)
        refused.saveStopped()
        #expect(refused.rebase(onto: BacklogDocument(parsing: sample), sha: "r3", keepTheirs: []).isEmpty)
        #expect(refused.ops == [Self.checked] && refused.takenBack.isEmpty && refused.current.item("B-006")?.priority == .p2)
        // What an earlier save still has to be rid of stays when the next one fails.
        var later = try Self.undone([Self.p1])
        later.startSave()
        later.saveStopped()
        #expect(later.takenBack == [Self.p1] && later.canSave && later.current.text == sample)
    }

    // MARK: A newer file afterwards

    @Test func aMergeKeepsTheUndoneEditOutAndTheNewOneIn() throws {
        var session = try Self.undone([Self.p1], then: [Self.checked])
        let theirs = BacklogDocument(parsing: session.base.text.replacingOccurrences(of: "Switch the export", with: "Turn the export"))
        #expect(session.conflicts(with: theirs).isEmpty)
        #expect(session.rebase(onto: theirs, sha: "r3", keepTheirs: []).isEmpty)
        #expect(session.current.text == sample.replacingOccurrences(of: "Switch the export", with: "Turn the export")
            .replacingOccurrences(of: "2026-11-26, still wanted per spec section 4.", with: today))
        #expect(session.ops == [Self.checked] && session.takenBack == [Self.p1] && session.canSave)
    }

    @Test func aMergeTakesAnUndoneAddOutButNotAnotherItemWithItsID() throws {
        let written = try Self.undone([Self.add("B-008", "Old")]).base
        // Someone added B-009 meanwhile: ours moves on to a free number.
        var session = try Self.undone([Self.add("B-008", "Old")], then: [Self.add("B-008", "New")])
        #expect(session.rebase(onto: try written.applying(Self.add("B-009", "Theirs")), sha: "r3", keepTheirs: []).isEmpty)
        #expect(session.current.item("B-008") == nil && session.current.item("B-009")?.title == "Theirs" && session.current.item("B-010")?.title == "New")

        // Someone worked on the undone one: a question, and keeping theirs does not cost the new item.
        let edited = try written.applying(.setPriority(id: "B-008", priority: .p1))
        for (keepTheirs, titles) in [(Set(["B-008"]), ["Old", "New"]), ([], ["New"])] {
            var session = try Self.undone([Self.add("B-008", "Old")], then: [Self.add("B-008", "New")])
            #expect(session.conflicts(with: edited) == ["B-008"])
            #expect(session.rebase(onto: edited, sha: "r3", keepTheirs: keepTheirs).isEmpty)
            #expect(session.current.allItems.map(\.item.title).filter { ["Old", "New"].contains($0) } == titles)
        }
    }

    @Test func aMergePutsAnItemBackWhereItStood() throws {
        let session = try Self.undone([.markDone(id: "B-006", evidence: "seen", commit: nil, date: today)])
        let theirs = try session.base.applying(Self.checked)
        var merged = session
        #expect(merged.rebase(onto: theirs, sha: "r3", keepTheirs: []).isEmpty)
        #expect(merged.current.text == (try BacklogDocument(parsing: sample).applying(Self.checked)).text)

        // The same item changed on both sides: mine puts back only what the undone edit had changed.
        var priority = try Self.undone([Self.p1])
        let retitled = try priority.base.applying(.editTitle(id: "B-006", title: "Theirs"))
        #expect(priority.conflicts(with: retitled) == ["B-006"])
        var kept = priority
        _ = kept.rebase(onto: retitled, sha: "r3", keepTheirs: ["B-006"])
        #expect(!kept.hasChanges && kept.current.text == retitled.text)
        _ = priority.rebase(onto: retitled, sha: "r3", keepTheirs: [])
        #expect(priority.current.item("B-006")?.priority == .p2 && priority.current.item("B-006")?.title == "Theirs")

        // A sprint took it meanwhile: its version wins, and the app says so.
        var locked = try Self.undone([Self.p1])
        let sprint = BacklogDocument(parsing: locked.base.text.replacingOccurrences(of: "## Ready\n", with: "")
            .replacingOccurrences(of: "verified in the browser.\n", with: "verified in the browser.\n- Sprint: lead\n\n## Ready\n"))
        #expect(sprint.isLocked("B-006") && locked.conflicts(with: sprint).isEmpty)
        let report = locked.rebaseReportingErrors(onto: sprint, sha: "r3", keepTheirs: [])
        #expect(report.map(\.op) == [Self.p1] && report.first?.error as? BacklogRuleError == .inSprint("B-006"))
        #expect(!locked.hasChanges && locked.current.text == sprint.text)
    }

    @Test func aMergeUndoesOnlyTheAutopilotFieldsOfTheUndoneEdit() throws {
        let text = AutopilotTests.complete
        let trigger = BacklogOp.setAutopilot([AutopilotChange(field: .trigger, value: .string("on-ready"))])
        var session = try Self.undone([trigger], text: text)
        let paused = session.base.text.replacingOccurrences(of: "  paused: false", with: "  paused: true")
        #expect(paused != session.base.text && session.base.text != text)
        #expect(session.rebase(onto: BacklogDocument(parsing: paused), sha: "r3", keepTheirs: []).isEmpty)
        // The value is back; Tabletop quotes the ones it writes.
        #expect(session.current.text == text.replacingOccurrences(of: "  paused: false", with: "  paused: true")
            .replacingOccurrences(of: "daily 06:30", with: "\"daily 06:30\""))
    }
}

/// A repo with one file that keeps to revisions.
private actor SlowFile: RepositoryProvider {
    nonisolated let connection = Connection.gitHub
    private(set) var text: String
    private(set) var messages: [String] = []

    init(_ text: String) { self.text = text }

    func listRepos() async throws -> [RepoRef] { [] }
    func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? { nil }
    func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? { RemoteFile(text: text, revision: "r\(messages.count + 1)") }
    func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
        guard revision == "r\(messages.count + 1)" else { throw RepoError.conflict }
        self.text = text
        messages.append(message)
        return "r\(messages.count + 1)"
    }
}
