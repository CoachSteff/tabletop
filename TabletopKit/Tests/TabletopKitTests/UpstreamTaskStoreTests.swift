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

    // MARK: Reading on to an unfinished task (B-132)

    /// A board where only the tasks named are unfinished.
    static func finished(_ count: Int, except open: Set<Int> = []) -> Files {
        Files(Dictionary(uniqueKeysWithValues: (1...count).map { (path($0), text($0, open.contains($0) ? "To Do" : "Done")) }).merging(["backlog/config.yml": "project_name: X\n"]) { a, _ in a })
    }
    var unfinished: [String] { store.sections.filter { !$0.isFinished }.flatMap { $0.rows.map(\.task.id) } }

    @Test func readsOnToTheStepWithAnUnfinishedTask() async {
        // 300 files, the newest 200 finished: the third step holds the first unfinished task.
        let files = Self.finished(296, except: [96, 40, 3])
        await load(files)
        #expect(unfinished == ["TASK-96", "TASK-40", "TASK-3"] && store.readCount == 296 && !store.hasUnread && !store.isLoading)
        #expect(await files.most <= 6)
        // It stops after the step that holds one, though the board goes on.
        let more = UpstreamTaskStore(UpstreamBoard(directory: "backlog", configPath: "backlog/config.yml"))
        let long = Self.finished(450, except: [240, 20])
        await more.load(Self.repo, from: long, through: limit)
        #expect(more.readCount == 300 && more.hasMore && more.hasUnread)
        // Show more is one step again.
        more.showMore()
        await more.load(Self.repo, from: long, through: limit)
        #expect(more.readCount == 400)
    }

    /// The sum in SPEC.md: the folder, and 100 files for every step up to the first unfinished task, at most 500.
    @Test(arguments: [(40, 1, 40), (100, 0, 100), (294, 294, 100), (294, 195, 100), (294, 194, 200), (294, 1, 294), (294, 0, 294),
                      (500, 0, 500), (800, 301, 500), (800, 300, 500), (800, 0, 500)])
    func anOpeningAsksNoMoreThanTheSum(_ count: Int, _ open: Int, _ reads: Int) async {
        let files = Self.finished(count, except: [open])
        await load(files)
        #expect(await files.reads.count == reads)
        #expect(await files.listings == 1)
        #expect(store.readCount == reads && store.hasUnread == (reads < count) && store.hasMore == (reads < count))
        // Opening the board again asks for nothing.
        await load(files)
        #expect(await files.reads.count == reads)
        // A reload reads the config, the folder and the same files.
        store.reload()
        await load(files)
        #expect(await files.reads.count == 2 * reads + 1)
        #expect(await files.listings == 2)
    }

    @Test func pastTheCapOnlyShowMoreReads() async {
        let files = Self.finished(800, except: [5])
        await load(files)
        #expect(store.readCount == UpstreamTaskStore.readOnCap && unfinished.isEmpty && store.hasMore)
        store.showMore()
        await load(files)
        #expect(store.readCount == 600)
    }

    @Test(arguments: [RepoError.rateLimited, .unauthorized, .noToken])
    func aRefusalStopsReadingOn(_ error: RepoError) async {
        let files = Self.finished(400, except: [1])
        await files.refuse(error, (1...300).map(Self.path))
        await load(files)
        #expect(store.readCount == 100 && store.failure?.error as? RepoError == error && store.failure?.count == 100)
        #expect(await files.reads.count <= 100 + 6)
        // Try again goes on from there, to the end.
        await files.refuse(nil, (1...300).map(Self.path))
        store.retry()
        await load(files)
        #expect(store.readCount == 400 && unfinished == ["TASK-1"] && store.failure == nil)
    }

    @Test func aFileThatFailsDoesNotStopReadingOnButAWholeStepDoes() async {
        let files = Self.finished(400, except: [1])
        await files.refuse(.http(502, ""), [Self.path(350)] + (1...300).map(Self.path))
        await load(files)
        #expect(store.readCount == 99 && store.failure?.count == 101)
        #expect(await files.reads.count == 200)
        await files.refuse(nil, (1...300).map(Self.path))
        store.retry()
        await load(files)
        #expect(store.readCount == 399 && unfinished == ["TASK-1"] && store.failure?.count == 1 && store.hasUnread && !store.hasMore)
    }

    @Test func leavingWhileReadingOnAndComingBack() async {
        let files = Self.finished(400, except: [120])
        let visit = Task { await load(files) }
        while await files.reads.count < 130 { await Task.yield() }
        await files.hold()
        visit.cancel()
        await files.letGo()
        await visit.value
        let (read, asked) = (store.readCount, await files.reads.count)
        #expect(read >= 100 && read < 200 && asked < 200 && unfinished.isEmpty && store.failure == nil && !store.isLoading)
        await load(files)
        #expect(store.readCount == 300 && unfinished == ["TASK-120"])
        // Nothing that was in is read twice.
        #expect(await files.reads.count == asked + 300 - read)
        #expect(await files.listings == 1)
    }

    @Test func aReloadKeepsWhatReadingOnFound() async {
        let files = Self.finished(400, except: [101])
        await load(files)
        #expect(store.readCount == 300 && unfinished == ["TASK-101"])
        // New files push the found task past the third step; it is read again, not left behind.
        for n in 401...403 { await files.set(Self.path(n), Self.text(n, "Done")) }
        await files.set(Self.path(101), Self.text(101, "In Progress"))
        store.reload()
        await load(files)
        #expect(store.readCount == 303 && unfinished == ["TASK-101"])
        #expect(store.sections.first { $0.status == "In Progress" }?.rows.map(\.task.id) == ["TASK-101"])
        // Finished meanwhile: the reload reads on to the end.
        await files.set(Self.path(101), Self.text(101, "Done"))
        store.reload()
        await load(files)
        #expect(store.readCount == 403 && unfinished.isEmpty && !store.hasUnread)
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
