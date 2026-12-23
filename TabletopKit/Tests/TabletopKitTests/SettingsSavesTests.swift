import Foundation
import Testing
@testable import TabletopKit

/// A settings repo whose first read answers only when it is released, with the file as it was when asked for.
private actor HeldSettings: RepositoryProvider {
    nonisolated let connection = Connection.gitHub
    private var file = RemoteFile(text: #"{"repos": ["o/a"]}"#, revision: "rev-1")
    private var hold = true
    private var held: CheckedContinuation<Void, Never>?
    private var asked: CheckedContinuation<Void, Never>?

    func listRepos() async throws -> [RepoRef] { [] }
    func isPrivate(_ repo: RepoRef) async throws -> Bool { true }
    func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? { nil }
    func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? {
        let found = file
        if hold {
            hold = false
            await withCheckedContinuation { held = $0; asked?.resume(); asked = nil }
        }
        return found
    }
    func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
        file = RemoteFile(text: text, revision: "rev-2")
        return "rev-2"
    }

    func waitForRead() async {
        if held == nil { await withCheckedContinuation { asked = $0 } }
    }
    func release() { held?.resume() }
}

@Suite struct SettingsSavesTests {
    static let repo = RepoRef(owner: "stub", name: "shared")

    @Test func aReadFromBeforeASaveIsNotCurrentAndOneAfterItIs() async throws {
        var saves = SettingsSaves()
        let hub = HeldSettings()
        let early = saves.mark(Self.repo)
        let read = Task { try await hub.readFile(Self.repo, path: SharedSettings.path) }
        await hub.waitForRead()
        _ = try await SharedSettings(repos: ["o/a", "o/b"]).write(to: Self.repo, with: hub, revision: "rev-1", message: "m") {
            $0 ?? SharedSettings()
        }
        saves.finished(Self.repo)
        await hub.release()
        // It returns after the save, with the file from before it.
        #expect(try await read.value?.revision == "rev-1")
        #expect(!saves.isCurrent(early, of: Self.repo))

        let late = saves.mark(Self.repo)
        #expect(try await hub.readFile(Self.repo, path: SharedSettings.path)?.revision == "rev-2")
        #expect(saves.isCurrent(late, of: Self.repo))
    }

    @Test func aSaveToAnotherRepoLeavesAReadCurrent() {
        var saves = SettingsSaves()
        let mark = saves.mark(Self.repo)
        saves.finished(RepoRef(owner: "stub", name: "other"))
        #expect(saves.isCurrent(mark, of: Self.repo))
    }
}
