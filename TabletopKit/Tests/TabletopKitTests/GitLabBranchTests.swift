import Foundation
import Testing
@testable import TabletopKit

/// A GitLab that counts how often it is asked for a project's default branch, and can fail or hold that answer (B-118).
private final class StubBranch: URLProtocol, @unchecked Sendable {
    final class Server: @unchecked Sendable {
        struct Seen { let method: String; let path: String; let query: String; let body: String }
        private let lock = NSLock()
        private var log: [Seen] = [], held: [@Sendable () -> Void] = []
        private var branches: [String: String] = [:]
        private var holding = false, failures = 0
        var files: [String: String] = [:]

        func setBranch(_ project: String, _ branch: String?) { lock.withLock { branches[project] = branch } }
        func branch(_ project: String) -> String? { lock.withLock { branches[project] } }
        func failNextLookup() { lock.withLock { failures += 1 } }
        func takeFailure() -> Bool { lock.withLock { guard failures > 0 else { return false }; failures -= 1; return true } }
        func hold() { lock.withLock { holding = true } }
        func letGo() {
            let waiting = lock.withLock { holding = false; defer { held = [] }; return held }
            waiting.forEach { $0() }
        }
        func whenFree(_ answer: @escaping @Sendable () -> Void) {
            let now = lock.withLock { if holding { held.append(answer) }; return !holding }
            if now { answer() }
        }
        func add(_ seen: Seen) { lock.withLock { log.append(seen) } }
        var seen: [Seen] { lock.withLock { log } }
        /// GETs of the project itself: the default branch lookups.
        var lookups: Int { seen.count { $0.method == "GET" && !$0.path.contains("/repository/") } }
        var fileReads: [Seen] { seen.filter { $0.method == "GET" && $0.path.contains("/repository/files/") } }
    }

    nonisolated(unsafe) private static var servers: [String: Server] = [:]
    private static let lock = NSLock()

