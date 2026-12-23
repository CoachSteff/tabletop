import Foundation
import Observation

/// A task file, named by its path from the root of the repo.
public struct UpstreamTaskFile: Hashable, Sendable, Identifiable {
    public var path: String
    public var name: String { path.split(separator: "/").last.map(String.init) ?? path }
    public var id: String { path }
}

/// What a task file turned out to hold.
public enum UpstreamEntry: Equatable, Sendable {
    case task(UpstreamTask)
    /// Upstream leaves such a file out of its lists without a word; Tabletop names it.
    case unreadable
}

/// The tasks under one heading of the board, newest first.
public struct UpstreamSection: Equatable, Sendable, Identifiable {
    public struct Row: Equatable, Sendable, Identifiable {
        public var file: UpstreamTaskFile
        public var task: UpstreamTask
        /// The file, since two files can claim one task ID.
        public var id: String { file.id }
    }
    /// In the config's spelling, or as stored when the config does not list it. Empty for tasks without a status.
    public var status: String
    /// The last status of the config: upstream takes that one as finished.
    public var isFinished: Bool
    public var rows: [Row]
    public var id: String { status }
}

extension UpstreamBoard {
    public var tasksPath: String { directory + "/tasks" }

    /// A section per status of the config, in its order, also when empty. A status the config does not list follows
    /// after those, and tasks without one come last. Case and spaces around a status make no difference, as in
    /// upstream's `createStatusResolver`.
    public func sections(_ rows: [UpstreamSection.Row]) -> [UpstreamSection] {
        func normal(_ status: String) -> String { status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        let names = Dictionary(statuses.map { (normal($0), $0) }, uniquingKeysWith: { $1 })
        let groups = Dictionary(grouping: rows) { row in
            let key = normal(row.task.status)
            return key.isEmpty ? "" : names[key] ?? row.task.status
        }
        var listed: [String] = []
        for status in statuses where !listed.contains(status) { listed.append(status) }
        let others = groups.keys.filter { !$0.isEmpty && !listed.contains($0) }.sorted()
        return (listed + others + (groups[""] == nil ? [] : [""])).map {
            UpstreamSection(status: $0, isFinished: $0 == statuses.last, rows: groups[$0] ?? [])
        }
    }
}

/// Reads the tasks of a board. It only ever reads.
struct UpstreamReader: Sendable {
    let provider: any RepositoryProvider
    let repo: RepoRef

    /// The board with its config as it is now. A config that is gone changes nothing.
    func current(_ board: UpstreamBoard) async throws -> UpstreamBoard {
        guard let path = board.configPath, let file = try await provider.readFile(repo, path: path) else { return board }
        return UpstreamBoard(directory: board.directory, configPath: path, config: UpstreamConfig(yaml: file.text))
    }

    /// `tasks/<prefix>-….md`, the highest number first; upstream looks at no other files there. A folder that is not there has none.
    func files(of board: UpstreamBoard) async throws -> [UpstreamTaskFile] {
        let prefix = board.taskPrefix.lowercased() + "-"
        let names = (try await provider.listDirectory(repo, path: board.tasksPath) ?? [])
            .filter { $0.kind == .file && $0.name.lowercased().hasPrefix(prefix) && $0.name.hasSuffix(".md") }
            .map { (name: $0.name, number: $0.name.dropFirst(prefix.count).prefix { $0.isASCII && ($0.isNumber || $0 == ".") }) }
        return names.sorted { a, b in
            switch a.number.compare(b.number, options: .numeric) {
            case .orderedDescending: true
            case .orderedAscending: false
            case .orderedSame: a.name < b.name
            }
        }.map { UpstreamTaskFile(path: board.tasksPath + "/" + $0.name) }
    }

    func read(_ file: UpstreamTaskFile) async throws -> UpstreamEntry {
        guard let content = try await provider.readFile(repo, path: file.path) else { throw RepoError.notFound }
        return UpstreamTask(file: content.text).map(UpstreamEntry.task) ?? .unreadable
    }
}

/// The tasks of one board as far as they were read, kept while the app is open. Nothing is read before `load`,
/// which the open board calls each time `request` changes and cancels when it goes.
@MainActor @Observable
public final class UpstreamTaskStore {
    /// How many tasks are read at first, and how many more each time.
    nonisolated public static let step = 100
    /// How many files are read at most without a press, looking for an unfinished task (SPEC.md has the sum).
    nonisolated public static let readOnCap = 500

    /// Why tasks are missing: some of them failed, or without a count the list itself did.
    public struct Failure {
        public var error: any Error
        public var count: Int?
    }

