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
        saved.saved(sha: "r2")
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

    // MARK: A repo the token can no longer see (B-181)

    /// Every way the app can meet a missing file, in a repo the token cannot see.
    private func walkHidden(_ provider: any RepositoryProvider, _ repo: RepoRef) async throws {
        #expect(try await BacklogWriter(provider).save(try edited(), to: repo).isHidden)
        #expect(try await BacklogLoader(provider).reread(repo).isHidden)
        #expect(try await BacklogLoader(provider).repoIsHidden(repo))
        #expect(try await BacklogWriter(provider).putBack(try gone(), in: repo).isHidden)
    }

    @Test func gitHubTellsALostRepoFromALostFile() async throws {
        var client = GitHubClient(token: "tok-hidden")
        client.session = StubForge.session
        try await walkHidden(client, RepoRef(owner: "steff", name: "hidden"))
        #expect(try await BacklogLoader(client).reread(RepoRef(owner: "steff", name: "gone")).isGone)
        // Only "Put it back" writes, and it was refused: the save sent nothing.
        #expect(StubForge.requests { $0.method == "PUT" && $0.path.contains("/steff/hidden/") }.count == 1)
    }

    @Test func gitLabTellsALostRepoFromALostFile() async throws {
        var client = GitLabClient(token: "tok-hidden")
        client.session = StubLab.session
        try await walkHidden(client, RepoRef(connection: .gitLabCom, namespace: ["steff"], name: "hidden"))
        #expect(try await BacklogLoader(client).reread(RepoRef(connection: .gitLabCom, namespace: ["steff"], name: "gone")).isGone)
    }

    @Test func forgejoTellsALostRepoFromALostFile() async throws {
        var client = ForgejoClient(token: "tok-hidden")
        client.session = StubForgejo.session
        try await walkHidden(client, RepoRef(connection: .codeberg, namespace: ["steff"], name: "hidden"))
        #expect(try await BacklogLoader(client).reread(RepoRef(connection: .codeberg, namespace: ["steff"], name: "gone")).isGone)
    }

    @Test func aSaveThatWorksAsksNothingAboutTheRepo() async throws {
        let session = try edited()
        var hub = GitHubClient(token: "tok-quiet")
        hub.session = StubForge.session
        StubForge.seed(token: "tok-quiet", path: "BACKLOG.md", text: Self.text, revision: "r1")
        _ = try await BacklogWriter(hub).save(session, to: RepoRef(owner: "steff", name: "quiet"))
        #expect(StubForge.requests { $0.authorization == "Bearer tok-quiet" }.map { "\($0.method) \($0.path)" }
            == ["GET /repos/steff/quiet/contents/BACKLOG.md", "PUT /repos/steff/quiet/contents/BACKLOG.md"])

        var forge = ForgejoClient(token: "tok-quiet")
        forge.session = StubForgejo.session
        StubForgejo.seed(token: "tok-quiet", path: "BACKLOG.md", text: Self.text, revision: "r1")
        _ = try await BacklogWriter(forge).save(session, to: RepoRef(connection: .codeberg, namespace: ["steff"], name: "quiet"))
        #expect(StubForgejo.requests { $0.authorization == "token tok-quiet" }.map(\.method) == ["PUT"])

        var lab = GitLabClient(token: "tok-quiet")
        lab.session = StubLab.session
        StubLab.seed(token: "tok-quiet", project: "steff/quiet", path: "BACKLOG.md", text: Self.text, revision: "r1")
        _ = try await BacklogWriter(lab).save(session, to: RepoRef(connection: .gitLabCom, namespace: ["steff"], name: "quiet"))
        // The default branch, the write, and the read for its new revision.
        #expect(StubLab.requests { $0.authorization == "Bearer tok-quiet" }.map(\.method) == ["GET", "PUT", "GET"])
    }

    @Test(arguments: [RepoError.rateLimited, .unauthorized, .badResponse])
    func aRepoCheckThatFailsClaimsNeither(_ failure: RepoError) async throws {
        let provider = OneFile(nil, refusing: .notFound, repo: failure)
        await #expect(throws: failure) { try await BacklogWriter(provider).save(try edited(), to: repo) }
        await #expect(throws: failure) { try await BacklogLoader(provider).reread(repo) }
        await #expect(throws: failure) { try await BacklogWriter(provider).putBack(try gone(), in: repo) }
    }

    @Test func aHiddenRepoKeepsTheCopyAndItsEditsUntilTheFileIsBack() async throws {
        var session = try edited()
        let shown = session.current.text
        session.fileWentMissing(repoHidden: true)
        #expect(session.fileIsGone && session.repoIsHidden && !session.canSave && session.ops.count == 1 && session.current.text == shown)
        #expect(try await BacklogWriter(OneFile(nil)).save(session, to: repo).isHidden)
        // Seen again without the file: that is a lost file.
        session.fileWentMissing()
        #expect(session.fileIsGone && !session.repoIsHidden)
        session.fileWentMissing(repoHidden: true)
        session.fileIsBack()
        #expect(!session.fileIsGone && !session.repoIsHidden && session.canSave)
        var new = try edited(sha: nil)
        new.fileWentMissing(repoHidden: true)
        #expect(!new.repoIsHidden && new.canSave)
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
    var isHidden: Bool { if case .hidden = self { true } else { false } }
}

private extension BacklogLoader.Reread {
    var isGone: Bool { if case .gone = self { true } else { false } }
    var isHidden: Bool { if case .hidden = self { true } else { false } }
}

/// A repo with one file or none, that keeps to revisions as a service does and logs every call.
private actor OneFile: RepositoryProvider {
    nonisolated let connection = Connection.gitHub
    private(set) var text: String?
    private(set) var calls: [String] = []
    private var version = 1
    private let refusal: RepoError?
    private let repoFailure: RepoError?

    /// `repo` is what asking for the repo itself fails with.
    init(_ text: String?, refusing refusal: RepoError? = nil, repo repoFailure: RepoError? = nil) {
        self.repoFailure = repoFailure
        self.text = text
        self.refusal = refusal
    }

    func listRepos() async throws -> [RepoRef] { [] }
    func isPrivate(_ repo: RepoRef) async throws -> Bool {
        if let repoFailure { throw repoFailure }
        return true
    }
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
