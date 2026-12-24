import Foundation
import Testing
@testable import TabletopKit

/// A GitHub-shaped server in memory: files per token (so tests side by side never share state),
/// blob revisions that move on every write, and a log of every request that reached it.
final class StubForge: URLProtocol, @unchecked Sendable {
    struct Seen: Sendable { let host: String; let method: String; let path: String; let authorization: String? }
    nonisolated(unsafe) private static var files: [String: [String: (text: String, revision: String)]] = [:]
    nonisolated(unsafe) private static var seen: [Seen] = []
    nonisolated(unsafe) private static var counter = 0
    private static let lock = NSLock()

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
        config.protocolClasses = [StubForge.self]
        return URLSession(configuration: config)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let url = request.url!
        let auth = request.value(forHTTPHeaderField: "Authorization")
        let token = auth?.replacingOccurrences(of: "Bearer ", with: "") ?? ""
        let method = request.httpMethod ?? "GET"
        Self.lock.withLock { Self.seen.append(Seen(host: url.host ?? "", method: method, path: url.path, authorization: auth)) }
        func answer(_ status: Int, _ body: String) {
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: [:])!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(body.utf8))
            client?.urlProtocolDidFinishLoading(self)
        }
        if url.path.hasSuffix("/moved/contents/BACKLOG.md") {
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
        // A repo the token cannot see: GitHub answers 404 for everything in it, and for the repo itself.
        if url.path.contains("/steff/hidden") { return answer(404, #"{"message":"Not Found"}"#) }
        // Every repo is private, but for the ones named after what the answer should be.
        if method == "GET", url.path.hasPrefix("/repos/"), url.path.split(separator: "/").count == 3 {
            switch url.lastPathComponent {
            case "public": return answer(200, #"{"private":false}"#)
            case "silent": return answer(200, "{}")
            default: return answer(200, #"{"private":true}"#)
            }
        }
        guard let range = url.path.range(of: "/contents/") else { return answer(404, #"{"message":"Not Found"}"#) }
        let path = String(url.path[range.upperBound...])
        switch method {
        case "GET":
            guard let file = Self.file(token: token, path: path) else { return answer(404, #"{"message":"Not Found"}"#) }
            answer(200, #"{"content":"\#(Data(file.text.utf8).base64EncodedString())","sha":"\#(file.revision)"}"#)
        case "PUT":
            let body = (try? JSONSerialization.jsonObject(with: Self.body(of: request))) as? [String: String] ?? [:]
            let current = Self.file(token: token, path: path)
            if let current, body["sha"] != current.revision {
                return answer(409, #"{"message":"\#(path) does not match \#(body["sha"] ?? "")"}"#)
            }
            // Without the file GitHub ignores the sha and creates it, whatever the sha says (B-180).
            guard let content = body["content"], let bytes = Data(base64Encoded: content) else { return answer(422, "{}") }
            let revision = Self.lock.withLock { Self.counter += 1; return "rev-\(Self.counter)" }
            Self.seed(token: token, path: path, text: String(decoding: bytes, as: UTF8.self), revision: revision)
            answer(current == nil ? 201 : 200, #"{"content":{"sha":"\#(revision)"}}"#)
        default:
            answer(405, "{}")
        }
    }

    /// URLSession hands a protocol the body as a stream, not as `httpBody`.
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

/// The Keychain, as a dictionary that also counts writes.
final class FakeSecrets: SecretStore, @unchecked Sendable {
    private var items: [String: String]
    private(set) var writes: [String] = []
    private let lock = NSLock()

    init(_ items: [String: String] = [:]) { self.items = items }

    func secret(account: String) -> String? { lock.withLock { items[account] } }
    func setSecret(_ secret: String?, account: String) {
        lock.withLock {
            writes.append(account)
            items[account] = secret
        }
    }
    var all: [String: String] { lock.withLock { items } }
}

@Suite struct ConnectionTests {
    let gitHubCom = RepoRef(owner: "CoachSteff", name: "tabletop")
    let enterprise = RepoRef(id: "github:ghe.example.com/CoachSteff/tabletop")!
    let gitLab = RepoRef(id: "gitlab:gitlab.com/CoachSteff/tabletop")!

    func client(_ token: String, _ connection: Connection = .gitHub) -> GitHubClient {
        var c = GitHubClient(connection: connection, token: token)
        c.session = StubForge.session
        return c
    }

    @Test func identicalRepoNamesOnDifferentHostsStayDistinct() throws {
        let all = [gitHubCom, enterprise, gitLab]
        #expect(Set(all).count == 3)
        #expect(Set(all.map(\.id)).count == 3)
        #expect(all.allSatisfy { $0.fullName == "CoachSteff/tabletop" })
        #expect(enterprise.provider == .github && enterprise.host == "ghe.example.com")
        #expect(gitLab.provider.rawValue == "gitlab")

        var settings = SharedSettings()
        settings.repos = all.map(\.id)
        let back = try SharedSettings(json: settings.json).repos.compactMap(RepoRef.init(id:))
        #expect(Set(back) == Set(all))

        let doc = BacklogDocument(parsing: """
        ## Blocked
        ### B-001 Wait  `P2`
        - Waiting on: Steff, which one?
        """)
        let questions = WaitingOnMe.gather(all.map { (repo: $0, document: doc) }, name: "Steff")
        #expect(questions.count == 3 && Set(questions.map(\.id)).count == 3)
    }

    @Test func nestedNamespacesRoundTripThroughCodableAndSettings() throws {
        let nested = try #require(RepoRef(id: "gitlab:gitlab.example.org:8443/a/b/c"))
        #expect(nested.namespace == ["a", "b"] && nested.name == "c" && nested.owner == "a/b")
        #expect(nested.host == "gitlab.example.org:8443")
        let subpath = RepoRef(connection: Connection(provider: Provider(rawValue: "forgejo"), host: "example.org/git"),
                              namespace: ["team"], name: "notes")
        #expect(subpath.id == "forgejo:example.org%2Fgit/team/notes")

        let repos = [gitHubCom, nested, subpath, enterprise]
        let data = try JSONEncoder().encode(repos)
        #expect(try JSONDecoder().decode([RepoRef].self, from: data) == repos)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        #expect(String(decoding: try encoder.encode(gitHubCom), as: UTF8.self) == #""CoachSteff/tabletop""#)

        let json = SharedSettings(repos: repos.map(\.id)).json
        #expect(try SharedSettings(json: json).repos.compactMap(RepoRef.init(id:)) == repos)

        // A GitHub repo has exactly one owner; nonsense is refused rather than guessed.
        #expect(RepoRef(id: "a/b/c") == nil)
        #expect(RepoRef(id: "gitlab:gitlab.com/onlyname") == nil)
        #expect(RepoRef(id: "gitlab:gitlab.com/a//c") == nil)
    }

    @Test func existingGitHubSettingsAndFollowedReposMigrateWithoutLoss() throws {
        // What UserDefaults (`followed`, `followedBase`, `settingsRepo`) and settings.json hold before B-052.
        let stored = ["CoachSteff/tabletop", "CS-Workx/website", "CoachSteff/Notes.v2", "some-org/repo_with-dash"]
        let repos = stored.compactMap(RepoRef.init(id:))
        #expect(repos.count == stored.count)
        #expect(repos.allSatisfy { $0.connection == .gitHub && $0.namespace.count == 1 })
        #expect(repos.map(\.id) == stored)
        #expect(repos[0] == RepoRef(owner: "CoachSteff", name: "tabletop"))
        // The long form of a github.com id means the same repo and stores as the old form.
        #expect(RepoRef(id: "github:github.com/CoachSteff/tabletop")?.id == "CoachSteff/tabletop")

        // The old synthesised Codable form decodes to the same repo.
        let old = #"[{"owner":"CoachSteff","name":"tabletop"}]"#
        #expect(try JSONDecoder().decode([RepoRef].self, from: Data(old.utf8)) == [repos[0]])

        // Today's settings file is rewritten byte for byte: no new key, nothing dropped.
        let file = SharedSettingsPreserveTests.withAutopilot
        var settings = try SharedSettings(json: file)
        #expect(settings.repos == ["CoachSteff/tabletop"])
        #expect(settings.json == file)
        settings.repos = settings.repos.compactMap(RepoRef.init(id:)).map(\.id)
        #expect(settings.json == file)
    }

    @Test func unknownSyncKeysSurviveWithReposElsewhere() throws {
        var settings = try SharedSettings(json: SharedSettingsPreserveTests.withAutopilot)
        settings.repos += [gitLab.id, "codeberg:codeberg.org/a/b"]
        let written = settings.json
        let object = try #require(try JSONSerialization.jsonObject(with: Data(written.utf8)) as? [String: Any])
        #expect(object["theme"] as? String == "dark")
        #expect((object["autopilot"] as? [String: Any])?["workdir"] as? String == "~/Developer/tabletop")
        // A version from before B-052 reads only `repos`: it sees github.com ids and nothing it would drop.
        #expect(object["repos"] as? [String] == ["CoachSteff/tabletop"])
        #expect(object["otherRepos"] as? [String] == [gitLab.id, "codeberg:codeberg.org/a/b"])

        // Such a version rewrites `repos` and keeps `otherRepos` as an unknown key; this one reads both back.
        let reread = try SharedSettings(json: written)
        #expect(reread.repos == ["CoachSteff/tabletop", gitLab.id, "codeberg:codeberg.org/a/b"])
        #expect(reread.json == written)
        // A provider this version has no adapter for still parses, so it is never dropped on a rewrite.
        #expect(reread.repos.compactMap(RepoRef.init(id:)).count == 3)
        #expect(Providers.make(Connection(provider: Provider(rawValue: "codeberg"), host: "codeberg.org"), credential: "x") == nil)

        #expect(throws: SharedSettingsError.badRepos) { try SharedSettings(json: #"{"otherRepos": "gitlab:x/a/b"}"#) }
    }

    @Test func staleRevisionIsAConflictAndOverwritesNothing() async throws {
        let token = "tok-conflict"
        StubForge.seed(token: token, path: "BACKLOG.md", text: "first\n", revision: "rev-a")
        let github = client(token)
        let read = try #require(try await github.readFile(gitHubCom, path: "BACKLOG.md"))
        #expect(read.text == "first\n" && read.revision == "rev-a")

        // Another device saves in between.
        let theirs = try await github.writeFile(gitHubCom, path: "BACKLOG.md", text: "theirs\n", revision: "rev-a", message: "m")
        await #expect(throws: RepoError.conflict) {
            try await github.writeFile(gitHubCom, path: "BACKLOG.md", text: "mine\n", revision: read.revision, message: "m")
        }
        // Creating a file someone else created meanwhile is a conflict too.
        await #expect(throws: RepoError.conflict) {
            try await github.writeFile(gitHubCom, path: "BACKLOG.md", text: "mine\n", revision: nil, message: "m")
        }
        #expect(StubForge.file(token: token, path: "BACKLOG.md")?.text == "theirs\n")
        #expect(StubForge.file(token: token, path: "BACKLOG.md")?.revision == theirs)
    }

    @Test func savesGoThroughTheProtocolAgainstAStub() async throws {
        let token = "tok-save"
        let provider: any RepositoryProvider = try #require(Providers.make(.gitHub, credential: token).map {
            var c = $0 as! GitHubClient
            c.session = StubForge.session
            return c
        })
        #expect(try await provider.readFile(gitHubCom, path: "BACKLOG.md") == nil)
        let created = try await provider.writeFile(gitHubCom, path: "BACKLOG.md", text: "# Backlog\n", revision: nil, message: "create")
        let saved = try await provider.writeFile(gitHubCom, path: "BACKLOG.md", text: "# Backlog\nB-001\n", revision: created, message: "save")
        #expect(saved != created)
        let back = try #require(try await provider.readFile(gitHubCom, path: "BACKLOG.md"))
        #expect(back.text == "# Backlog\nB-001\n" && back.revision == saved)
        // Every request went to the GitHub API, with this token.
        let seen = StubForge.requests { $0.authorization == "Bearer \(token)" }
        #expect(seen.count == 5 && seen.allSatisfy { $0.host == "api.github.com" })
    }

    @Test func credentialsAreNeverSentToADifferentHost() async throws {
        let token = "tok-isolated"
        // A github.com token is refused for a repo on another host, same provider or not, before any request.
        for repo in [enterprise, gitLab] {
            await #expect(throws: RepoError.wrongHost) { try await client(token).readFile(repo, path: "BACKLOG.md") }
            await #expect(throws: RepoError.wrongHost) {
                try await client(token).writeFile(repo, path: "BACKLOG.md", text: "x", revision: nil, message: "m")
            }
        }
        let leaked = StubForge.requests { $0.authorization?.contains(token) == true }
        #expect(leaked.isEmpty)

        // An Enterprise connection's token goes to its own host only.
        let ghe = "tok-ghe"
        _ = try await client(ghe, enterprise.connection).readFile(enterprise, path: "BACKLOG.md")
        let gheSeen = StubForge.requests { $0.authorization == "Bearer \(ghe)" }
        #expect(gheSeen.count == 1 && gheSeen[0].host == "ghe.example.com" && gheSeen[0].path.hasPrefix("/api/v3/"))

        // A redirect to another origin is not followed, so the token does not go with it.
        let moved = RepoRef(owner: "CoachSteff", name: "moved")
        await #expect(throws: (any Error).self) { try await client(token).readFile(moved, path: "BACKLOG.md") }
        let followed = StubForge.requests { $0.host == "elsewhere.example" }
        #expect(followed.isEmpty)

        // The gate itself: only https on the API base's own origin, beneath its path.
        let gate = CredentialGuard(base: URL(string: "https://api.github.com")!)
        #expect(gate.allows(URL(string: "https://api.github.com/user")))
        #expect(gate.allows(URL(string: "https://API.github.com/repos/a/b/contents/x")))
        for bad in ["http://api.github.com/user", "https://api.github.com.evil.example/user", "https://evil.example/api.github.com",
                    "https://api.github.com:8443/user", "https://github.com/user", "https://uploads.github.com/x"] {
            #expect(!gate.allows(URL(string: bad)), "\(bad)")
            #expect(throws: RepoError.wrongHost) { try gate.authorize(URLRequest(url: URL(string: bad)!), with: "Bearer \(token)") }
        }
        let redirects = RedirectGate(guard: gate)
        let task = URLSession.shared.dataTask(with: URL(string: "https://api.github.com/user")!)
        let hop = HTTPURLResponse(url: URL(string: "https://api.github.com/user")!, statusCode: 301, httpVersion: nil, headerFields: nil)!
        let within = URLRequest(url: URL(string: "https://api.github.com/repositories/1/contents/BACKLOG.md")!)
        #expect(await redirects.urlSession(.shared, task: task, willPerformHTTPRedirection: hop, newRequest: within) == within)
        let away = URLRequest(url: URL(string: "https://elsewhere.example/steal")!)
        #expect(await redirects.urlSession(.shared, task: task, willPerformHTTPRedirection: hop, newRequest: away) == nil)

        let sub = CredentialGuard(base: URL(string: "https://ghe.example.com/api/v3")!)
        #expect(sub.allows(URL(string: "https://ghe.example.com/api/v3/user")))
        #expect(!sub.allows(URL(string: "https://ghe.example.com/api/v3x/user")))
        #expect(!sub.allows(URL(string: "https://ghe.example.com/login")))
    }

    @Test func existingKeychainTokenKeepsWorkingWithoutPastingAgain() {
        // The one Keychain item from before B-052: service be.csworkx.tabletop, account github-token.
        let keychain = FakeSecrets(["github-token": "ghp_fromBeforeTheUpdate"])
        let credentials = Credentials(store: keychain)
        #expect(credentials.credential(for: .gitHub) == "ghp_fromBeforeTheUpdate")
        #expect(keychain.writes.isEmpty)
        // That token belongs to github.com alone.
        #expect(credentials.credential(for: enterprise.connection) == nil)
        #expect(credentials.credential(for: gitLab.connection) == nil)
        // And it builds the adapter for github.com repos.
        let provider = Providers.make(gitHubCom.connection, credential: credentials.credential(for: gitHubCom.connection)!)
        #expect((provider as? GitHubClient)?.token == "ghp_fromBeforeTheUpdate")
    }

    @Test func credentialsStayPerConnection() {
        let keychain = FakeSecrets(["github-token": "ghp_old"])
        let credentials = Credentials(store: keychain)
        credentials.setCredential("glpat-new", for: gitLab.connection)
        credentials.setCredential(" ghe-token \n", for: enterprise.connection)
        #expect(keychain.all == ["github-token": "ghp_old", "token:gitlab:gitlab.com": "glpat-new",
                                 "token:github:ghe.example.com": "ghe-token"])
        credentials.setCredential(nil, for: gitLab.connection)
        #expect(credentials.credential(for: gitLab.connection) == nil)
        #expect(credentials.credential(for: .gitHub) == "ghp_old")
        #expect(credentials.credential(for: enterprise.connection) == "ghe-token")
    }

    /// B-064: a copy often carries a line break; a paste of nothing else is no token at all.
    @Test func pastedTokenLosesOnlyWhatSurroundsIt() {
        #expect(Credentials.cleaned("dummy-token\n") == "dummy-token")
        #expect(Credentials.cleaned(" \t\r\ndummy-token \r\n") == "dummy-token")
        #expect(Credentials.cleaned("dummy-token") == "dummy-token")
        #expect(Credentials.cleaned("\n \n").isEmpty)
    }

    /// B-060: any connection opens the repo list; with none left it is the setup again.
    @Test func startScreenFollowsTheConnections() {
        let credentials = Credentials(store: FakeSecrets())
        var list = ConnectionList()
        #expect(StartScreen(hasGitHubToken: false, connections: list) == .setup)
        #expect(StartScreen(hasGitHubToken: true, connections: list) == .repos)
        list.add(gitLab.connection, credential: "glpat-start", in: credentials)
        #expect(StartScreen(hasGitHubToken: false, connections: list) == .repos)
        #expect(StartScreen(hasGitHubToken: true, connections: list) == .repos)
        list.remove(gitLab.connection, in: credentials)
        #expect(StartScreen(hasGitHubToken: false, connections: list) == .setup)
    }
}