    static func client(_ server: Server) -> GitLabClient {
        let token = "tok-branch-" + UUID().uuidString
        lock.withLock { servers[token] = server }
        var client = GitLabClient(token: token)
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubBranch.self]
        client.session = URLSession(configuration: config)
        return client
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    private func answer(_ status: Int, _ body: String) {
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: [:])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func startLoading() {
        let url = request.url!
        let parts = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        let token = request.value(forHTTPHeaderField: "Authorization")?.replacingOccurrences(of: "Bearer ", with: "") ?? ""
        let server = Self.lock.withLock { Self.servers[token]! }
        let method = request.httpMethod ?? "GET"
        let body = request.httpBody ?? request.httpBodyStream.map { stream in
            stream.open()
            defer { stream.close() }
            var data = Data(), buffer = [UInt8](repeating: 0, count: 4096)
            while stream.hasBytesAvailable {
                let n = stream.read(&buffer, maxLength: buffer.count)
                if n <= 0 { break }
                data.append(buffer, count: n)
            }
            return data
        } ?? Data()
        server.add(.init(method: method, path: parts.percentEncodedPath, query: parts.percentEncodedQuery ?? "",
                         body: String(decoding: body, as: UTF8.self)))

        // "", "api", "v4", "projects", <project>, ["repository", "files" or "tree", <path>]
        let segments = parts.percentEncodedPath.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        let project = segments[4].removingPercentEncoding!
        if segments.count == 5 {
            let failed = server.takeFailure()
            server.whenFree { [self] in
                if failed { return answer(500, #"{"message":"boom"}"#) }
                answer(200, server.branch(project).map { #"{"default_branch":"\#($0)"}"# } ?? #"{"default_branch":null}"#)
            }
        } else if segments[6] == "tree" {
            let names = server.files.keys.filter { $0.hasPrefix("backlog/tasks/") }
            let page = names.map { #"{"name":"\#($0.dropFirst("backlog/tasks/".count))","type":"blob"}"# }
            answer(200, "[" + page.joined(separator: ",") + "]")
        } else if method != "GET" {
            let sent = (try! JSONSerialization.jsonObject(with: body)) as! [String: String]
            server.files[segments[7].removingPercentEncoding!] = String(decoding: Data(base64Encoded: sent["content"]!)!, as: UTF8.self)
            answer(200, "{}")
        } else {
            let ref = parts.queryItems?.first { $0.name == "ref" }?.value
            guard ref == server.branch(project), let text = server.files[segments[7].removingPercentEncoding!] else {
                return answer(404, #"{"message":"404 File Not Found"}"#)
            }
            answer(200, #"{"content":"\#(Data(text.utf8).base64EncodedString())","encoding":"base64","last_commit_id":"r"}"#)
        }
    }
}

@MainActor @Suite struct GitLabBranchTests {
    private let repo = RepoRef(connection: .gitLabCom, namespace: ["steff"], name: "tabletop")
    private let other = RepoRef(connection: .gitLabCom, namespace: ["steff"], name: "notes")

    private func server(_ files: [String: String] = ["BACKLOG.md": "x\n"]) -> StubBranch.Server {
        let server = StubBranch.Server()
        server.files = files
        server.setBranch("steff/tabletop", "trunk")
        return server
    }

    /// Waits until the stub was asked for a branch `count` times.
    private func asked(_ server: StubBranch.Server, _ count: Int = 1) async throws {
        while server.lookups < count { try await Task.sleep(for: .milliseconds(5)) }
    }

    @Test func aBoardOfAHundredTasksAsksForTheBranchOnce() async {
        let path = { (n: Int) in "backlog/tasks/task-\(n) - Task.md" }
        var files = Dictionary(uniqueKeysWithValues: (1...100).map { (path($0), "---\nid: TASK-\($0)\ntitle: T\nstatus: To Do\n---\n") })
        files["backlog/config.yml"] = "project_name: X\n"
        let server = server(files)
        let store = UpstreamTaskStore(UpstreamBoard(directory: "backlog", configPath: "backlog/config.yml"))
        await store.load(repo, from: StubBranch.client(server), through: SharedLimit(6))
        #expect(store.readCount == 100 && store.failure == nil)
        #expect(server.lookups == 1)
        #expect(server.fileReads.count == 100)

        // The next load has its own client, as in the app, and reads the config too.
        store.reload()
        await store.load(repo, from: StubBranch.client(server), through: SharedLimit(6))
        #expect(store.failure == nil)
        #expect(server.lookups == 2)
        #expect(server.fileReads.count == 201)
    }

    @Test func aNewClientAsksAgain() async throws {
        let server = server()
        let first = StubBranch.client(server)
        _ = try await first.readFile(repo, path: "BACKLOG.md")
        _ = try await first.readFile(repo, path: "BACKLOG.md")
        #expect(server.lookups == 1)
        _ = try await StubBranch.client(server).readFile(repo, path: "BACKLOG.md")
        #expect(server.lookups == 2)
    }

    @Test func aFailedLookupIsSharedButNotKept() async throws {
        let server = server()
        let client = StubBranch.client(server)
        server.hold()
        server.failNextLookup()
        let readers = (1...3).map { _ in Task { [repo] in try await client.readFile(repo, path: "BACKLOG.md") } }
        try await asked(server)
        try await Task.sleep(for: .milliseconds(100))
        server.letGo()
        for reader in readers { await #expect(throws: RepoError.http(500, "boom")) { try await reader.value } }
        #expect(server.lookups == 1)
        #expect(try await client.readFile(repo, path: "BACKLOG.md")?.text == "x\n")
        #expect(server.lookups == 2)
    }

    @Test func aCancelledReaderDoesNotFailTheOthers() async throws {
        let server = server()
        let client = StubBranch.client(server)
        server.hold()
        // The one that starts the lookup is the one that gets cancelled.
        let cancelled = Task { [repo] in try await client.readFile(repo, path: "BACKLOG.md") }
        try await asked(server)
        let others = (1...2).map { _ in Task { [repo] in try await client.readFile(repo, path: "BACKLOG.md") } }
        try await Task.sleep(for: .milliseconds(100))
        cancelled.cancel()
        server.letGo()
        await #expect(throws: (any Error).self) { try await cancelled.value }
        for reader in others { #expect(try await reader.value?.text == "x\n") }
        #expect(server.lookups == 1)
    }

    @Test func eachProjectHasItsOwnBranch() async throws {
        let server = server()
        server.setBranch("steff/notes", "main")
        let client = StubBranch.client(server)
        for repo in [repo, other, repo, other] { #expect(try await client.readFile(repo, path: "BACKLOG.md") != nil) }
        #expect(server.lookups == 2)
        #expect(server.fileReads.map(\.query) == ["ref=trunk", "ref=main", "ref=trunk", "ref=main"])
    }

    @Test func aProjectWithoutCommitsIsAskedAgain() async throws {
        let server = server()
        server.setBranch("steff/tabletop", nil)
        let client = StubBranch.client(server)
        #expect(try await client.readFile(repo, path: "BACKLOG.md") == nil)
        server.setBranch("steff/tabletop", "trunk")
        #expect(try await client.readFile(repo, path: "BACKLOG.md")?.text == "x\n")
        #expect(server.lookups == 2)
    }

    @Test func aWriteAsksForTheBranchFresh() async throws {
        let server = server()
        let client = StubBranch.client(server)
        _ = try await client.readFile(repo, path: "BACKLOG.md")
        server.setBranch("steff/tabletop", "renamed")
        let revision = try await client.writeFile(repo, path: "BACKLOG.md", text: "y\n", revision: "r", message: "save")
        #expect(revision == "r")
        #expect(server.lookups == 2)
        let write = try #require(server.seen.first { $0.method != "GET" })
        #expect(write.method == "PUT" && write.path == "/api/v4/projects/steff%2Ftabletop/repository/files/BACKLOG.md")
        let body = try #require(JSONSerialization.jsonObject(with: Data(write.body.utf8)) as? [String: String])
        #expect(body == ["branch": "renamed", "commit_message": "save", "encoding": "base64",
                         "content": Data("y\n".utf8).base64EncodedString(), "last_commit_id": "r"])
        // The read-back and later reads use that answer.
        _ = try await client.readFile(repo, path: "BACKLOG.md")
        #expect(server.lookups == 2)
        #expect(server.fileReads.suffix(2).map(\.query) == ["ref=renamed", "ref=renamed"])
    }
}
