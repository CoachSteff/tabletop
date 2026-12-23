import Foundation
import Testing
@testable import TabletopKit

/// A service that leaves the content of a large file out of its contents answer. What it sends
/// is chosen per token, so tests side by side share nothing.
private final class StubLarge: URLProtocol, @unchecked Sendable {
    struct Answer: Sendable { var status = 200; var body = "" }
    struct Seen: Sendable { let method: String; let path: String; let query: String?; let accept: String? }
    nonisolated(unsafe) private static var answers: [String: (file: Answer, full: Answer)] = [:]
    nonisolated(unsafe) private static var seen: [String: [Seen]] = [:]
    private static let lock = NSLock()

    static func script(_ file: Answer, full: Answer) -> (token: String, session: URLSession) {
        let token = UUID().uuidString
        lock.withLock { answers[token] = (file, full) }
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubLarge.self]
        return (token, URLSession(configuration: config))
    }
    static func requests(_ token: String) -> [Seen] { lock.withLock { seen[token] ?? [] } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let url = request.url!
        let token = String(request.value(forHTTPHeaderField: "Authorization")?.split(separator: " ").last ?? "")
        let request = Seen(method: request.httpMethod ?? "GET", path: url.path, query: url.query,
                           accept: request.value(forHTTPHeaderField: "Accept"))
        let scripted = Self.lock.withLock {
            Self.seen[token, default: []].append(request)
            return Self.answers[token]!
        }
        let answer: Answer
        if url.path.contains("/git/blobs/") || url.path.contains("/raw/") { answer = scripted.full }
        else if url.path.contains("/contents/") || url.path.contains("/repository/files/") { answer = scripted.file }
        else { answer = Answer(body: #"{"default_branch":"main"}"#) }
        let response = HTTPURLResponse(url: url, statusCode: answer.status, httpVersion: nil, headerFields: [:])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(answer.body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

private let text = "# Backlog\n" + String(repeating: "- a line of a long backlog\n", count: 50_000)
private let size = text.utf8.count

/// The follow-up answers that must end in an error: refused, gone, empty, cut short.
private let failures: [StubLarge.Answer] = [
    .init(status: 500, body: "{}"), .init(status: 404, body: "{}"), .init(), .init(body: "# Backlog\n"),
]

struct LargeFileTests {
    private let gitHubRepo = RepoRef(owner: "steff", name: "tabletop")
    private let gitHubLarge = StubLarge.Answer(body: #"{"content":"","encoding":"none","size":\#(size),"sha":"abc"}"#)

    private func gitHub(_ file: StubLarge.Answer, full: StubLarge.Answer) -> (GitHubClient, String) {
        let stub = StubLarge.script(file, full: full)
        var client = GitHubClient(token: stub.token)
        client.session = stub.session
        return (client, stub.token)
    }

    @Test func gitHubLargeFileIsReadFromItsBlob() async throws {
        let (client, token) = gitHub(gitHubLarge, full: .init(body: text))
        let file = try #require(try await client.readFile(gitHubRepo, path: "BACKLOG.md"))
        #expect(file.text == text)
        #expect(file.revision == "abc")
        let requests = StubLarge.requests(token)
        #expect(requests.map(\.method) == ["GET", "GET"])
        #expect(requests.last?.path == "/repos/steff/tabletop/git/blobs/abc")
        #expect(requests.last?.accept == "application/vnd.github.raw+json")
    }

    @Test(arguments: failures.indices)
    func gitHubLargeFileThatCannotBeFetchedIsAnError(_ i: Int) async {
        let (client, token) = gitHub(gitHubLarge, full: failures[i])
        await #expect(throws: RepoError.self) { _ = try await client.readFile(gitHubRepo, path: "BACKLOG.md") }
        #expect(StubLarge.requests(token).map(\.method) == ["GET", "GET"])
    }

    @Test func gitHubEmptyFileIsStillEmpty() async throws {
        let (client, token) = gitHub(.init(body: #"{"content":"","encoding":"base64","size":0,"sha":"e69"}"#), full: .init(status: 500))
        #expect(try await client.readFile(gitHubRepo, path: "BACKLOG.md")?.text == "")
        #expect(StubLarge.requests(token).count == 1)
    }

    private let forgejoRepo = RepoRef(connection: .codeberg, namespace: ["steff"], name: "tabletop")
    private let forgejoLarge = StubLarge.Answer(body: #"{"type":"file","content":"","encoding":"base64","size":\#(size),"sha":"abc","last_commit_sha":"c0ffee"}"#)

    private func forgejo(_ file: StubLarge.Answer, full: StubLarge.Answer) -> (ForgejoClient, String) {
        let stub = StubLarge.script(file, full: full)
        var client = ForgejoClient(token: stub.token)
        client.session = stub.session
        return (client, stub.token)
    }

    @Test func forgejoLargeFileIsReadRawAtTheSameCommit() async throws {
        let (client, token) = forgejo(forgejoLarge, full: .init(body: text))
        let file = try #require(try await client.readFile(forgejoRepo, path: "BACKLOG.md"))
        #expect(file.text == text)
        #expect(file.revision == "abc")
        let requests = StubLarge.requests(token)
        #expect(requests.map(\.method) == ["GET", "GET"])
        #expect(requests.last?.path == "/api/v1/repos/steff/tabletop/raw/BACKLOG.md")
        #expect(requests.last?.query == "ref=c0ffee")
    }

    @Test(arguments: failures.indices)
    func forgejoLargeFileThatCannotBeFetchedIsAnError(_ i: Int) async {
        let (client, token) = forgejo(forgejoLarge, full: failures[i])
        await #expect(throws: RepoError.self) { _ = try await client.readFile(forgejoRepo, path: "BACKLOG.md") }
        #expect(StubLarge.requests(token).map(\.method) == ["GET", "GET"])
    }

    @Test func forgejoEmptyFileIsStillEmpty() async throws {
        let (client, token) = forgejo(.init(body: #"{"type":"file","content":"","encoding":"base64","size":0,"sha":"e69"}"#), full: .init(status: 500))
        #expect(try await client.readFile(forgejoRepo, path: "BACKLOG.md")?.text == "")
        #expect(StubLarge.requests(token).count == 1)
    }

    private let gitLabRepo = RepoRef(connection: .gitLabCom, namespace: ["steff"], name: "tabletop")

    private func gitLab(content: String, size: Int) -> (GitLabClient, String) {
        let body = #"{"content":"\#(content)","encoding":"base64","size":\#(size),"last_commit_id":"abc"}"#
        let stub = StubLarge.script(.init(body: body), full: .init(status: 500))
        var client = GitLabClient(token: stub.token)
        client.session = stub.session
        return (client, stub.token)
    }

    @Test func gitLabFileWithItsContentLeftOutIsAnError() async {
        let (client, token) = gitLab(content: "", size: size)
        await #expect(throws: RepoError.badResponse) { _ = try await client.readFile(gitLabRepo, path: "BACKLOG.md") }
        #expect(StubLarge.requests(token).allSatisfy { $0.method == "GET" })
    }

    @Test func gitLabEmptyFileIsStillEmpty() async throws {
        let (client, _) = gitLab(content: "", size: 0)
        #expect(try await client.readFile(gitLabRepo, path: "BACKLOG.md")?.text == "")
    }
}
