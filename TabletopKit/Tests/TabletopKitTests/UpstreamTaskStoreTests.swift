import Foundation
import Testing
@testable import TabletopKit

/// Opening a Backlog.md (MrLesk) board: what is asked of the service, when, and what is left when that fails (B-099).
@MainActor @Suite struct UpstreamTaskStoreTests {
    /// Files in memory that counts what is running at once and can refuse, or hold every read until it is let go.
    actor Files: RepositoryProvider {
        nonisolated let connection = Connection.gitHub
        var files: [String: String]
        var errors: [String: RepoError] = [:]
        var reads: [String] = [], listings = 0, running = 0, most = 0
        private var holding = false
        private var held: [CheckedContinuation<Void, Never>] = []

        init(_ files: [String: String]) { self.files = files }

        func set(_ path: String, _ text: String?) { files[path] = text }
        func refuse(_ error: RepoError?, _ paths: [String]) { for path in paths { errors[path] = error } }
        func hold() { holding = true }
        func letGo() { holding = false; held.forEach { $0.resume() }; held = [] }

        func listRepos() async throws -> [RepoRef] { [] }
        func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? {
            reads.append(path)
            running += 1
            most = max(most, running)
            defer { running -= 1 }
            if holding { await withCheckedContinuation { held.append($0) } } else { await Task.yield() }
            if let error = errors[path] { throw error }
            return files[path].map { RemoteFile(text: $0, revision: "r") }
        }
        func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? {
            listings += 1
            if let error = errors[path] { throw error }
            let names = files.keys.filter { $0.hasPrefix(path + "/") }.map { DirectoryEntry(name: String($0.dropFirst(path.count + 1)), kind: .file) }
            return names.isEmpty ? nil : names
        }
        func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String { throw RepoError.conflict }
    }

    static let repo = RepoRef(owner: "steff", name: "demo")
    static func path(_ n: Int) -> String { "backlog/tasks/task-\(n) - Task.md" }
    static func text(_ n: Int, _ status: String = "To Do") -> String { "---\nid: TASK-\(n)\ntitle: Task \(n)\nstatus: \(status)\n---\n" }
    static func board(_ count: Int) -> Files {
        Files(Dictionary(uniqueKeysWithValues: (1...count).map { (path($0), text($0)) }).merging(["backlog/config.yml": "project_name: X\n"]) { a, _ in a })
    }
    let store = UpstreamTaskStore(UpstreamBoard(directory: "backlog", configPath: "backlog/config.yml"))
    let limit = SharedLimit(6)

    func load(_ files: Files) async { await store.load(Self.repo, from: files, through: limit) }
    var ids: [String] { store.sections.flatMap { $0.rows.map(\.task.id) } }

    @Test func theNewestHundredFirstThenMore() async {
        let files = Self.board(294)
        #expect(await files.reads.isEmpty)
        await load(files)
        #expect(store.files?.count == 294 && store.readCount == 100 && store.hasMore && store.failure == nil && !store.isLoading)
        #expect(ids == (195...294).reversed().map { "TASK-\($0)" })
        #expect(await files.most <= 6)
        let before = store.request
        store.showMore()
        #expect(store.request != before)
        await load(files)
        #expect(store.readCount == 200 && ids.last == "TASK-95")
        store.showMore()
        await load(files)
        #expect(store.readCount == 294 && !store.hasMore)
        // Every file once, the folder once, and nothing more when the board opens again.
        await load(files)
        #expect(await files.reads.count == 294)
        #expect(await files.listings == 1)
    }

    // MARK: Search (B-117)

    func found(_ query: String) -> [String] { BacklogSearch.results(in: store.sections, query: query).flatMap { $0.rows.map(\.task.id) } }

    @Test func searchFindsByIDAndTitle() async {
        let files = Self.board(12)
        await files.set(Self.path(5), "---\nid: TASK-5\ntitle: Écrire le résumé\nstatus: Done\n---\n")
        await files.set(Self.path(7), "---\nid: TASK-7\ntitle: A RESUME for the café\nstatus: To Do\n---\n")
        await load(files)
        #expect(found("task-12") == ["TASK-12"] && found("  Task-5\t") == ["TASK-5"])
        #expect(found("ecrire") == ["TASK-5"] && found("CAFE") == ["TASK-7"])
        // Board order, the finished section included, which starts closed on screen.
        let results = BacklogSearch.results(in: store.sections, query: " résumé ")
        #expect(results.map(\.status) == ["To Do", "Done"] && results.map(\.rows.count) == [1, 1] && results.last?.isFinished == true)
        #expect(found("résumé") == ["TASK-7", "TASK-5"] && found("TASK-1") == ["TASK-12", "TASK-11", "TASK-10", "TASK-1"])
        #expect(found("zzz").isEmpty)
        // Without a query the board is as it was, empty sections included.
        #expect(store.sections.contains { $0.rows.isEmpty })
        #expect(BacklogSearch.results(in: store.sections, query: "") == store.sections)
        #expect(BacklogSearch.results(in: store.sections, query: "  ") == store.sections)
    }

