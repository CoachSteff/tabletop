import Foundation
import Testing
@testable import TabletopKit

/// One repo, `steff/demo`, served the way GitHub, Forgejo and GitLab each do, from files per token. GitLab pages by two.
/// Every request is recorded with its method, so a test can show that nothing but GET went out (B-098).
final class StubRepo: URLProtocol, @unchecked Sendable {
    enum Fault: Sendable {
        case none, listingBreaks, listingRateLimited
        /// GitHub says `truncated`, Forgejo counts more than it lists, GitLab breaks on its second page.
        case listingIsPartial
        /// Only the listing of a folder fails, not that of the root.
        case folderListingBreaks
        case noCommits
    }
    struct Seen: Sendable { let method: String; let path: String; let url: String }
    nonisolated(unsafe) private static var repos: [String: (files: [String: String], fault: Fault)] = [:]
    nonisolated(unsafe) private static var seen: [String: [Seen]] = [:]
    private static let lock = NSLock()

    static func seed(_ token: String, _ files: [String: String], _ fault: Fault) { lock.withLock { repos[token] = (files, fault) } }
    static func requests(_ token: String) -> [Seen] { lock.withLock { seen[token] ?? [] } }
    static var session: URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubRepo.self]
        return URLSession(configuration: config)
    }

    /// The service's own adapter, answered by this stub, and the repo as that service names it.
    static func provider(_ service: BacklogFormatTests.Service, _ token: String) -> (any RepositoryProvider, RepoRef) {
        let provider: any RepositoryProvider
        switch service {
        case .github: var c = GitHubClient(token: token); c.session = session; provider = c
        case .forgejo: var c = ForgejoClient(token: token); c.session = session; provider = c
        case .gitlab: var c = GitLabClient(token: token); c.session = session; provider = c
        }
        return (provider, RepoRef(connection: provider.connection, namespace: ["steff"], name: "demo"))
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let url = request.url!, parts = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        let token = String((request.value(forHTTPHeaderField: "Authorization") ?? "").split(separator: " ").last ?? "")
        let (files, fault) = Self.lock.withLock {
            Self.seen[token, default: []].append(Seen(method: request.httpMethod ?? "GET", path: parts.path + (parts.query.map { "?\($0)" } ?? ""),
                                                 url: url.absoluteString))
            return Self.repos[token] ?? ([:], .none)
        }
        func answer(_ status: Int, _ body: Any, _ headers: [String: String] = [:]) {
            client?.urlProtocol(self, didReceive: HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: headers)!,
                                cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: try! JSONSerialization.data(withJSONObject: body))
            client?.urlProtocolDidFinishLoading(self)
        }
        func base64(_ text: String) -> String { Data(text.utf8).base64EncodedString() }
        /// The names in a folder; nil when there is no such folder.
        func names(_ folder: String) -> [(name: String, isFolder: Bool)]? {
            let prefix = folder.isEmpty ? "" : folder + "/"
            let below = files.keys.filter { $0.hasPrefix(prefix) }.map { $0.dropFirst(prefix.count).split(separator: "/") }
            let kinds = Dictionary(below.map { (String($0[0]), $0.count > 1) }, uniquingKeysWith: { a, _ in a })
            return kinds.isEmpty ? nil : kinds.map { ($0.key, $0.value) }.sorted { $0.0 < $1.0 }
        }
        /// Answers a listing that fails, and says whether it did.
        func fails(_ folder: String) -> Bool {
            switch fault {
            case .listingBreaks: answer(502, ["message": "Bad gateway"])
            case .folderListingBreaks where !folder.isEmpty: answer(502, ["message": "Bad gateway"])
            case .listingRateLimited: answer(url.host == "api.github.com" ? 403 : 429, ["message": "API rate limit exceeded"])
            default: return false
            }
            return true
        }
        let partial = fault == .listingIsPartial

        if let range = parts.path.range(of: "/repos/steff/demo/git/trees/HEAD") {
            let folder = String(parts.path[range.upperBound...].drop { $0 == ":" })
            if fails(folder) { return }
            if fault == .noCommits { return answer(409, ["message": "Git Repository is empty."]) }
            guard let names = names(folder) else { return answer(404, ["message": "Not Found"]) }
            return answer(200, ["sha": "t", "truncated": partial, "tree": names.map { ["path": $0.name, "type": $0.isFolder ? "tree" : "blob"] }])
        }
        if let range = parts.path.range(of: "/repos/steff/demo/contents") {
            let path = String(parts.path[range.upperBound...].drop { $0 == "/" })
            if let text = files[path] { return answer(200, ["name": path, "type": "file", "content": base64(text), "sha": "sha-\(path)"]) }
            if fault == .noCommits, path.isEmpty { return answer(200, [Any]()) }
            if names(path) != nil, fails(path) { return }
            guard let names = names(path) else { return answer(404, ["message": "Not Found"]) }
            return answer(200, names.map { ["name": $0.name, "type": $0.isFolder ? "dir" : "file"] }, partial ? ["X-Total-Count": "999"] : [:])
        }
        let project = "/api/v4/projects/steff/demo"
        if parts.path == project { return answer(200, ["default_branch": fault == .noCommits ? NSNull() : "trunk" as Any]) }
        if parts.path.hasPrefix(project + "/repository/files/") {
            guard let text = files[String(parts.path.dropFirst(project.count + 18))] else { return answer(404, ["message": "404 File Not Found"]) }
            return answer(200, ["content": base64(text), "encoding": "base64", "last_commit_id": "c1"])
        }
        if parts.path == project + "/repository/tree" {
            func query(_ name: String) -> String? { parts.queryItems?.first { $0.name == name }?.value }
            let folder = query("path") ?? "", page = Int(query("page") ?? "1")!
            if fails(folder) { return }
            guard let names = names(folder) else { return answer(404, ["message": "404 Tree Not Found"]) }
            if partial, page > 1 { return answer(500, ["message": "500 Internal Server Error"]) }
            let more = partial || names.count > page * 2
            return answer(200, names.dropFirst((page - 1) * 2).prefix(2).map { ["name": $0.name, "type": $0.isFolder ? "tree" : "blob"] },
                          ["x-next-page": more ? "\(page + 1)" : ""])
        }
        answer(404, ["message": "Not Found"])
    }
}

