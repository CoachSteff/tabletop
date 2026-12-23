import Testing
@testable import TabletopKit

/// A repo without a BACKLOG.md is looked at again on a refresh (B-135).
@Suite struct RecheckTests {
    static let board = ["backlog/config.yml": "project_name: \"Demo\"\n", "backlog/tasks/task-1 - One.md": "---\nid: TASK-1\n---\n"]
    let repo = RepoRef(owner: "steff", name: "demo")

    @Test func foundIsLoadedInFull() async throws {
        let provider = MemoryProvider(files: ["BACKLOG.md": UnreadableBacklogTests.backlog])
        let found = try await BacklogLoader(provider).recheck(repo)
        #expect(found == .native(BacklogDocument(parsing: UnreadableBacklogTests.backlog), revision: "r-BACKLOG.md", upstream: nil))
        // The file is read once, and nothing is written.
        #expect(provider.log.all == ["read BACKLOG.md", "list "])
    }

    @Test func foundBesideABoardKeepsThatBoard() async throws {
        let files = Self.board.merging(["BACKLOG.md": UnreadableBacklogTests.backlog]) { a, _ in a }
        guard case .native(_, _, let upstream) = try await BacklogLoader(MemoryProvider(files: files)).recheck(repo) else {
            Issue.record("BACKLOG.md was not found")
            return
        }
        #expect(upstream?.directory == "backlog")
    }

    @Test func foundButUnreadableSaysSo() async throws {
        let found = try await BacklogLoader(MemoryProvider(files: ["BACKLOG.md": "Just notes.\n"])).recheck(repo)
        #expect(found == .unreadable(UnreadableBacklog(text: "Just notes.\n", revision: "r-BACKLOG.md"), upstream: nil))
    }

    @Test(arguments: [[:], board])
    func stillMissingTakesOneRequest(_ files: [String: String]) async throws {
        let provider = MemoryProvider(files: files)
        #expect(try await BacklogLoader(provider).recheck(repo) == nil)
        #expect(provider.log.all == ["read BACKLOG.md"])
    }

    @Test func aFailedCheckIsNoAnswer() async {
        await #expect(throws: RepoError.noToken) {
            try await BacklogLoader(UnreadableRepo()).recheck(repo)
        }
    }
}

private struct UnreadableRepo: RepositoryProvider {
    let connection = Connection.gitHub
    func listRepos() async throws -> [RepoRef] { [] }
    func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? { throw RepoError.noToken }
    func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? { [] }
    func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String { "" }
}
