import Foundation
import Testing
@testable import TabletopKit

/// Answers every write as scripted per token, so tests side by side share nothing.
private final class StubWrite: URLProtocol, @unchecked Sendable {
    struct Answer: Sendable { var status = 200; var body = "" }
    nonisolated(unsafe) private static var answers: [String: Answer] = [:]
    nonisolated(unsafe) private static var seen: [String: [String]] = [:]
    private static let lock = NSLock()

    static func script(_ write: Answer) -> (token: String, session: URLSession) {
        let token = UUID().uuidString
        lock.withLock { answers[token] = write }
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubWrite.self]
        return (token, URLSession(configuration: config))
    }
    static func methods(_ token: String) -> [String] { lock.withLock { seen[token] ?? [] } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let url = request.url!, method = request.httpMethod ?? "GET"
        let token = String(request.value(forHTTPHeaderField: "Authorization")?.split(separator: " ").last ?? "")
        let write = Self.lock.withLock {
            Self.seen[token, default: []].append(method)
            return Self.answers[token]!
        }
        // GitLab asks for the default branch and reads the file back after writing it.
        let answer: Answer = if method != "GET" { write }
        else if url.path.contains("/repository/files/") { Answer(body: #"{"content":"eA==","size":1,"last_commit_id":"new"}"#) }
        else { Answer(body: #"{"default_branch":"main"}"#) }
        let response = HTTPURLResponse(url: url, statusCode: answer.status, httpVersion: nil, headerFields: [:])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(answer.body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

/// What a server or a proxy in front of it may answer to a write it finds too large.
private let refusals: [StubWrite.Answer] = [
    .init(status: 413, body: "<html>413 Request Entity Too Large</html>"),
    .init(status: 413, body: #"{"message":"RequestBody: upload failed: the upload size 1 is over maximum of 0 bytes: entity is too large"}"#),
]
private let unprocessable = StubWrite.Answer(status: 422, body: #"{"message":"Sorry, the file is too large to be processed."}"#)

struct WriteSizeTests {
    private let repo = RepoRef(owner: "steff", name: "tabletop")
    private let written = StubWrite.Answer(body: #"{"content":{"sha":"new"}}"#)

    private func gitHub(_ write: StubWrite.Answer, on connection: Connection = .gitHub) -> (GitHubClient, String) {
        let stub = StubWrite.script(write)
        var client = GitHubClient(connection: connection, token: stub.token)
        client.session = stub.session
        return (client, stub.token)
    }

    @Test func gitHubFileAtTheLimitIsSent() async throws {
        let (client, token) = gitHub(written)
        let text = String(repeating: "a", count: GitHubClient.maxFileSize)
        #expect(try await client.writeFile(repo, path: "BACKLOG.md", text: text, revision: "old", message: "m") == "new")
        #expect(StubWrite.methods(token) == ["GET", "PUT"])
    }

    @Test(arguments: ["old", nil] as [String?])
    func gitHubFileAboveTheLimitIsNotSent(_ revision: String?) async {
        let (client, token) = gitHub(written)
        let text = String(repeating: "a", count: GitHubClient.maxFileSize + 1)
        await #expect(throws: RepoError.tooLarge) {
            _ = try await client.writeFile(repo, path: "BACKLOG.md", text: text, revision: revision, message: "m")
        }
        #expect(StubWrite.methods(token).isEmpty)
    }

    @Test func gitHubEnterpriseServerDecidesForItself() async throws {
        let server = Connection(provider: .github, host: "github.example.org")
        let (client, token) = gitHub(written, on: server)
        let text = String(repeating: "a", count: GitHubClient.maxFileSize + 1)
        let repo = RepoRef(connection: server, namespace: ["steff"], name: "tabletop")
        #expect(try await client.writeFile(repo, path: "BACKLOG.md", text: text, revision: "old", message: "m") == "new")
        #expect(StubWrite.methods(token) == ["GET", "PUT"])
    }

    @Test(arguments: refusals + [unprocessable])
    private func gitHubRefusalSaysTooLarge(_ answer: StubWrite.Answer) async {
        for revision in ["old", nil] as [String?] {
            let (client, _) = gitHub(answer)
            await #expect(throws: RepoError.tooLarge) {
                _ = try await client.writeFile(repo, path: "BACKLOG.md", text: "x", revision: revision, message: "m")
            }
        }
    }

    @Test(arguments: refusals + [unprocessable])
    private func forgejoRefusalSaysTooLarge(_ answer: StubWrite.Answer) async {
        let stub = StubWrite.script(answer)
        var client = ForgejoClient(token: stub.token)
        client.session = stub.session
        let repo = RepoRef(connection: .codeberg, namespace: ["steff"], name: "tabletop")
        await #expect(throws: RepoError.tooLarge) {
            _ = try await client.writeFile(repo, path: "BACKLOG.md", text: "x", revision: "old", message: "m")
        }
    }

    private func gitLab(_ write: StubWrite.Answer) -> (GitLabClient, String) {
        let stub = StubWrite.script(write)
        var client = GitLabClient(token: stub.token)
        client.session = stub.session
        return (client, stub.token)
    }

    private let gitLabRepo = RepoRef(connection: .gitLabCom, namespace: ["steff"], name: "tabletop")

    @Test(arguments: refusals)
    private func gitLabRefusalSaysTooLarge(_ answer: StubWrite.Answer) async {
        let (client, token) = gitLab(answer)
        await #expect(throws: RepoError.tooLarge) {
            _ = try await client.writeFile(gitLabRepo, path: "BACKLOG.md", text: "x", revision: "old", message: "m")
        }
        #expect(StubWrite.methods(token) == ["GET", "PUT"])
    }

    @Test func gitLabLargeWriteIsSent() async throws {
        let (client, token) = gitLab(.init(body: "{}"))
        let text = String(repeating: "a", count: 30 * 1024 * 1024)
        _ = try await client.writeFile(gitLabRepo, path: "BACKLOG.md", text: text, revision: "old", message: "m")
        #expect(StubWrite.methods(token).contains("PUT"))
    }

    @Test func theMessageNamesTheService() {
        #expect(RepoError.tooLarge.description(on: .codeberg) == "This file is too large to save on Codeberg. Your changes are still here.")
    }
}