@Suite struct BacklogFormatTests {
    enum Service: String, CaseIterable, Sendable { case github, forgejo, gitlab }

    static let native = "---\ntitle: Backlog\n---\n\n## Ready\n\n### B-001 One  `P2`\n- Done when: ok\n"
    static let config = "project_name: \"Demo\"\nstatuses: [\"To Do\", \"Busy\", \"Done\"]\ntask_prefix: \"back\"\n"
    static let task = "---\nid: TASK-1\nstatus: To Do\n---\n"

    /// What a repo holds, told by the loader through the service's own adapter, with every request it took.
    func load(_ files: [String: String], on service: Service, _ fault: StubRepo.Fault = .none)
        async -> (result: Result<LoadedBacklog, any Error>, requests: [StubRepo.Seen]) {
        let token = "tok-\(UUID().uuidString)"
        StubRepo.seed(token, files, fault)
        let (provider, repo) = StubRepo.provider(service, token)
        let result: Result<LoadedBacklog, any Error>
        do { result = .success(try await BacklogLoader(provider).load(repo)) } catch { result = .failure(error) }
        let requests = StubRepo.requests(token)
        #expect(!requests.isEmpty && requests.allSatisfy { $0.method == "GET" }, "only reads: \(requests)")
        return (result, requests)
    }

    func upstream(_ files: [String: String], on service: Service = .github) async -> UpstreamBoard? {
        if case .success(.upstream(let board)) = await load(files, on: service).result { board } else { nil }
    }

