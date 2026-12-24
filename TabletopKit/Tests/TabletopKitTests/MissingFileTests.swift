import Foundation
import Testing
@testable import TabletopKit

/// BACKLOG.md disappears from a repo whose board is open (B-136).
@Suite struct MissingFileTests {
    static let text = UnreadableBacklogTests.backlog
    let repo = RepoRef(owner: "steff", name: "demo")

    func edited(sha: String? = "r1") throws -> EditSession {
        var session = EditSession(base: BacklogDocument(parsing: Self.text), sha: sha)
        try session.perform(.setPriority(id: "B-001", priority: .p1))
        return session
    }

    func gone() throws -> EditSession {
        var session = try edited()
        session.fileWentMissing()
        return session
    }

    // MARK: What is known

    @Test func aMissingFileKeepsTheCopyAndItsEditsAndStopsSaving() throws {
        var session = try edited()
        #expect(session.canSave && !session.fileIsGone)
        let shown = session.current.text
        session.fileWentMissing()
        #expect(session.fileIsGone && session.hasChanges && !session.canSave && session.current.text == shown)
        // Edits stay possible, and undoing or discarding them does not bring the file back.
        try session.perform(.setPriority(id: "B-002", priority: .p1))
        #expect(session.ops.count == 2 && session.fileIsGone && !session.canSave)
        session.undo()
        #expect(session.ops.count == 1 && session.fileIsGone)
        session.fileIsBack()
        #expect(session.canSave && session.current.text == shown)
        session.fileWentMissing()
        session.discard()
        #expect(session.fileIsGone && !session.hasChanges)
    }

    @Test func aBoardThatNeverHadAFileMissesNone() throws {
        var session = try edited(sha: nil)
        session.fileWentMissing()
        #expect(!session.fileIsGone && session.canSave)
    }

    @Test func aWriteOrAMergeMeansTheFileIsThere() throws {
        var saved = try gone(), merged = try gone()
        saved.saved(sha: "r2", document: saved.current, count: 1)
        #expect(!saved.fileIsGone && !saved.hasChanges && saved.baseSHA == "r2")
        #expect(merged.rebase(onto: BacklogDocument(parsing: Self.text), sha: "r2", keepTheirs: []).isEmpty)
        #expect(!merged.fileIsGone && merged.canSave)
    }

    // MARK: Save

    @Test func aSaveToAFileKnownToBeGoneSendsNothing() async throws {
        let provider = OneFile(nil)
        #expect(try await BacklogWriter(provider).save(try gone(), to: repo).isGone)
        #expect(await provider.calls.isEmpty)
    }

    @Test func aSaveMergesOnlyWhenTheFileIsThere() async throws {
        let there = OneFile("## Ready\n")
        guard case .changed(let file) = try await BacklogWriter(there).save(try edited(sha: "old"), to: repo) else {
            Issue.record("expected the newer file")
            return
        }
        #expect(file.text == "## Ready\n")
        #expect(await there.calls == ["write over old", "read"])
    }

    @Test(arguments: [RepoError.conflict, .notFound, .badResponse, .http(400, "A file with this name doesn't exist"), .http(422, ""), .http(500, "")])
    func anyRefusalIsFollowedByALookAtTheFile(_ refusal: RepoError) async throws {
        let provider = OneFile(nil, refusing: refusal)
        #expect(try await BacklogWriter(provider).save(try edited(), to: repo).isGone)
        #expect(await provider.calls == ["write over r1", "read"])
        // The file is there: then the refusal was about something else, and that is what the user reads.
        if refusal != .conflict {
            await #expect(throws: refusal) { try await BacklogWriter(OneFile(Self.text, refusing: refusal)).save(try edited(), to: repo) }
        }
    }

    @Test(arguments: [RepoError.unauthorized, .rateLimited, .tooLarge, .noToken])
    func aRefusalForAnotherReasonAsksNothingMore(_ refusal: RepoError) async throws {
        let provider = OneFile(nil, refusing: refusal)
        await #expect(throws: refusal) { try await BacklogWriter(provider).save(try edited(), to: repo) }
        #expect(await provider.calls == ["write over r1"])
    }