    @Test func searchSeesOnlyWhatIsLoaded() async {
        let files = Self.board(150)
        await files.set(Self.path(149), "no task")
        await load(files)
        let (reads, request) = (await files.reads.count, store.request)
        #expect(found("TASK-3").isEmpty && found("TASK-150") == ["TASK-150"])
        // The file that holds no task was read, but cannot be searched.
        #expect(store.readCount == 100 && store.searchableCount == 99)
        #expect(await files.reads.count == reads && store.request == request)
        store.showMore()
        await load(files)
        #expect(found("TASK-3") == (30...39).reversed().map { "TASK-\($0)" } + ["TASK-3"])
        #expect(store.readCount == 150 && store.searchableCount == 149)
    }

    @Test func leavingStopsTheReadingAndComingBackGoesOn() async {
        let files = Self.board(40)
        await files.hold()
        let visit = Task { await load(files) }
        while await files.reads.count < 6 { await Task.yield() }
        visit.cancel()
        await files.letGo()
        await visit.value
        #expect(await files.reads.count == 6)
        #expect(store.readCount == 0 && store.failure == nil && !store.isLoading)
        await load(files)
        #expect(store.readCount == 40)
        #expect(await files.listings == 1)
    }

    @Test func aFailedReadLeavesTheRest() async {
        let files = Self.board(10)
        await files.refuse(.http(502, "Bad gateway"), [Self.path(3), Self.path(7)])
        await load(files)
        #expect(store.readCount == 8 && store.failure?.count == 2 && store.unreadable.isEmpty)
        await files.refuse(nil, [Self.path(3), Self.path(7)])
        store.retry()
        await load(files)
        #expect(store.readCount == 10 && store.failure == nil)
        #expect(await files.reads.count == 12)
    }

    @Test func aRateLimitStopsTheOthers() async {
        let files = Self.board(100)
        await files.refuse(.rateLimited, (1...90).map(Self.path))
        await load(files)
        #expect(store.readCount == 10 && store.failure?.count == 90 && store.failure?.error as? RepoError == .rateLimited)
        #expect(await files.reads.count <= 10 + 6)
    }

    @Test func aListThatFailsIsNoEmptyBoard() async {
        let files = Self.board(3)
        await files.refuse(.rateLimited, ["backlog/tasks"])
        await load(files)
        #expect(store.files == nil && store.failure != nil && store.failure?.count == nil)
        await files.refuse(nil, ["backlog/tasks"])
        store.retry()
        await load(files)
        #expect(store.readCount == 3)
        // No folder at all is an empty board.
        let empty = UpstreamTaskStore(UpstreamBoard(directory: "elsewhere"))
        await empty.load(Self.repo, from: files, through: limit)
        #expect(empty.files == [] && empty.failure == nil)
    }

    @Test func aReloadReadsConfigFolderAndTasksAgain() async {
        let files = Self.board(3)
        await load(files)
        await files.set(Self.path(3), Self.text(3, "Busy"))
        await files.set(Self.path(2), nil)
        await files.set(Self.path(4), Self.text(4))
        await files.set("backlog/config.yml", "statuses: [Busy, To Do]\n")
        await files.refuse(.http(500, ""), [Self.path(1)])
        store.reload()
        await load(files)
        // The task that failed keeps the version it had.
        #expect(store.sections.map(\.status) == ["Busy", "To Do"] && ids == ["TASK-3", "TASK-4", "TASK-1"])
        #expect(store.failure?.count == 1)
    }

    @Test func aFileThatIsNoTaskIsNamed() async {
        let files = Self.board(2)
        await files.set(Self.path(1), "---\ntitle: a: b\n---\n")
        await files.refuse(.badResponse, [Self.path(2)])
        await load(files)
        // An answer that broke off is no broken file: it may come through the next time.
        #expect(store.unreadable.map(\.name) == ["task-1 - Task.md"] && store.failure?.count == 1 && store.readCount == 1)
    }

    @Test func whichFilesAndInWhichOrder() async throws {
        let names = ["back-9 - a.md", "back-010 - b.md", "back-5 - c.md", "back-5.10 - d.md", "back-5.9 - e.md", "BACK-11 - f.md", "back-12.md", "back-x - g.md",
                     "readme.md", "task-3 - h.md", "back-13 - i.txt", "backlog.md"]
        let files = Files(Dictionary(uniqueKeysWithValues: names.map { ("b/tasks/" + $0, "") }))
        let found = try await UpstreamReader(provider: files, repo: Self.repo).files(of: UpstreamBoard(directory: "b", taskPrefix: "BACK"))
        #expect(found.map(\.name) == ["back-12.md", "BACK-11 - f.md", "back-010 - b.md", "back-9 - a.md", "back-5.10 - d.md", "back-5.9 - e.md", "back-5 - c.md", "back-x - g.md"])
    }