    @Test(arguments: Service.allCases)
    func nativeOnly(_ service: Service) async throws {
        // Our own skill archives to backlog/archive-YYYY.md: that folder is no board.
        for extra in [[:], ["backlog/archive-2026.md": "## Done\n"], ["README.md": "", "src/a.swift": "", "docs/b.md": ""]] {
            let loaded = try await load(["BACKLOG.md": Self.native].merging(extra) { a, _ in a }, on: service).result.get()
            guard case .native(let doc, _, let board) = loaded else { Issue.record("\(loaded)"); return }
            #expect(doc == BacklogDocument(parsing: Self.native) && board == nil)
        }
    }

    @Test(arguments: Service.allCases)
    func upstreamOnlyInEveryPlace(_ service: Service) async {
        func board(_ directory: String, _ config: String) -> UpstreamBoard {
            UpstreamBoard(directory: directory, configPath: config, projectName: "Demo", statuses: ["To Do", "Busy", "Done"], taskPrefix: "back")
        }
        #expect(await upstream(["backlog/config.yml": Self.config, "README.md": "", "a": "", "z": ""], on: service) == board("backlog", "backlog/config.yml"))
        #expect(await upstream([".backlog/config.yaml": Self.config], on: service) == board(".backlog", ".backlog/config.yaml"))
        #expect(await upstream(["backlog.config.yml": Self.config + "backlog_directory: planning/my board\n",
                                "planning/my board/tasks/back-1 - A.md": ""], on: service) == board("planning/my board", "backlog.config.yml"))
        #expect(await upstream(["backlog/tasks/readme.md": "", "backlog/tasks/task-1.2 - A title.md": Self.task, "backlog/docs/x.md": ""], on: service)
            == UpstreamBoard(directory: "backlog"))
    }

    @Test(arguments: Service.allCases)
    func bothFormats(_ service: Service) async throws {
        let board = UpstreamBoard(directory: "backlog")
        let readable = try await load(["BACKLOG.md": Self.native, "backlog/tasks/task-1 - A.md": Self.task], on: service).result.get()
        guard case .native(_, _, board) = readable else { Issue.record("\(readable)"); return }
        let prose = try await load(["BACKLOG.md": "Just notes\n", "backlog/tasks/task-1 - A.md": Self.task], on: service).result.get()
        guard case .unreadable(let text, board) = prose else { Issue.record("\(prose)"); return }
        #expect(text.text == "Just notes\n")
    }

    @Test(arguments: Service.allCases)
    func neitherFormat(_ service: Service) async throws {
        let fixtures: [[String: String]] = [
            ["README.md": "", "src/a.swift": ""],
            ["backlog/archive-2026.md": "## Done\n"],
            ["backlog/SKILL.md": "", "backlog/tasks/notes.md": "", ".backlog/tasks/task-one.md": ""],
            ["backlog": "a file, not a folder"],
            ["Backlog/config.yml": Self.config],
            // A root config that names no project does not count, nor does one that names a project without a folder.
            ["backlog.config.yml": "name: placeholder\n"], ["backlog.config.yml": Self.config],
        ]
        for files in fixtures {
            #expect(try await load(files, on: service).result.get() == .missing, "\(files)")
        }
        #expect(try await load([:], on: service, .noCommits).result.get() == .missing)
    }

    @Test(arguments: Service.allCases, [StubRepo.Fault.listingBreaks, .listingRateLimited, .listingIsPartial, .folderListingBreaks])
    func inconclusiveIsNeverMissing(_ service: Service, _ fault: StubRepo.Fault) async throws {
        let files = ["README.md": "", "backlog/tasks/task-1 - A.md": Self.task, "x": ""]
        let failed = await load(files, on: service, fault).result
        guard case .failure(let error) = failed, let undetermined = error as? UndeterminedBacklog else { Issue.record("\(failed)"); return }
        if fault == .listingRateLimited { #expect(undetermined.reason as? RepoError == .rateLimited) }
        // A readable BACKLOG.md opens all the same.
        let native = try await load(files.merging(["BACKLOG.md": Self.native]) { a, _ in a }, on: service, fault).result.get()
        guard case .native(_, _, nil) = native else { Issue.record("\(native)"); return }
        let prose = try await load(files.merging(["BACKLOG.md": "Notes\n"]) { a, _ in a }, on: service, fault).result.get()
        guard case .unreadable(_, nil) = prose else { Issue.record("\(prose)"); return }
    }

    @Test func aRepoTheTokenCannotSeeIsNotMissing() async {
        // GitHub answers 404 for BACKLOG.md and for the root: there is no telling what is in it.
        guard case .failure(let error) = await load([:], on: .github).result else { Issue.record("expected an error"); return }
        #expect((error as? UndeterminedBacklog)?.reason as? RepoError == .notFound)
    }

    @Test func oneExtraRequestWithoutAnythingToLookInto() async throws {
        for (service, reading) in [(Service.github, 1), (.forgejo, 1), (.gitlab, 2)] {
            // GitLab reads a file in two requests, as before; its stub pages by two, so there are no more names than that.
            for files in [["BACKLOG.md": Self.native, "docs/a.md": ""], ["README.md": "", "docs/a.md": ""]] {
                #expect(await load(files, on: service).requests.count == reading + 1, "\(service)")
            }
        }
        let paths = await load(["README.md": ""], on: .github).requests.map(\.path)
        #expect(paths == ["/repos/steff/demo/contents/BACKLOG.md", "/repos/steff/demo/git/trees/HEAD"])
    }

    @Test func aReadableBacklogOpensBeforeTheSecondCheck() async throws {
        let provider = MemoryProvider(files: ["BACKLOG.md": Self.native])
        _ = try await BacklogLoader(provider).load(RepoRef(owner: "steff", name: "demo")) { _, _ in provider.log.add("opened") }
        #expect(provider.log.all == ["read BACKLOG.md", "opened", "list "])
    }

    // MARK: Upstream's resolution order (src/test/backlog-directory.test.ts at 6225062)

    @Test func theRootConfigDecidesTheFolder() async {
        let project = "project_name: \"Test\"\n"
        // Also when the configured folder is not there yet.
        #expect(await upstream(["backlog.config.yml": project + "backlog_directory: \"planning/backlog-data\"\n"])?.directory == "planning/backlog-data")
        let builtIn = await upstream(["backlog.config.yml": project, "backlog/tasks/x.md": ""])
        #expect(builtIn?.directory == "backlog" && builtIn?.configPath == "backlog.config.yml")
        // Of the two built-in folders the one with a config wins, but the root config stays the config.
        let marked = await upstream(["backlog.config.yml": project, "backlog/a.md": "", ".backlog/config.yml": "project_name: Other\n"])
        #expect(marked?.directory == ".backlog" && marked?.configPath == "backlog.config.yml" && marked?.projectName == "Test")
        #expect(await upstream(["backlog.config.yml": project, "backlog/a.md": "", ".backlog/a.md": ""])?.directory == "backlog")
        // A folder outside the repo is ignored: the built-in one is used.
        #expect(await upstream(["backlog.config.yml": project + "backlog_directory: ../elsewhere\n", "backlog/a.md": ""])?.directory == "backlog")
    }

    @Test func aRootConfigWithoutAProjectFallsBackToTheFolders() async {
        let board = await upstream([".backlog/config.yml": "project_name: \"Test\"\n", ".backlog/tasks/x.md": "",
                                    "backlog.config.yml": "name: \"placeholder\"\nbacklog_directory: nope\n"])
        #expect(board?.directory == ".backlog" && board?.configPath == ".backlog/config.yml" && board?.projectName == "Test")
    }

    @Test func aFolderWithAConfigWins() async {
        #expect(await upstream(["backlog/tasks/task-1 - A.md": "", ".backlog/config.yml": "project_name: T\n"])?.directory == ".backlog")
        #expect(await upstream(["backlog/config.yml": "", ".backlog/config.yml": "project_name: T\n"])?.directory == "backlog")
        let both = await upstream(["backlog/config.yaml": "project_name: Second\n", "backlog/config.yml": "project_name: First\n"])
        #expect(both?.configPath == "backlog/config.yml" && both?.projectName == "First")
        // A config in a folder cannot send the board elsewhere.
        #expect(await upstream(["backlog/config.yml": "project_name: T\nbacklog_directory: other\n"])?.directory == "backlog")
    }

    @Test func aWorkspaceIsABoardOfItsOwnKind() async {
        let root = await upstream(["backlog.config.yml": "projects:\n  - ./services/api\n"])
        #expect(root?.directory == "backlog" && root?.isWorkspace == true && root?.projectName == nil)
        #expect(await upstream(["backlog/config.yml": "project_name: W\nprojects: [\"./a\"]\n"])?.isWorkspace == true)
        #expect(await upstream(["backlog/config.yml": "project_name: W\n"])?.isWorkspace == false)
    }

    @Test(arguments: [("task-1 - A.md", true), ("task-12.3 - A b.md", true), ("Task-007-a.md", true), ("task-1.md", true),
                      ("task-1a.md", false), ("task-one - A.md", false), ("notes.md", false), ("task-1 - A.txt", false), ("subtask-1 - A.md", false)])
    func taskFileNames(_ name: String, _ isTask: Bool) {
        #expect(BacklogLoader.isTaskFile(name) == isTask)
    }

    // MARK: The config reader

    @Test func configValuesQuotedPlainAndCommented() {
        let c = UpstreamConfig(yaml: "\u{FEFF}# project_name: no\r\nproject_name: 'It''s: a #1 \"plan\"'  # name\r\ntask_prefix: back # b\r\nbacklog_directory: \"a, b\"\r\n")
        #expect(c.projectName == "It's: a #1 \"plan\"" && c.taskPrefix == "back" && c.directory == "a, b" && !c.isWorkspace)
        #expect(UpstreamConfig(yaml: "project_name: C# tools\n").projectName == "C# tools")
        #expect(UpstreamConfig(yaml: #"project_name: "a \"b\" \\ c""#).projectName == #"a "b" \ c"#)
        for empty in ["", "project_name:\n", "project_name: \"\"\n", "project_name: # later\n", "  project_name: nested\n", "project_name:x\n", "project_names: x\n"] {
            #expect(UpstreamConfig(yaml: empty).projectName == nil, "\(empty)")
        }
    }

    @Test(arguments: [
        #"statuses: ["To Do", 'In, Progress', Done] # c"#,
        "statuses: [\n  \"To Do\", # first\n  'In, Progress',\n  Done,\n]\ntask_prefix: x",
        "statuses:\n  - \"To Do\"\n  # between\n\n  - 'In, Progress' # busy\n  - Done\ntask_prefix: x",
        "statuses:\n- To Do\n- In, Progress\n- Done\nlabels:\n- no",
    ])
    func configLists(_ yaml: String) {
        #expect(UpstreamConfig(yaml: yaml).statuses == ["To Do", "In, Progress", "Done"])
    }

    @Test func aListThatIsNoneFallsBackToTheDefaults() async {
        for yaml in ["statuses: []\n", "statuses:\n", "statuses: To Do\n", "statuses: [a, b\n"] {
            #expect(UpstreamConfig(yaml: yaml).statuses == nil, "\(yaml)")
        }
        let board = await upstream(["backlog/config.yml": "project_name: T\n"])
        #expect(board?.statuses == ["To Do", "In Progress", "Done"] && board?.taskPrefix == "task")
    }

    @Test(arguments: [("planning/data", "planning/data"), ("./a//b/", "a/b"), ("a/../b", "b"), (#"a\b"#, "a/b"), (".backlog", ".backlog"),
                      ("/etc", nil), (#"\\server"#, nil), ("C:/x", nil), (#"C:\x"#, nil), ("..", nil), ("../x", nil), ("a/../../x", nil), (".", nil), ("a/..", nil)])
    func theConfiguredFolderStaysInTheRepo(_ path: String, _ expected: String?) {
        #expect(UpstreamConfig.insideRepo(path) == expected)
    }
}