    /// The board as detection found it.
    public let found: UpstreamBoard
    /// The same, with the config of the last reload.
    public private(set) var board: UpstreamBoard
    /// Every task file, newest first; nil until the folder was listed.
    public private(set) var files: [UpstreamTaskFile]?
    public private(set) var isLoading = false
    public private(set) var failure: Failure?
    public private(set) var request = 0

    private var entries: [String: UpstreamEntry] = [:]
    private var wanted = step
    /// Read since the folder was last listed; the others are read again.
    private var current: Set<String> = []
    private var isListed = false
    private var run = 0

    public init(_ board: UpstreamBoard) {
        found = board
        self.board = board
    }

    /// How many files were read, the unreadable ones included.
    public var readCount: Int { entries.count }
    /// How many tasks a search looks through: the files that were read and hold a task.
    public var searchableCount: Int { entries.values.count { $0 != .unreadable } }
    /// Whether files are still unread, the ones that failed included: every count is then one so far.
    public var hasUnread: Bool { readCount < files?.count ?? 0 }
    public var hasMore: Bool { files.map { $0.count > wanted } ?? false }

    public var sections: [UpstreamSection] {
        board.sections((files ?? []).compactMap { file in
            if case .task(let task)? = entries[file.id] { .init(file: file, task: task) } else { nil }
        })
    }

    public var unreadable: [UpstreamTaskFile] { (files ?? []).filter { entries[$0.id] == .unreadable } }

    public func showMore() {
        wanted += Self.step
        request += 1
    }

    /// Reads what failed.
    public func retry() { request += 1 }

    /// Reads the config, the folder and the tasks again. What is there stays until its newer version comes.
    public func reload() {
        isListed = false
        request += 1
    }

    /// Reads what is wanted and not there yet, through a limit shared with the app's other loads. While all of it is
    /// finished it reads on, a step at a time up to `readOnCap`. Cancelling it keeps what was read; the next call goes
    /// on from there.
    public func load(_ repo: RepoRef, from provider: @autoclosure () throws -> any RepositoryProvider, through limit: SharedLimit) async {
        run += 1
        let run = run
        isLoading = true
        failure = nil
        defer { if run == self.run { isLoading = false } }

        let reader: UpstreamReader
        do {
            reader = UpstreamReader(provider: try provider(), repo: repo)
            if !isListed {
                let board = files == nil ? board : try await reader.current(board)
                let files = try await reader.files(of: board)
                guard isActive(run) else { return }
                self.board = board
                self.files = files
                let names = Set(files.map(\.id))
                entries = entries.filter { names.contains($0.key) }
                // New files push the older ones down: what was on the board is read again all the same.
                if let last = files.lastIndex(where: { entries[$0.id] != nil }) { wanted = max(wanted, last + 1) }
                current = []
                isListed = true
            }
        } catch {
            if isActive(run) { failure = Failure(error: error) }
            return
        }

        var asked: Set<String> = []
        while true {
            // What failed in an earlier step waits for a retry.
            let batch = missing.filter { !asked.contains($0.id) }
            asked.formUnion(batch.map(\.id))
            await limit.forEach(batch) { file in
                guard await self.goesOn(run) else { return }
                let result: Result<UpstreamEntry, any Error>
                do { result = .success(try await reader.read(file)) } catch { result = .failure(error) }
                await self.take(result, of: file, run)
            }
            // Nothing unfinished yet: read on by itself, unless none of these came through.
            guard goesOn(run), hasMore, wanted < Self.readOnCap, !hasUnfinished,
                  batch.isEmpty || batch.contains(where: { current.contains($0.id) }) else { break }
            wanted = min(wanted + Self.step, Self.readOnCap)
        }
        if isActive(run), failure != nil { failure?.count = missing.count }
    }

    /// The wanted files that were not read since the folder was last listed.
    private var missing: [UpstreamTaskFile] { (files ?? []).prefix(wanted).filter { !current.contains($0.id) } }

    private var hasUnfinished: Bool { sections.contains { !$0.isFinished && !$0.rows.isEmpty } }

    private func isActive(_ run: Int) -> Bool { run == self.run && !Task.isCancelled }

    /// After a refusal that holds for every file, asking for the rest would only make it worse.
    private func goesOn(_ run: Int) -> Bool {
        guard isActive(run) else { return false }
        switch failure?.error as? RepoError {
        case .rateLimited, .unauthorized, .noToken: return false
        default: return true
        }
    }

    private func take(_ result: Result<UpstreamEntry, any Error>, of file: UpstreamTaskFile, _ run: Int) {
        guard isActive(run) else { return }
        switch result {
        case .success(let entry):
            entries[file.id] = entry
            current.insert(file.id)
        case .failure(let error):
            // A refusal for every file counts for more than one file's trouble.
            if failure == nil || goesOn(run) { failure = Failure(error: error, count: (failure?.count ?? 0) + 1) }
        }
    }
}
