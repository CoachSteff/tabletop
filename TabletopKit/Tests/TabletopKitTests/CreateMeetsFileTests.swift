import Foundation
import Testing
@testable import TabletopKit

/// Create in a repo where a BACKLOG.md appeared meanwhile (B-170).
@Suite struct CreateMeetsFileTests {
    let repo = RepoRef(owner: "steff", name: "demo")
    static let create = BacklogOp.createFile(project: "demo", date: today)

    static func add(_ id: String, _ title: String) -> BacklogOp {
        .add(id: id, title: title, priority: .p2, doneWhen: nil, notes: nil, source: "app", date: today)
    }

    static func creating(_ more: [BacklogOp] = []) throws -> EditSession {
        var session = EditSession(base: BacklogDocument(parsing: ""), sha: nil)
        for op in [create] + more { try session.perform(op) }
        return session
    }

    /// Saves as the app does, up to the merge. Nil when it was simply written.
    fileprivate func meet(_ session: inout EditSession, _ file: FoundFile) async throws -> EditSession.RebaseNotice? {
        let writing = session
        session.startSave()
        switch try await BacklogWriter(file).save(writing, to: repo) {
        case .saved(let sha):
            session.saved(sha: sha)
            return nil
        case .changed(let found):
            session.saveStopped()
            guard case .readable(let remote) = NativeBacklog(found) else { Issue.record("not readable"); return nil }
            #expect(session.conflicts(with: remote).isEmpty)
            return .init(skipped: session.rebaseReportingErrors(onto: remote, sha: found.revision, keepTheirs: []))
        case .gone, .hidden:
            Issue.record("no file")
            return nil
        }
    }

    // Also files without sections, which `createFile` by itself would write over.
    @Test(arguments: [sample, "", "\n", "---\ntitle: Kept\nnext_id: 9\n---\n"])
    func theFoundFileIsShownAndNotWritten(_ text: String) async throws {
        let file = FoundFile(text)
        var session = try Self.creating()
        #expect(session.hasChanges && !session.hasEditsToKeep)
        guard case .fileExists? = try await meet(&session, file) else { Issue.record("wrong notice"); return }
        #expect(!session.canSave && !session.canUndo && session.baseSHA == "r1")
        #expect(session.current.text == BacklogDocument(parsing: text).text)
        #expect(await file.text == text)
        #expect(await file.writes == 0)
    }

    @Test func aRetryAfterNoConnectionMeetsTheFileTheSameWay() async throws {
        let file = FoundFile(nil)
        await file.goOffline(true)
        var session = try Self.creating()
        session.startSave()
        let writing = session
        await #expect(throws: URLError.self) { try await BacklogWriter(file).save(writing, to: repo) }
        session.saveStopped()
        #expect(session.canSave)

        await file.appear(sample)
        await file.goOffline(false)
        guard case .fileExists? = try await meet(&session, file) else { Issue.record("wrong notice"); return }
        #expect(!session.canSave && session.current.text == sample)
        #expect(await file.text == sample)
        #expect(await file.writes == 0)
    }

