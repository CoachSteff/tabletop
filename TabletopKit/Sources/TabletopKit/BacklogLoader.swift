import Foundation

/// A BACKLOG.md that is there but that Tabletop cannot edit. It is shown as such and never written to as a backlog.
public struct UnreadableBacklog: Equatable, Sendable {
    public enum Reason: Equatable, Sendable {
        /// No structure Tabletop knows: parsed as a backlog it would look empty, and the first new item would be
        /// written on top of it (B-068).
        case noStructure
        /// A `format_version` Tabletop does not know: an edit could break what it does not understand (B-120).
        case newerFormat
    }

    /// The file as it was read.
    public let text: String
    public let revision: String
    public let reason: Reason

    public init(text: String, revision: String) {
        self.text = text
        self.revision = revision
        reason = BacklogDocument(parsing: text).formatVersion == .unknown ? .newerFormat : .noStructure
    }

    /// The file with Tabletop's frontmatter above the text that is there now, and the six sections below it.
    /// Every original line stays, in its order. Refused for a newer format: that file is a backlog already.
    public func keepingText(project: String, date: String, format: BacklogFormat = BacklogFormat()) throws -> BacklogDocument {
        guard reason == .noStructure else { throw BacklogRuleError.newerFormat }
        let empty = BacklogDocument.empty(project: project, date: date, format: format)
        var kept = text.replacingOccurrences(of: "\r\n", with: "\n")
        if !kept.hasSuffix("\n") { kept += "\n" }
        let header = (["---"] + (empty.frontmatter ?? []) + ["---", ""]).joined(separator: "\n")
        let sections = SectionKind.allCases.map { "## \($0.rawValue)\n" }.joined(separator: "\n")
        var doc = BacklogDocument(parsing: header + "\n" + kept + "\n" + sections)
        doc.setMeta("next_id", String(doc.nextID))
        return doc
    }
}

/// A task folder in the Backlog.md format by MrLesk, found in a repo. Tabletop only reads it.
public struct UpstreamBoard: Equatable, Sendable {
    /// The folder that holds `tasks/`, from the root of the repo: `backlog`, `.backlog` or the configured one.
    public var directory: String
    /// The config that was found, from the root of the repo; nil when only the task files gave the format away.
    public var configPath: String?
    public var projectName: String?
    /// In the config's order.
    public var statuses: [String]
    /// What task IDs and file names start with, as the config writes it.
    public var taskPrefix: String
    /// The config names child projects: tasks also live in other folders or repos, which are not read.
    public var isWorkspace: Bool

    public static let defaultStatuses = ["To Do", "In Progress", "Done"]
    public static let defaultTaskPrefix = "task"

    public init(directory: String, configPath: String? = nil, projectName: String? = nil,
                statuses: [String] = Self.defaultStatuses, taskPrefix: String = Self.defaultTaskPrefix, isWorkspace: Bool = false) {
        self.directory = directory
        self.configPath = configPath
        self.projectName = projectName
        self.statuses = statuses
        self.taskPrefix = taskPrefix
        self.isWorkspace = isWorkspace
    }
}

/// A BACKLOG.md as read from a service: a backlog, or text that is not one Tabletop can edit.
public enum NativeBacklog: Equatable, Sendable {
    case readable(BacklogDocument)
    case unreadable(UnreadableBacklog)

    public init(_ file: RemoteFile) {
        let document = BacklogDocument(parsing: file.text)
        self = document.isRecognisable && document.formatVersion != .unknown ? .readable(document)
            : .unreadable(UnreadableBacklog(text: file.text, revision: file.revision))
    }
}

/// What a repo turned out to hold. A repo that could not be read, or not told apart, is an error instead.
public enum LoadedBacklog: Equatable, Sendable {
    /// A readable BACKLOG.md, and the other format when the repo holds that too.
    case native(BacklogDocument, revision: String, upstream: UpstreamBoard?)
    /// A BACKLOG.md Tabletop cannot edit, and the other format when the repo holds that too.
    case unreadable(UnreadableBacklog, upstream: UpstreamBoard?)
    /// No BACKLOG.md, but a board in the other format.
    case upstream(UpstreamBoard)
    /// Checked: neither format is there. Only then may Tabletop offer to create a backlog.
    case missing
}

/// There is no BACKLOG.md, and whether the other format is there could not be checked: the repo may well have a backlog.
public struct UndeterminedBacklog: Error {
    public var reason: any Error
}

/// Reads what a repo holds. It only ever reads: nothing here can write.
public struct BacklogLoader: Sendable {
    public static let path = "BACKLOG.md"

    let provider: any RepositoryProvider

    public init(_ provider: any RepositoryProvider) { self.provider = provider }

    /// BACKLOG.md first, then the other format. `opened` gets a readable BACKLOG.md at once, so its board does not
    /// wait for the second check, and opens when that check fails.
    public func load(_ repo: RepoRef, opened: @Sendable (BacklogDocument, String) async -> Void = { _, _ in }) async throws -> LoadedBacklog {
        guard let file = try await provider.readFile(repo, path: Self.path) else {
            do {
                return try await upstreamBoard(in: repo).map(LoadedBacklog.upstream) ?? .missing
            } catch {
                throw UndeterminedBacklog(reason: error)
            }
        }
        return await native(file, in: repo, opened: opened)
    }