    // MARK: Nothing is written

    /// The fixture repo's own files, by path.
    static func fixtureFiles() throws -> [String: String] {
        let root = UpstreamTaskTests.repo.path
        let paths = try #require(FileManager.default.enumerator(atPath: root)).compactMap { $0 as? String }.filter { $0.hasSuffix(".md") || $0.hasSuffix(".yml") }
        return Dictionary(uniqueKeysWithValues: try paths.map { ($0, try String(contentsOfFile: root + "/" + $0, encoding: .utf8)) })
    }

    /// Finds the board, opens it, shows more, reads the details of a task and reloads.
    func walk(_ provider: any RepositoryProvider, _ repo: RepoRef) async throws -> UpstreamTaskStore {
        guard case .upstream(let board) = try await BacklogLoader(provider).load(repo) else { throw RepoError.badResponse }
        let store = UpstreamTaskStore(board)
        for step in [{ }, { store.showMore() }, { store.reload() }] {
            step()
            await store.load(repo, from: provider, through: limit)
        }
        return store
    }

    @Test(arguments: BacklogFormatTests.Service.allCases)
    func everyRequestIsAGet(_ service: BacklogFormatTests.Service) async throws {
        var files = try Self.fixtureFiles()
        for n in 100..<210 { files["backlog/tasks/back-\(n) - Filler #\(n)?.md"] = Self.text(n) }
        let token = "tok-\(UUID().uuidString)"
        StubRepo.seed(token, files, .none)
        let (provider, repo) = StubRepo.provider(service, token)
        let store = try await walk(provider, repo)
        #expect(store.failure == nil && store.files?.count == 117 && store.readCount == 117 && store.unreadable.count == 2)
        #expect(store.sections.map(\.status) == ["To Do", "Needs review", "Building", "Shipped", "Parked", ""])
        let task = store.sections.flatMap(\.rows).first { $0.task.id == "BACK-001" }
        #expect(task?.file.path == "backlog/tasks/back-001 - Zero-padded.md" && task?.task.acceptanceCriteria.count == 3)
        let requests = StubRepo.requests(token)
        #expect(requests.count > 2 * 117 && requests.allSatisfy { $0.method == "GET" }, "\(service): \(Set(requests.map(\.method)))")
    }

    /// Serves a folder on disk, and would write to it.
    struct Disk: RepositoryProvider {
        let connection = Connection.gitHub
        let root: URL
        func listRepos() async throws -> [RepoRef] { [] }
        func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? {
            (try? String(contentsOf: root.appending(path: path), encoding: .utf8)).map { RemoteFile(text: $0, revision: "r") }
        }
        func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? {
            guard let found = try? FileManager.default.contentsOfDirectory(at: root.appending(path: path), includingPropertiesForKeys: [.isDirectoryKey]) else { return nil }
            return try found.map { DirectoryEntry(name: $0.lastPathComponent, kind: try $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true ? .directory : .file) }
        }
        func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
            try text.write(to: root.appending(path: path), atomically: true, encoding: .utf8)
            return "r"
        }
    }

    @Test func aGitRepoStaysAsItIs() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "b-099-\(UUID().uuidString)")
        try FileManager.default.copyItem(at: UpstreamTaskTests.repo, to: root)
        defer { try? FileManager.default.removeItem(at: root) }
        @discardableResult func git(_ arguments: String...) throws -> String {
            let process = Process(), pipe = Pipe()
            process.executableURL = URL(filePath: "/usr/bin/git")
            process.arguments = ["-C", root.path, "-c", "user.name=Test", "-c", "user.email=test@example.org", "-c", "commit.gpgsign=false", "-c", "core.hooksPath=/dev/null"] + arguments
            process.standardOutput = pipe
            try process.run()
            let output = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            #expect(process.terminationStatus == 0, "git \(arguments)")
            return String(decoding: output, as: UTF8.self)
        }
        func state() throws -> [String] { [try git("rev-parse", "HEAD"), try git("rev-parse", "HEAD^{tree}"), try git("status", "--porcelain")] }
        try git("init", "-q")
        try git("add", "-A")
        try git("commit", "-qm", "board")
        let before = try state()
        #expect(before[2].isEmpty && before[1].count == 41)

        let store = try await walk(Disk(root: root), Self.repo)
        #expect(store.readCount == 7 && store.failure == nil)
        #expect(try state() == before)
    }
}