    @Test func itemsAddedMeanwhileGoOnTopAndAreSaved() async throws {
        let file = FoundFile(sample)
        var session = try Self.creating([Self.add("B-001", "Mine"), .setPriority(id: "B-001", priority: .p1)])
        #expect(session.hasEditsToKeep)
        guard case .fileExists? = try await meet(&session, file) else { Issue.record("wrong notice"); return }
        #expect(session.canSave && session.unsavedCount == 2 && !session.ops.contains(Self.create))
        let id = BacklogDocument.formatID(BacklogDocument(parsing: sample).nextID)
        #expect(session.current.item(id)?.title == "Mine" && session.current.item(id)?.priority == .p1)

        #expect(try await meet(&session, file) == nil)
        #expect(!session.hasChanges)
        let saved = BacklogDocument(parsing: try #require(await file.text))
        #expect(saved.item(id)?.title == "Mine")
        #expect(saved.allItems.count == BacklogDocument(parsing: sample).allItems.count + 1)
    }

    @Test func otherEditsThatNoLongerFitAreReportedWithoutTheCreate() throws {
        let error = BacklogRuleError.noSuchItem("B-099")
        let lost = (op: BacklogOp.setPriority(id: "B-099", priority: .p1), error: error as any Error)
        let create = (op: Self.create, error: BacklogRuleError.fileExists as any Error)
        for skipped in [[create, lost], [lost]] {
            guard case .leftOut(let errors)? = EditSession.RebaseNotice(skipped: skipped) else { Issue.record("wrong notice"); return }
            #expect(errors.map { $0 as? BacklogRuleError } == [error])
        }
        #expect(EditSession.RebaseNotice(skipped: []) == nil)
    }

    @Test func anAddedItemsEditThatDoesNotFitTheFoundFileIsReported() throws {
        var session = EditSession(base: BacklogDocument(parsing: ""), sha: nil, format: BacklogFormat(writesNewFormat: true))
        for op in [Self.create, Self.add("B-001", "One"), Self.add("B-002", "Two"), .setDependencies(id: "B-002", ids: ["B-001"])] { try session.perform(op) }
        // The new file would have had the version this needs; the one found has not.
        let skipped = session.rebaseReportingErrors(onto: BacklogDocument(parsing: sample), sha: "r1", keepTheirs: [])
        guard case .leftOut(let errors)? = EditSession.RebaseNotice(skipped: skipped) else { Issue.record("wrong notice"); return }
        #expect(errors.map { $0 as? BacklogRuleError } == [.needsFormatVersion])
        #expect(session.unsavedCount == 2)
    }

    @Test func onlyOtherEditsKeepTheBoardFromAnUnreadableFile() throws {
        var session = try Self.creating([Self.add("B-001", "Mine")])
        #expect(session.hasEditsToKeep)
        session.undo()
        #expect(session.hasChanges && !session.hasEditsToKeep)
        // An item added and undone while the create was on its way is in no file, once that was refused.
        try session.perform(Self.add("B-001", "Mine"))
        session.startSave()
        session.undo()
        #expect(session.hasEditsToKeep)
        session.saveStopped()
        #expect(!session.hasEditsToKeep)

        var ordinary = EditSession(base: BacklogDocument(parsing: sample), sha: "r1")
        #expect(!ordinary.hasEditsToKeep)
        try ordinary.perform(.setPriority(id: "B-006", priority: .p1))
        #expect(ordinary.hasEditsToKeep)
    }

    @Test func withoutAFileCreateStillWritesOne() async throws {
        let file = FoundFile(nil)
        var session = try Self.creating()
        #expect(try await meet(&session, file) == nil)
        #expect(!session.hasChanges && session.baseSHA == "r1")
        #expect(await file.text == session.current.text)
        #expect(await file.writes == 1)
    }
}

/// A repo whose one file may turn up later, and that may be out of reach. It counts the writes it accepts.
private actor FoundFile: RepositoryProvider {
    nonisolated let connection = Connection.gitHub
    private(set) var text: String?
    private(set) var writes = 0
    private var version = 1
    private var offline = false

    init(_ text: String?) { self.text = text }

    func appear(_ text: String) { self.text = text }
    func goOffline(_ offline: Bool) { self.offline = offline }

    func listRepos() async throws -> [RepoRef] { [] }
    func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? { nil }
    func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? {
        if offline { throw URLError(.notConnectedToInternet) }
        return text.map { RemoteFile(text: $0, revision: "r\(version)") }
    }
    func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
        if offline { throw URLError(.notConnectedToInternet) }
        guard revision == (self.text == nil ? nil : "r\(version)") else { throw RepoError.conflict }
        if self.text != nil { version += 1 }
        self.text = text
        writes += 1
        return "r\(version)"
    }
}
