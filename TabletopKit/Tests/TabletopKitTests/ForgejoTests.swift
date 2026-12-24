import Foundation
import Testing
@testable import TabletopKit

/// A Forgejo-shaped server in memory, answering the way Forgejo's API does: paged repo lists
/// with a Link header, contents read without a ref, POST to create (422 if it exists), PUT with
/// a sha (409 when stale), 403 for a token without write scope. Files per token, every request logged.
final class StubForgejo: URLProtocol, @unchecked Sendable {
    struct Seen: Sendable { let host: String; let method: String; let path: String; let query: String?; let authorization: String? }
    nonisolated(unsafe) private static var files: [String: [String: (text: String, revision: String)]] = [:]
    nonisolated(unsafe) private static var seen: [Seen] = []
    nonisolated(unsafe) private static var counter = 0
    private static let lock = NSLock()
    /// Repos on the paging account: 107, so three pages of 50.
    static let pagedRepos = (1...107).map { String(format: "repo-%03d", $0) }

    static func seed(token: String, path: String, text: String, revision: String) {
        lock.withLock { files[token, default: [:]][path] = (text, revision) }
    }
    static func file(token: String, path: String) -> (text: String, revision: String)? {
        lock.withLock { files[token]?[path] }
    }
    static func requests(where match: (Seen) -> Bool) -> [Seen] {
        lock.withLock { seen.filter(match) }
    }
    static var session: URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubForgejo.self]
        return URLSession(configuration: config)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let url = request.url!
        let auth = request.value(forHTTPHeaderField: "Authorization")
        let token = auth?.replacingOccurrences(of: "token ", with: "") ?? ""
        let method = request.httpMethod ?? "GET"
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.query
        Self.lock.withLock { Self.seen.append(Seen(host: url.host ?? "", method: method, path: url.path, query: query, authorization: auth)) }
        func answer(_ status: Int, _ body: String, headers: [String: String] = [:]) {
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: headers)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(body.utf8))
            client?.urlProtocolDidFinishLoading(self)
        }
        if url.host == "selfsigned.example" {
            return client!.urlProtocol(self, didFailWithError: URLError(.serverCertificateUntrusted))
        }
        if url.path.contains("/moved/") {
            var away = URLRequest(url: URL(string: "https://elsewhere.example/steal")!)
            away.allHTTPHeaderFields = request.allHTTPHeaderFields
            let response = HTTPURLResponse(url: url, statusCode: 302, httpVersion: nil,
                                           headerFields: ["Location": "https://elsewhere.example/steal"])!
            client?.urlProtocol(self, wasRedirectedTo: away, redirectResponse: response)
            // A refused redirect leaves a URLProtocol hanging: end it the way a dropped connection would.
            let client = client
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.2) {
                client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
            }
            return
        }
        guard let api = url.path.range(of: "/api/v1/") else { return answer(404, #"{"message":"Not Found"}"#) }
        let route = String(url.path[api.upperBound...])
        if token.hasPrefix("tok-visibility-") { return answer(200, #"{"private":\#(token.dropFirst("tok-visibility-".count))}"#) }
        if route == "user" { return answer(200, #"{"login":"steff","id":1}"#) }
        // The repo itself; "hidden" is one the token cannot see, so everything in it is a 404 too.
        if route.hasPrefix("repos/steff/hidden") { return answer(404, #"{"message":"Not Found"}"#) }
        if method == "GET", route.hasPrefix("repos/"), route.split(separator: "/").count == 3 { return answer(200, #"{"private":true}"#) }
        if route == "version" {
            let version = ["tok-old": "11.0.2+gitea-1.22.0", "tok-gitea": "1.22.6", "tok-lts": "15.0.0+gitea-1.22.0"][token] ?? "17.0.4+gitea-1.22.0"
            return answer(200, #"{"version":"\#(version)"}"#)
        }
        if route == "user/repos" {
            let page = Int(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "page" }?.value ?? "1") ?? 1
            let names = token == "tok-pages" ? Self.pagedRepos : ["tabletop"]
            let batch = names.dropFirst((page - 1) * 50).prefix(50)
            let json = "[" + batch.map { #"{"name":"\#($0)","full_name":"steff/\#($0)","owner":{"login":"steff"},"default_branch":"main"}"# }
                .joined(separator: ",") + "]"
            let last = (names.count + 49) / 50
            var headers = ["X-Total-Count": "\(names.count)"]
            if page < last { headers["Link"] = #"<https://codeberg.org/api/v1/user/repos?limit=50&page=\#(page + 1)>; rel="next""# }
            return answer(200, json, headers: headers)
        }
        guard let range = route.range(of: "/contents/") else { return answer(404, #"{"message":"Not Found"}"#) }
        let path = String(route[range.upperBound...])
        if method != "GET", token.hasPrefix("tok-readonly") {
            return answer(403, #"{"message":"token does not have at least one of required scope(s): [write:repository]","url":"https://codeberg.org/api/swagger"}"#)
        }
        let body = (try? JSONSerialization.jsonObject(with: Self.body(of: request))) as? [String: String] ?? [:]
        let current = Self.file(token: token, path: path)
        func store() {
            guard let content = body["content"], let bytes = Data(base64Encoded: content) else { return answer(422, "{}") }
            let revision = Self.lock.withLock { Self.counter += 1; return "sha-\(Self.counter)" }
            Self.seed(token: token, path: path, text: String(decoding: bytes, as: UTF8.self), revision: revision)
            answer(method == "POST" ? 201 : 200, #"{"content":{"name":"\#(path)","type":"file","sha":"\#(revision)"},"commit":{"sha":"c\#(revision)"}}"#)
        }
        switch method {
        case "GET":
            guard let file = current else { return answer(404, #"{"message":"GetContentsOrList","url":"https://codeberg.org/api/swagger"}"#) }
            answer(200, #"{"name":"\#(path)","type":"file","encoding":"base64","content":"\#(Data(file.text.utf8).base64EncodedString())","sha":"\#(file.revision)"}"#)
        case "POST":
            if current != nil { return answer(422, #"{"message":"repository file already exists [path: \#(path)]"}"#) }
            store()
        case "PUT":
            guard let current else { return answer(404, #"{"message":"file does not exist"}"#) }
            if body["sha"] != current.revision {
                return answer(409, #"{"message":"sha does not match [given: \#(body["sha"] ?? ""), expected: \#(current.revision)]"}"#)
            }
            store()
        default:
            answer(405, "{}")
        }
    }

    private static func body(of request: URLRequest) -> Data {
        if let data = request.httpBody { return data }
        guard let stream = request.httpBodyStream else { return Data() }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let n = stream.read(&buffer, maxLength: buffer.count)
            if n <= 0 { break }
            data.append(buffer, count: n)
        }
        return data
    }
}

/// A provider that answers from a list, for the registry.
struct FixedProvider: RepositoryProvider {
    let connection: Connection
    var repos: [RepoRef] = []
    var failure: RepoError?
    func listRepos() async throws -> [RepoRef] {
        if let failure { throw failure }
        return repos
    }
    func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? { nil }
    func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? { nil }
    func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String { "" }
}

@Suite struct ForgejoTests {
    let repo = RepoRef(connection: .codeberg, namespace: ["steff"], name: "tabletop")

    func client(_ token: String, _ connection: Connection = .codeberg) -> ForgejoClient {
        var c = ForgejoClient(connection: connection, token: token)
        c.session = StubForgejo.session
        return c
    }

    @Test func listReposFollowsEveryPage() async throws {
        let repos = try await client("tok-pages").listRepos()
        #expect(repos.count == 107)
        #expect(repos.map(\.name) == StubForgejo.pagedRepos)
        #expect(repos.allSatisfy { $0.connection == .codeberg && $0.owner == "steff" })
        #expect(repos[0].id == "forgejo:codeberg.org/steff/repo-001")
        let pages = StubForgejo.requests { $0.authorization == "token tok-pages" }
        #expect(pages.count == 3)
        #expect(pages.map(\.query) == (1...3).map { "limit=50&page=\($0)" })
        #expect(pages.allSatisfy { $0.host == "codeberg.org" && $0.path == "/api/v1/user/repos" })
    }

    @Test func missingFileIsNil() async throws {
        let token = "tok-missing"
        #expect(try await client(token).readFile(repo, path: "BACKLOG.md") == nil)
        // Read without a ref, so Forgejo serves the default branch; the revision is the blob sha.
        StubForgejo.seed(token: token, path: "BACKLOG.md", text: "# Backlog\n", revision: "blob-1")
        let file = try #require(try await client(token).readFile(repo, path: "BACKLOG.md"))
        #expect(file.text == "# Backlog\n" && file.revision == "blob-1")
        let reads = StubForgejo.requests { $0.authorization == "token \(token)" }
        #expect(reads.count == 2 && reads.allSatisfy { $0.query == nil && $0.path == "/api/v1/repos/steff/tabletop/contents/BACKLOG.md" })
    }

    @Test func createOpenAndSaveOnTheDefaultBranch() async throws {
        let token = "tok-save"
        let provider = try #require(Providers.make(.codeberg, credential: token) as? ForgejoClient)
        var forgejo = provider
        forgejo.session = StubForgejo.session
        let created = try await forgejo.writeFile(repo, path: "BACKLOG.md", text: "# Backlog\n", revision: nil, message: "create")
        let saved = try await forgejo.writeFile(repo, path: "BACKLOG.md", text: "# Backlog\nB-001\n", revision: created, message: "save")
        let back = try #require(try await forgejo.readFile(repo, path: "BACKLOG.md"))
        #expect(back.text == "# Backlog\nB-001\n" && back.revision == saved && saved != created)
        let seen = StubForgejo.requests { $0.authorization == "token \(token)" }
        #expect(seen.map(\.method) == ["POST", "PUT", "GET"])
        #expect(seen.allSatisfy { $0.host == "codeberg.org" && $0.path.hasPrefix("/api/v1/") })
    }

    @Test func deniedWriteIsReadableAndSendsNothingFurther() async throws {
        let token = "tok-readonly"
        var thrown: (any Error)?
        do { _ = try await client(token).writeFile(repo, path: "BACKLOG.md", text: "x", revision: nil, message: "m") } catch { thrown = error }
        let error = try #require(thrown as? RepoError)
        guard case .http(403, let message) = error else { Issue.record("not a 403: \(error)"); return }
        #expect(message.contains("write:repository"))
        let text = error.description(on: .codeberg)
        #expect(text.hasPrefix("Codeberg answered 403: token does not have") && !text.contains("GitHub"))
        let sent = StubForgejo.requests { $0.authorization == "token \(token)" }
        #expect(sent.count == 1)
    }

    @Test func staleRevisionIsAConflictAndNoSecondWrite() async throws {
        let token = "tok-stale"
        StubForgejo.seed(token: token, path: "BACKLOG.md", text: "first\n", revision: "sha-a")
        let forgejo = client(token)
        let read = try #require(try await forgejo.readFile(repo, path: "BACKLOG.md"))
        let theirs = try await forgejo.writeFile(repo, path: "BACKLOG.md", text: "theirs\n", revision: "sha-a", message: "m")
        await #expect(throws: RepoError.conflict) {
            try await forgejo.writeFile(repo, path: "BACKLOG.md", text: "mine\n", revision: read.revision, message: "m")
        }
        // Creating a file someone else created meanwhile is a conflict too.
        await #expect(throws: RepoError.conflict) {
            try await forgejo.writeFile(repo, path: "BACKLOG.md", text: "mine\n", revision: nil, message: "m")
        }
        #expect(StubForgejo.file(token: token, path: "BACKLOG.md")?.text == "theirs\n")
        #expect(StubForgejo.file(token: token, path: "BACKLOG.md")?.revision == theirs)
        // One write per attempt: the client never retries over the newer version.
        let writes = StubForgejo.requests { $0.authorization == "token \(token)" && $0.method != "GET" }
        #expect(writes.map(\.method) == ["PUT", "PUT", "POST"])
    }

    @Test func credentialNeverGoesToAnotherHost() async throws {
        let token = "tok-isolated"
        let elsewhere = [RepoRef(owner: "steff", name: "tabletop"), RepoRef(id: "forgejo:git.example.org/steff/tabletop")!,
                         RepoRef(id: "gitlab:gitlab.com/steff/tabletop")!]
        for other in elsewhere {
            await #expect(throws: RepoError.wrongHost) { try await client(token).readFile(other, path: "BACKLOG.md") }
            await #expect(throws: RepoError.wrongHost) {
                try await client(token).writeFile(other, path: "BACKLOG.md", text: "x", revision: nil, message: "m")
            }
        }
        let leaked = StubForgejo.requests { $0.authorization?.contains(token) == true }
        #expect(leaked.isEmpty)

        // A redirect to another origin is not followed, so the token does not go with it.
        let moved = RepoRef(connection: .codeberg, namespace: ["steff"], name: "moved")
        await #expect(throws: (any Error).self) { try await client(token).readFile(moved, path: "BACKLOG.md") }
        let followed = StubForgejo.requests { $0.host == "elsewhere.example" }
        #expect(followed.isEmpty)
        let sent = StubForgejo.requests { $0.authorization?.contains(token) == true }
        #expect(sent.count == 1 && sent[0].host == "codeberg.org")

        // A self-hosted install under a subpath gets its own API base, and its token stays beneath it.
        let sub = Connection(provider: .forgejo, host: "example.org/forgejo")
        let subRepo = RepoRef(connection: sub, namespace: ["team"], name: "notes")
        #expect(try await client("tok-sub", sub).readFile(subRepo, path: "BACKLOG.md") == nil)
        let subSeen = StubForgejo.requests { $0.authorization == "token tok-sub" }
        #expect(subSeen.count == 1 && subSeen[0].host == "example.org" && subSeen[0].path == "/forgejo/api/v1/repos/team/notes/contents/BACKLOG.md")
        let gate = CredentialGuard(base: try #require(client("x", sub).api))
        #expect(!gate.allows(URL(string: "https://example.org/other/api/v1/user")))
        #expect(!gate.allows(URL(string: "http://example.org/forgejo/api/v1/user")))
    }

    @Test func nonHTTPSOrHostlessAddressIsRefused() async throws {
        for (address, error) in [("http://codeberg.org", ServerAddressError.notHTTPS), ("ftp://codeberg.org", .notHTTPS),
                                 ("https://", .noHost), ("https:///steff", .noHost), ("", .invalid), ("   ", .invalid),
                                 ("https://user:pw@codeberg.org", .credentials), ("https://codeberg.org/?x=1", .query),
                                 ("https://code berg.org", .invalid)] {
            #expect(throws: error, "\(address)") { try HostKind.codeberg.connection(address: address) }
        }
        #expect(try HostKind.codeberg.connection(address: HostKind.codeberg.defaultAddress) == .codeberg)
        for same in ["codeberg.org", "https://Codeberg.org/", " https://codeberg.org/api/v1 ", "https://codeberg.org:443"] {
            #expect(try HostKind.codeberg.connection(address: same) == .codeberg, "\(same)")
        }
        // Provider-neutral: any adapter's kind keeps the port and subpath and drops a pasted API path.
        #expect(try Connection(address: "https://git.example.org:8443/forgejo/api/v1/", provider: .forgejo).host == "git.example.org:8443/forgejo")
        #expect(try Connection(address: "https://gitlab.example.org/gitlab/api/v4", provider: Provider(rawValue: "gitlab")).id == "gitlab:gitlab.example.org/gitlab")

        // A connection without a host never gets as far as a request.
        let hostless = Connection(provider: .forgejo, host: "")
        #expect(client("tok-hostless", hostless).api == nil)
        await #expect(throws: RepoError.wrongHost) { try await client("tok-hostless", hostless).listRepos() }
        let hostlessSent = StubForgejo.requests { $0.authorization == "token tok-hostless" }
        #expect(hostlessSent.isEmpty)
    }

    @Test func untrustedCertificateIsReadable() async throws {
        let selfSigned = Connection(provider: .forgejo, host: "selfsigned.example")
        let other = RepoRef(connection: selfSigned, namespace: ["steff"], name: "tabletop")
        await #expect(throws: RepoError.untrustedCertificate(host: "selfsigned.example")) {
            try await client("tok-cert", selfSigned).readFile(other, path: "BACKLOG.md")
        }
        #expect(RepoError.untrustedCertificate(host: "selfsigned.example").description(on: selfSigned)
            == "The certificate of selfsigned.example could not be verified, so Tabletop sent nothing to it.")
        #expect(await client("tok-cert", selfSigned).checkToken() == .failed(.untrustedCertificate(host: "selfsigned.example")))
    }

    @Test func errorTextsNameTheirService() {
        let all: [RepoError] = [.noToken, .unauthorized, .notFound, .conflict, .rateLimited, .http(500, "boom"), .badResponse,
                                .wrongHost, .unsupported(Connection(provider: Provider(rawValue: "gitlab"), host: "gitlab.com"))]
        for e in all {
            #expect(!e.description(on: .codeberg).contains("GitHub"), "\(e)")
        }
        #expect(RepoError.unauthorized.description(on: .codeberg)
            == "Codeberg did not accept your token. It may have expired, been revoked or mistyped. Add a new one in Settings.")
        #expect(ForgejoClient.error(status: 401, message: "token is required") == .unauthorized)
        #expect(RepoError.notFound.description(on: Connection(provider: .forgejo, host: "git.example.org")) == "Not found on Forgejo, or the token has no access to it.")

        // github.com, word for word as before.
        let before = [
            "Add a GitHub token in Settings first.",
            "GitHub did not accept your token. It may have expired, been revoked or mistyped. Add a new one in Settings.",
            "Not found on GitHub, or the token has no access to it.",
            "The file changed on GitHub since it was loaded.",
            "GitHub is asking the app to slow down. Wait a minute, then try again.",
            "GitHub answered 500: boom",
            "GitHub sent an answer the app could not read.",
            "Tabletop refused to send a token to a server it does not belong to.",
            "This version of Tabletop cannot open repos on gitlab.com yet.",
        ]
        #expect(all.map(\.errorDescription) == before)
        #expect(all.map { $0.description(on: .gitHub) } == before)
    }

    @Test func addingACodebergConnectionKeepsItsOwnCredential() {
        let keychain = FakeSecrets(["github-token": "ghp_mine"])
        let credentials = Credentials(store: keychain)
        var list = ConnectionList()
        let codeberg = try! HostKind.codeberg.connection(address: "https://codeberg.org")
        list.add(codeberg, credential: " cb-secret \n", in: credentials)
        #expect(keychain.all == ["github-token": "ghp_mine", "token:forgejo:codeberg.org": "cb-secret"])
        #expect(!keychain.writes.contains("github-token"))

        let other = Connection(provider: .forgejo, host: "git.example.org")
        list.add(other, credential: "other-secret", in: credentials)
        list.add(codeberg, credential: "cb-secret", in: credentials)
        // On the device: ids only, never a token.
        #expect(list.ids == ["forgejo:codeberg.org", "forgejo:git.example.org"])
        #expect(!list.ids.joined().contains("secret"))
        #expect(ConnectionList(ids: list.ids) == list)
        // github.com is never in the list, and garbage does not parse.
        #expect(ConnectionList(ids: ["github:github.com", "nonsense", "forgejo:codeberg.org", "forgejo:codeberg.org"]).ids == ["forgejo:codeberg.org"])

        list.remove(codeberg, in: credentials)
        #expect(list.ids == ["forgejo:git.example.org"])
        #expect(keychain.all == ["github-token": "ghp_mine", "token:forgejo:git.example.org": "other-secret"])
        #expect(!keychain.writes.contains("github-token"))
    }

    @Test func availableReposComeFromEveryConnectedService() async throws {
        let gitHubRepo = RepoRef(owner: "CoachSteff", name: "tabletop")
        let codebergRepo = RepoRef(connection: .codeberg, namespace: ["steff"], name: "notes")
        let broken = Connection(provider: .forgejo, host: "git.example.org")
        let unset = Connection(provider: .forgejo, host: "nokey.example.org")
        let keychain = FakeSecrets(["github-token": "g", "token:forgejo:codeberg.org": "c", "token:forgejo:git.example.org": "b"])
        let list = ConnectionList(ids: [Connection.codeberg.id, broken.id, unset.id])
        let registry = ProviderRegistry(credentials: Credentials(store: keychain), list: list) { connection, _ -> (any RepositoryProvider)? in
            switch connection {
            case .gitHub: FixedProvider(connection: connection, repos: [gitHubRepo])
            case .codeberg: FixedProvider(connection: connection, repos: [codebergRepo])
            default: FixedProvider(connection: connection, failure: .unauthorized)
            }
        }
        #expect(registry.connected == [.gitHub, .codeberg, broken])
        let (repos, failures) = await registry.availableRepos()
        #expect(repos == [codebergRepo, gitHubRepo])
        #expect(failures.count == 1 && failures[0].connection == broken)

        // Following the Codeberg repo stores its full id, and settings.json puts it in otherRepos.
        let followed = [gitHubRepo, codebergRepo].map(\.id)
        #expect(followed == ["CoachSteff/tabletop", "forgejo:codeberg.org/steff/notes"])
        let json = SharedSettings(repos: followed).json
        let object = try #require(try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: [String]])
        #expect(object == ["repos": ["CoachSteff/tabletop"], "otherRepos": ["forgejo:codeberg.org/steff/notes"]])
        #expect(try SharedSettings(json: json).repos.compactMap(RepoRef.init(id:)) == [gitHubRepo, codebergRepo])

        // A GitHub-only user: just github.com, as before; with nothing connected, the missing GitHub token.
        let gitHubOnly = ProviderRegistry(credentials: Credentials(store: FakeSecrets(["github-token": "g"])), list: ConnectionList())
        #expect(gitHubOnly.connected == [.gitHub])
        #expect((try? gitHubOnly.provider(for: .gitHub)) is GitHubClient)
        let none = await ProviderRegistry(credentials: Credentials(store: FakeSecrets()), list: ConnectionList()).availableRepos()
        #expect(none.repos.isEmpty && (none.failures.first?.error as? RepoError) == .noToken && none.failures.first?.connection == .gitHub)
    }

    @Test func codebergTokenCheckNamesTheAccount() async {
        let check = await client("tok-check").checkToken()
        #expect(check == .valid(login: "steff", repos: [repo]))
        // Its own token: the denied-write test counts every request made with "tok-readonly".
        #expect(await client("tok-readonly-check").checkToken() == .valid(login: "steff", repos: [repo]))
    }
}