    /// Looks for a BACKLOG.md in a repo that had none. Nil when there still is none, after that one request;
    /// one that is there now is loaded as `load` does. An error says nothing new about the repo (B-135).
    public func recheck(_ repo: RepoRef) async throws -> LoadedBacklog? {
        guard let file = try await provider.readFile(repo, path: Self.path) else { return nil }
        return await native(file, in: repo)
    }

    private func native(_ file: RemoteFile, in repo: RepoRef,
                        opened: @Sendable (BacklogDocument, String) async -> Void = { _, _ in }) async -> LoadedBacklog {
        switch NativeBacklog(file) {
        case .readable(let document):
            await opened(document, file.revision)
            return .native(document, revision: file.revision, upstream: try? await upstreamBoard(in: repo))
        case .unreadable(let backlog):
            return .unreadable(backlog, upstream: try? await upstreamBoard(in: repo))
        }
    }

    /// What became of a BACKLOG.md that was there before (B-181).
    public enum Reread: Sendable {
        case file(RemoteFile)
        /// The repo is there, the file is not.
        case gone
        /// The token cannot see the repo, so nothing is known about the file.
        case hidden
    }

    /// Reads a BACKLOG.md that was there before. Only when it is not found is the service asked for the repo too.
    /// An error says neither: the file or the repo could not be checked.
    public func reread(_ repo: RepoRef) async throws -> Reread {
        do {
            if let file = try await provider.readFile(repo, path: Self.path) { return .file(file) }
        } catch RepoError.notFound {
            // GitLab asks for the project before the file.
        }
        return try await repoIsHidden(repo) ? .hidden : .gone
    }

    /// Whether the token cannot see the repo: no access, or it was deleted. Services answer 404 for that as they do
    /// for a missing file, so only asking for the repo itself tells the two apart. Throws when the service does not say.
    public func repoIsHidden(_ repo: RepoRef) async throws -> Bool {
        do {
            _ = try await provider.isPrivate(repo)
        } catch RepoError.notFound {
            return true
        } catch is SettingsRepoError {
            // It answered for the repo without saying who sees it.
        }
        return false
    }

    // MARK: Backlog.md by MrLesk

    static let rootConfig = "backlog.config.yml"
    static let folderConfigs = ["config.yml", "config.yaml"]
    static let builtInFolders = ["backlog", ".backlog"]

    /// Finds a board the way upstream does (src/utils/backlog-directory.ts at 6225062): a root config with a project,
    /// then `backlog/` or `.backlog/` with a config, then one of them without. Upstream takes that last one on its name;
    /// here it needs task files, since a folder called `backlog` is often something else, our own archive included.
    /// The root is listed once, and further requests go only to what is in it.
    func upstreamBoard(in repo: RepoRef) async throws -> UpstreamBoard? {
        guard let root = try await provider.listDirectory(repo, path: "") else { return nil }
        let folders = Self.builtInFolders.filter { root.contains(DirectoryEntry(name: $0, kind: .directory)) }

        var rootConfig: UpstreamConfig?
        if root.contains(DirectoryEntry(name: Self.rootConfig, kind: .file)) {
            let config = UpstreamConfig(yaml: try await provider.readFile(repo, path: Self.rootConfig)?.text ?? "")
            if config.namesProject { rootConfig = config }
        }
        if let rootConfig, let directory = rootConfig.directory {
            return UpstreamBoard(directory: directory, configPath: Self.rootConfig, config: rootConfig)
        }
        if let rootConfig, folders.count < 2 {
            // A workspace may name its projects before its own folder exists.
            guard let directory = folders.first ?? (rootConfig.isWorkspace ? Self.builtInFolders[0] : nil) else { return nil }
            return UpstreamBoard(directory: directory, configPath: Self.rootConfig, config: rootConfig)
        }

        var listings: [(folder: String, entries: [DirectoryEntry])] = []
        for folder in folders {
            let entries = try await provider.listDirectory(repo, path: folder) ?? []
            if let name = Self.folderConfigs.first(where: { entries.contains(DirectoryEntry(name: $0, kind: .file)) }) {
                if let rootConfig { return UpstreamBoard(directory: folder, configPath: Self.rootConfig, config: rootConfig) }
                let path = "\(folder)/\(name)"
                return UpstreamBoard(directory: folder, configPath: path,
                                     config: UpstreamConfig(yaml: try await provider.readFile(repo, path: path)?.text ?? ""))
            }
            listings.append((folder, entries))
        }
        if let rootConfig { return UpstreamBoard(directory: folders[0], configPath: Self.rootConfig, config: rootConfig) }
        for (folder, entries) in listings where entries.contains(DirectoryEntry(name: "tasks", kind: .directory)) {
            let tasks = try await provider.listDirectory(repo, path: "\(folder)/tasks") ?? []
            if tasks.contains(where: { $0.kind == .file && Self.isTaskFile($0.name) }) { return UpstreamBoard(directory: folder) }
        }
        return nil
    }

    /// `task-12 - Title.md` or `task-3.1 - Title.md`. Without a config upstream knows only the default prefix.
    static func isTaskFile(_ name: String) -> Bool {
        name.range(of: #"^task-[0-9]+(\.[0-9]+)*([ -].*)?\.md$"#, options: [.regularExpression, .caseInsensitive]) != nil
    }
}