    @Test func aNewBacklogThatIsRefusedIsNotCalledGone() async throws {
        await #expect(throws: RepoError.notFound) {
            try await BacklogWriter(OneFile(nil, refusing: .notFound)).save(try edited(sha: nil), to: repo)
        }
    }

    // MARK: Put it back

    @Test func puttingBackCreatesTheBoardAsShown() async throws {
        let provider = OneFile(nil), session = try gone()
        guard case .saved = try await BacklogWriter(provider).putBack(session, in: repo) else { Issue.record("not written"); return }
        #expect(await provider.calls == ["create: backlog: put BACKLOG.md back, B-001 P1"])
        #expect(await provider.text == session.current.text)
        #expect(session.current.item("B-001")?.priority == .p1)
        // Without edits there is a copy to put back all the same.
        var clean = session
        clean.discard()
        let other = OneFile(nil)
        _ = try await BacklogWriter(other).putBack(clean, in: repo)
        #expect(await other.calls == ["create: backlog: put BACKLOG.md back"])
        #expect(await other.text == Self.text)
    }

    @Test func puttingBackNeverWritesOverAFileThatCameBack() async throws {
        let theirs = Self.text.replacingOccurrences(of: "Second", with: "Changed elsewhere")
        let provider = OneFile(theirs)
        var session = try gone()
        guard case .changed(let file) = try await BacklogWriter(provider).putBack(session, in: repo) else { Issue.record("written over"); return }
        #expect(await provider.text == theirs)
        // The edits go through the normal merge from there.
        let remote = BacklogDocument(parsing: file.text)
        #expect(session.conflicts(with: remote).isEmpty)
        #expect(session.rebase(onto: remote, sha: file.revision, keepTheirs: []).isEmpty)
        guard case .saved = try await BacklogWriter(provider).save(session, to: repo) else { Issue.record("not merged"); return }
        #expect(await provider.text == session.current.text)
        #expect(session.current.item("B-001")?.priority == .p1 && session.current.item("B-002")?.title == "Changed elsewhere")
    }

    @Test func aPutBackThatFailsLeavesTheBoardAsItWas() async throws {
        let session = try gone()
        await #expect(throws: RepoError.rateLimited) {
            try await BacklogWriter(OneFile(nil, refusing: .rateLimited)).putBack(session, in: repo)
        }
        #expect(session.fileIsGone && session.ops.count == 1)
    }

    // MARK: What each service answers

    /// Saves to a deleted file, puts it back, then puts it back once more while it is there.
    private func walk(_ provider: any RepositoryProvider, _ repo: RepoRef, answers refusal: RepoError) async throws {
        let session = try edited()
        await #expect(throws: refusal) {
            try await provider.writeFile(repo, path: "BACKLOG.md", text: session.current.text, revision: "r1", message: "m")
        }
        #expect(try await BacklogWriter(provider).save(session, to: repo).isGone)
        #expect(try await provider.readFile(repo, path: "BACKLOG.md") == nil)

        guard case .saved(let revision) = try await BacklogWriter(provider).putBack(try gone(), in: repo) else { Issue.record("not created"); return }
        let written = try await provider.readFile(repo, path: "BACKLOG.md")
        #expect(written?.text == session.current.text && written?.revision == revision)

        var other = EditSession(base: BacklogDocument(parsing: "## Ready\n"), sha: "r0")
        other.fileWentMissing()
        guard case .changed(let file) = try await BacklogWriter(provider).putBack(other, in: repo) else { Issue.record("written over"); return }
        #expect(file.text == session.current.text && file.revision == revision)
    }

    /// GitHub itself would create the file (201), so the adapter looks first and sends no write.
    @Test func gitHubNeverWritesToADeletedFile() async throws {
        var client = GitHubClient(token: "tok-gone")
        client.session = StubForge.session
        let gone = RepoRef(owner: "steff", name: "gone")
        try await walk(client, gone, answers: .conflict)
        // The two writes of the walk that go out are both "Put it back".
        #expect(StubForge.requests { $0.method == "PUT" && $0.path == "/repos/steff/gone/contents/BACKLOG.md" }.count == 2)
    }

    @Test func aDeletedSettingsFileIsStillWrittenAgain() async throws {
        var client = GitHubClient(token: "tok-gone-settings")
        client.session = StubForge.session
        let repo = RepoRef(owner: "steff", name: "tabletop-settings")
        let settings = SharedSettings(repos: ["steff/demo"])
        _ = try await settings.write(to: repo, with: client, revision: "r1", message: "m") {
            SharedSettings.following(settings.repos, since: [], on: $0)
        }
        #expect(StubForge.file(token: "tok-gone-settings", path: SharedSettings.path)?.text == settings.json)
    }

    @Test func gitLabSaysTheFileDoesNotExist() async throws {
        var client = GitLabClient(token: "tok-gone")
        client.session = StubLab.session
        try await walk(client, RepoRef(connection: .gitLabCom, namespace: ["steff"], name: "gone"),
                       answers: .http(400, "A file with this name doesn't exist"))
    }

    @Test func forgejoSaysNotFound() async throws {
        var client = ForgejoClient(token: "tok-gone")
        client.session = StubForgejo.session
        try await walk(client, RepoRef(connection: .codeberg, namespace: ["steff"], name: "gone"), answers: .notFound)
    }
}

private extension BacklogWriter.Outcome {
    var isGone: Bool { if case .gone = self { true } else { false } }
}

/// A repo with one file or none, that keeps to revisions as a service does and logs every call.
private actor OneFile: RepositoryProvider {
    nonisolated let connection = Connection.gitHub
    private(set) var text: String?
    private(set) var calls: [String] = []
    private var version = 1
    private let refusal: RepoError?

    init(_ text: String?, refusing refusal: RepoError? = nil) {
        self.text = text
        self.refusal = refusal
    }

    func listRepos() async throws -> [RepoRef] { [] }
    func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? { nil }
    func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? {
        calls.append("read")
        return text.map { RemoteFile(text: $0, revision: "r\(version)") }
    }
    func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
        calls.append(revision.map { "write over \($0)" } ?? "create: \(message)")
        if let refusal { throw refusal }
        guard revision == (self.text == nil ? nil : "r\(version)") else { throw RepoError.conflict }
        self.text = text
        version += 1
        return "r\(version)"
    }
}
