import Foundation
import Testing
@testable import TabletopKit

/// A GitLab-shaped server in memory, for any host: files per token and project (so tests side by
/// side never share state), commit ids that move on every write, and a log of every request.
final class StubLab: URLProtocol, @unchecked Sendable {
    struct Seen: Sendable {
        let host: String; let method: String; let path: String; let query: String; let authorization: String?; let body: String
    }
    nonisolated(unsafe) private static var files: [String: (text: String, revision: String)] = [:]
    nonisolated(unsafe) private static var seen: [Seen] = []
    nonisolated(unsafe) private static var counter = 0
    private static let lock = NSLock()
    static let branch = "trunk"

    private static func key(_ token: String, _ project: String, _ path: String) -> String { "\(token) \(project) \(path)" }
    static func seed(token: String, project: String, path: String, text: String, revision: String) {
        lock.withLock { files[key(token, project, path)] = (text, revision) }
    }
    static func file(token: String, project: String, path: String) -> (text: String, revision: String)? {
        lock.withLock { files[key(token, project, path)] }
    }
    static func requests(where match: (Seen) -> Bool) -> [Seen] {
        lock.withLock { seen.filter(match) }
    }
    static var session: URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubLab.self]
        return URLSession(configuration: config)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let url = request.url!
        let parts = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        let path = parts.percentEncodedPath
        let query = parts.queryItems ?? []
        let auth = request.value(forHTTPHeaderField: "Authorization")
        let token = auth?.replacingOccurrences(of: "Bearer ", with: "") ?? ""
        let method = request.httpMethod ?? "GET"
        let bodyData = Self.body(of: request)
        Self.lock.withLock {
            Self.seen.append(Seen(host: url.host ?? "", method: method, path: path, query: parts.percentEncodedQuery ?? "",
                                  authorization: auth, body: String(decoding: bodyData, as: UTF8.self)))
        }
        func answer(_ status: Int, _ body: String, headers: [String: String] = [:]) {
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: headers)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(body.utf8))
            client?.urlProtocolDidFinishLoading(self)
        }
        if url.host == "badcert.example" {
            client?.urlProtocol(self, didFailWithError: URLError(.serverCertificateUntrusted))
            return
        }
        guard let api = path.range(of: "/api/v4") else { return answer(404, #"{"message":"404 Not Found"}"#) }
        let route = path[api.upperBound...]
        if token.hasPrefix("tok-visibility-") {
            return answer(200, #"{"visibility":"\#(token.dropFirst("tok-visibility-".count))"}"#)
        }

        if route == "/projects" {
            guard query.contains(where: { $0.name == "membership" && $0.value == "true" }) else { return answer(400, "{}") }
            let page = Int(query.first { $0.name == "page" }?.value ?? "1") ?? 1
            func projects(_ names: [String]) -> String {
                "[" + names.map { #"{"id":1,"path_with_namespace":"\#($0)","default_branch":"trunk"}"# }.joined(separator: ",") + "]"
            }
            if token == "tok-evil-link" {
                return answer(200, projects(["a/one"]), headers: ["Link": #"<https://evil.example/api/v4/projects?membership=true&page=2>; rel="next""#])
            }
            switch page {
            // Page 1 names the next page in x-next-page, page 2 only in a Link header, page 3 ends it.
            case 1: return answer(200, projects(["CoachSteff/tabletop", "a/b/c/proj"]),
                                  headers: ["x-next-page": "2", "x-page": "1"])
            case 2:
                var next = parts
                next.queryItems = query.filter { $0.name != "page" } + [URLQueryItem(name: "page", value: "3")]
                return answer(200, projects(["team/notes", "big-org/sub/site"]),
                              headers: ["Link": #"<\#(next.url!.absoluteString)>; rel="next", <\#(url.absoluteString)>; rel="first""#])
            case 3: return answer(200, projects(["z/last"]), headers: ["x-next-page": "", "x-page": "3"])
            default: return answer(200, "[]")
            }
        }

        if route == "/user" { return answer(200, #"{"id":1,"username":"steff","name":"Steff"}"#) }
        if route == "/personal_access_tokens/self" {
            let scopes = token == "tok-read-api" ? #"["read_api","read_repository"]"# : #"["api"]"#
            return answer(200, #"{"id":9,"name":"Tabletop","scopes":\#(scopes),"active":true}"#)
        }

        let segments = route.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        // "", "projects", <encoded project>, ["repository", "files", <encoded path>]
        guard segments.count >= 3, segments[1] == "projects" else { return answer(404, #"{"message":"404 Not Found"}"#) }
        let project = segments[2]
        guard !project.contains("/"), let projectName = project.removingPercentEncoding else { return answer(404, "{}") }
        if projectName == "team/moved" {
            var away = URLRequest(url: URL(string: "https://elsewhere.example/steal")!)
            away.allHTTPHeaderFields = request.allHTTPHeaderFields
            let response = HTTPURLResponse(url: url, statusCode: 302, httpVersion: nil,
                                           headerFields: ["Location": "https://elsewhere.example/steal"])!
            client?.urlProtocol(self, wasRedirectedTo: away, redirectResponse: response)
            let client = client
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.2) {
                client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
            }
            return
        }
        // A project the token cannot see.
        if projectName == "steff/hidden" { return answer(404, #"{"message":"404 Project Not Found"}"#) }
        if segments.count == 3 {
            return answer(200, #"{"id":7,"path_with_namespace":"\#(projectName)","default_branch":"\#(Self.branch)"}"#)
        }
        guard segments.count == 6, segments[3] == "repository", segments[4] == "files",
              let filePath = segments[5].removingPercentEncoding else { return answer(404, "{}") }
        let current = Self.file(token: token, project: projectName, path: filePath)
        switch method {
        case "GET":
            guard query.first(where: { $0.name == "ref" })?.value == Self.branch, let current else {
                return answer(404, #"{"message":"404 File Not Found"}"#)
            }
            let content = Data(current.text.utf8).base64EncodedString()
            return answer(200, #"{"file_path":"\#(filePath)","encoding":"base64","content":"\#(content)","ref":"trunk","last_commit_id":"\#(current.revision)","blob_id":"b"}"#)
        case "POST", "PUT":
            if token == "tok-denied" { return answer(403, #"{"message":"403 Forbidden"}"#) }
            let body = (try? JSONSerialization.jsonObject(with: bodyData)) as? [String: String] ?? [:]
            guard body["branch"] == Self.branch, body["encoding"] == "base64",
                  let content = body["content"], let bytes = Data(base64Encoded: content) else { return answer(400, #"{"message":"bad"}"#) }
            if method == "POST", current != nil { return answer(400, #"{"message":"A file with this name already exists"}"#) }
            if method == "PUT" {
                guard let current else { return answer(400, #"{"message":"A file with this name doesn't exist"}"#) }
                if let last = body["last_commit_id"], last != current.revision {
                    return answer(400, #"{"message":"You are attempting to update a file that has changed since you started editing it."}"#)
                }
            }
            let revision = Self.lock.withLock { Self.counter += 1; return "commit-\(Self.counter)" }
            Self.seed(token: token, project: projectName, path: filePath, text: String(decoding: bytes, as: UTF8.self), revision: revision)
            if token == "tok-race" {
                // Another device saves in the moment between this write and its read-back.
                let foreign = Self.lock.withLock { Self.counter += 1; return "commit-\(Self.counter)" }
                Self.seed(token: token, project: projectName, path: filePath, text: "foreign\n", revision: foreign)
            }
            return answer(method == "POST" ? 201 : 200, #"{"file_path":"\#(filePath)","branch":"trunk"}"#)
        default:
            return answer(405, "{}")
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

@Suite struct GitLabTests {
    let gitLabCom = Connection.gitLabCom
    let tabletop = RepoRef(id: "gitlab:gitlab.com/CoachSteff/tabletop")!

    func client(_ token: String, _ connection: Connection = Connection.gitLabCom) -> GitLabClient {
        var c = GitLabClient(connection: connection, token: token)
        c.session = StubLab.session
        return c
    }

    @Test func listingFollowsPaginationAcrossThreePages() async throws {
        let token = "tok-pages"
        let repos = try await client(token).listRepos()
        #expect(repos.map(\.fullName) == ["a/b/c/proj", "big-org/sub/site", "CoachSteff/tabletop", "team/notes", "z/last"])
        #expect(repos.allSatisfy { $0.connection == gitLabCom })
        let seen = StubLab.requests { $0.authorization == "Bearer \(token)" }
        #expect(seen.count == 3)
        #expect(seen.allSatisfy { $0.host == "gitlab.com" && $0.path == "/api/v4/projects" && $0.query.contains("membership=true") })
        #expect(seen.map { $0.query.contains("&page=") } == [false, true, true])
    }

    @Test func nestedGroupsBecomeTheNamespaceAndSurviveAnIdRoundTrip() async throws {
        let token = "tok-nested"
        let nested = try #require(try await client(token).listRepos().first { $0.name == "proj" })
        #expect(nested.namespace == ["a", "b", "c"] && nested.owner == "a/b/c")
        #expect(nested.id == "gitlab:gitlab.com/a/b/c/proj")
        #expect(RepoRef(id: nested.id) == nested)
        #expect(try SharedSettings(json: SharedSettings(repos: [nested.id]).json).repos.compactMap(RepoRef.init(id:)) == [nested])

        // The project travels as one URL-encoded segment.
        StubLab.seed(token: token, project: "a/b/c/proj", path: "BACKLOG.md", text: "# Nested\n", revision: "c1")
        let read = try #require(try await client(token).readFile(nested, path: "BACKLOG.md"))
        #expect(read.text == "# Nested\n" && read.revision == "c1")
        let paths = StubLab.requests { $0.authorization == "Bearer \(token)" }.map(\.path)
        #expect(paths.contains("/api/v4/projects/a%2Fb%2Fc%2Fproj"))
        #expect(paths.contains("/api/v4/projects/a%2Fb%2Fc%2Fproj/repository/files/BACKLOG.md"))
    }

    @Test func missingFileReadsAsNilOnTheDefaultBranch() async throws {
        let token = "tok-missing"
        #expect(try await client(token).readFile(tabletop, path: "BACKLOG.md") == nil)
        let file = StubLab.requests { $0.authorization == "Bearer \(token)" && $0.path.contains("/repository/files/") }
        #expect(file.count == 1 && file[0].query == "ref=trunk")
    }

    @Test func deniedWriteIsA403WithAGitLabMessage() async throws {
        let token = "tok-denied"
        let error = await #expect(throws: RepoError.self) {
            try await client(token).writeFile(tabletop, path: "BACKLOG.md", text: "x\n", revision: nil, message: "create")
        }
        #expect(error == .http(403, "403 Forbidden"))
        let text = try #require(error).description(on: gitLabCom)
        #expect(text == "GitLab answered 403: 403 Forbidden")
        #expect(StubLab.file(token: token, project: "CoachSteff/tabletop", path: "BACKLOG.md") == nil)
    }

    @Test func staleWriteIsAConflictAndNothingIsWrittenTwice() async throws {
        let token = "tok-stale"
        let gitlab = client(token)
        let created = try await gitlab.writeFile(tabletop, path: "BACKLOG.md", text: "first\n", revision: nil, message: "create")
        let read = try #require(try await gitlab.readFile(tabletop, path: "BACKLOG.md"))
        #expect(read.text == "first\n" && read.revision == created)

        // Another device saves in between.
        let theirs = try await gitlab.writeFile(tabletop, path: "BACKLOG.md", text: "theirs\n", revision: created, message: "m")
        await #expect(throws: RepoError.conflict) {
            try await gitlab.writeFile(tabletop, path: "BACKLOG.md", text: "mine\n", revision: read.revision, message: "m")
        }
        // Creating a file someone else created meanwhile is a conflict too.
        await #expect(throws: RepoError.conflict) {
            try await gitlab.writeFile(tabletop, path: "BACKLOG.md", text: "mine\n", revision: nil, message: "m")
        }
        #expect(StubLab.file(token: token, project: "CoachSteff/tabletop", path: "BACKLOG.md")?.text == "theirs\n")
        #expect(StubLab.file(token: token, project: "CoachSteff/tabletop", path: "BACKLOG.md")?.revision == theirs)
        let mine = Data("mine\n".utf8).base64EncodedString()
        let writes = StubLab.requests { $0.authorization == "Bearer \(token)" && $0.body.contains(mine) }
        #expect(writes.map(\.method) == ["PUT", "POST"])
        #expect(writes[0].body.contains(#""last_commit_id":"\#(created)""#))
        #expect(RepoError.conflict.description(on: gitLabCom) == "The file changed on GitLab since it was loaded.")
    }

    @Test func createOpenAndSaveThroughTheProtocol() async throws {
        let token = "tok-roundtrip"
        let provider: any RepositoryProvider = try #require(Providers.make(gitLabCom, credential: token).map {
            var c = $0 as! GitLabClient
            c.session = StubLab.session
            return c
        })
        #expect(try await provider.readFile(tabletop, path: "BACKLOG.md") == nil)
        let created = try await provider.writeFile(tabletop, path: "BACKLOG.md", text: "# Backlog\n", revision: nil, message: "create")
        let saved = try await provider.writeFile(tabletop, path: "BACKLOG.md", text: "# Backlog\nB-001\n", revision: created, message: "save")
        #expect(saved != created)
        let back = try #require(try await provider.readFile(tabletop, path: "BACKLOG.md"))
        #expect(back.text == "# Backlog\nB-001\n" && back.revision == saved)
        let writes = StubLab.requests { $0.authorization == "Bearer \(token)" && $0.method != "GET" }
        #expect(writes.map(\.method) == ["POST", "PUT"])
        #expect(writes.allSatisfy { $0.path == "/api/v4/projects/CoachSteff%2Ftabletop/repository/files/BACKLOG.md" })
    }

    @Test func credentialIsNeverSentToAnotherHostOrThroughARedirect() async throws {
        let token = "tok-lab-isolated"
        let elsewhere = [RepoRef(owner: "CoachSteff", name: "tabletop"),
                         RepoRef(id: "gitlab:git.example.org/CoachSteff/tabletop")!,
                         RepoRef(id: "github:ghe.example.com/CoachSteff/tabletop")!]
        for repo in elsewhere {
            await #expect(throws: RepoError.wrongHost) { try await client(token).readFile(repo, path: "BACKLOG.md") }
            await #expect(throws: RepoError.wrongHost) {
                try await client(token).writeFile(repo, path: "BACKLOG.md", text: "x", revision: nil, message: "m")
            }
        }
        let leaked = StubLab.requests { $0.authorization?.contains(token) == true }
        #expect(leaked.isEmpty)

        // A redirect to another origin is not followed.
        let moved = RepoRef(id: "gitlab:gitlab.com/team/moved")!
        await #expect(throws: (any Error).self) { try await client(token).readFile(moved, path: "BACKLOG.md") }
        let followed = StubLab.requests { $0.host == "elsewhere.example" }
        #expect(followed.isEmpty)

        // A next-page link that points elsewhere is refused before it is requested.
        await #expect(throws: RepoError.wrongHost) { try await client("tok-evil-link").listRepos() }
        let evil = StubLab.requests { $0.host == "evil.example" }
        #expect(evil.isEmpty)

        // The gate for a self-managed install under a subpath covers that subpath only.
        let gate = CredentialGuard(base: GitLabClient(connection: Connection(provider: .gitlab, host: "example.org/gitlab"), token: "t").api)
        #expect(gate.allows(URL(string: "https://example.org/gitlab/api/v4/projects")))
        #expect(!gate.allows(URL(string: "https://example.org/other/api/v4/projects")))
        #expect(!gate.allows(URL(string: "http://example.org/gitlab/api/v4/projects")))
    }

    @Test func selfManagedInstallUnderASubpath() async throws {
        let connection = try HostKind.gitlab.connection(address: " https://Git.Example.org:8443/gitlab/ ")
        #expect(connection == Connection(provider: .gitlab, host: "git.example.org:8443/gitlab"))
        #expect(try HostKind.gitlab.connection(address: "git.example.org/gitlab/api/v4") == Connection(provider: .gitlab, host: "git.example.org/gitlab"))
        #expect(try HostKind.gitlab.connection(address: HostKind.gitlab.defaultAddress) == gitLabCom)
        #expect(try HostKind.gitlab.connection(address: "https://gitlab.com:443/") == gitLabCom)
        #expect(Providers.make(connection, credential: "t") is GitLabClient)
        #expect(GitLabClient(connection: connection, token: "t").api.absoluteString == "https://git.example.org:8443/gitlab/api/v4")

        let token = "tok-subpath"
        let notes = RepoRef(connection: connection, namespace: ["team"], name: "notes")
        #expect(notes.id == "gitlab:git.example.org:8443%2Fgitlab/team/notes")
        #expect(RepoRef(id: notes.id) == notes)
        let gitlab = client(token, connection)
        let listed = try await gitlab.listRepos()
        #expect(listed.contains(notes) && listed.allSatisfy { $0.connection == connection })
        let created = try await gitlab.writeFile(notes, path: "BACKLOG.md", text: "# Notes\n", revision: nil, message: "create")
        #expect(try await gitlab.readFile(notes, path: "BACKLOG.md")?.revision == created)
        let seen = StubLab.requests { $0.authorization == "Bearer \(token)" }
        #expect(!seen.isEmpty && seen.allSatisfy { $0.host == "git.example.org" && $0.path.hasPrefix("/gitlab/api/v4/projects") })
        #expect(seen.contains { $0.path == "/gitlab/api/v4/projects/team%2Fnotes/repository/files/BACKLOG.md" })
        #expect(Credentials.account(for: connection) == "token:gitlab:git.example.org:8443/gitlab")
    }

    @Test func plainHttpAddressIsRefused() throws {
        for address in ["http://gitlab.example.org", "HTTP://gitlab.example.org/gitlab", "ftp://gitlab.example.org"] {
            #expect(throws: ServerAddressError.notHTTPS) { try HostKind.gitlab.connection(address: address) }
        }
        for (address, error) in [("https://user:pw@gitlab.example.org", ServerAddressError.credentials), ("https://gitlab.example.org/?x=1", .query)] {
            #expect(throws: error) { try HostKind.gitlab.connection(address: address) }
        }
        let text = ServerAddressError.notHTTPS.localizedDescription
        #expect(text.contains("https") && !text.contains("GitHub"))
        // And the adapter itself only ever builds https URLs.
        #expect(GitLabClient(connection: Connection(provider: .gitlab, host: "gitlab.example.org"), token: "t").api.scheme == "https")
    }

    @Test func untrustedCertificateIsAReadableError() async throws {
        let connection = Connection(provider: .gitlab, host: "badcert.example")
        let repo = RepoRef(connection: connection, namespace: ["team"], name: "notes")
        await #expect(throws: RepoError.untrustedCertificate(host: "badcert.example")) {
            try await client("tok-cert", connection).readFile(repo, path: "BACKLOG.md")
        }
        let text = RepoError.untrustedCertificate(host: "badcert.example").description(on: connection)
        #expect(text.contains("badcert.example") && text.contains("certificate") && !text.contains("GitHub"))
    }

    @Test func aSaveRightAfterOursStillEndsInAConflict() async throws {
        let token = "tok-race"
        let gitlab = client(token)
        // Someone saves between our write and its read-back: the revision we get must not be theirs.
        let created = try await gitlab.writeFile(tabletop, path: "BACKLOG.md", text: "mine\n", revision: nil, message: "create")
        let theirs = try #require(StubLab.file(token: token, project: "CoachSteff/tabletop", path: "BACKLOG.md"))
        #expect(theirs.text == "foreign\n" && created != theirs.revision)
        await #expect(throws: RepoError.conflict) {
            try await gitlab.writeFile(tabletop, path: "BACKLOG.md", text: "mine again\n", revision: created, message: "save")
        }
        #expect(StubLab.file(token: token, project: "CoachSteff/tabletop", path: "BACKLOG.md")?.text == "foreign\n")
    }

    @Test func tokenCheckNeedsTheApiScope() async throws {
        // Through the stub: HostKind.check would reach the real gitlab.com.
        let valid = await client("tok-check").checkToken()
        guard case .valid(let login, let repos) = valid else { Issue.record("\(valid)"); return }
        #expect(login == "steff" && repos.count == 5)
        #expect(await client("tok-read-api").checkToken() == .insufficient(.repoScope))
        #expect(HostKind.gitlab.scopes == ["api"])
        #expect(HostKind.gitlab.tokenPage(gitLabCom)?.absoluteString == "https://gitlab.com/-/user_settings/personal_access_tokens?name=Tabletop&scopes=api")
    }

    @Test func gitLabErrorTextNeverSaysGitHub() {
        let all: [RepoError] = [.noToken, .unauthorized, .notFound, .conflict, .rateLimited, .http(500, "boom"),
                                .badResponse, .wrongHost, .unsupported(gitLabCom), .untrustedCertificate(host: "gitlab.com")]
        let selfManaged = Connection(provider: .gitlab, host: "git.example.org/gitlab")
        for error in all {
            for connection in [gitLabCom, selfManaged] {
                let text = error.description(on: connection)
                #expect(!text.contains("GitHub"), "\(error): \(text)")
                #expect(!text.isEmpty)
            }
            // github.com and GitHub Enterprise texts are unchanged.
            #expect(error.description(on: .gitHub) == error.errorDescription)
            #expect(error.description(on: Connection(provider: .github, host: "ghe.example.com")) == error.errorDescription)
        }
        #expect(RepoError.noToken.description(on: gitLabCom) == "Add a GitLab token in Settings first.")
        #expect(RepoError.notFound.description(on: selfManaged) == "Not found on GitLab, or the token has no access to it.")
        #expect(RepoError.unauthorized.errorDescription?.hasPrefix("GitHub did not accept your token.") == true)
    }
}
