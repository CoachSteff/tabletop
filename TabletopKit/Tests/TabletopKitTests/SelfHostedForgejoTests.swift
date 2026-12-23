import Foundation
import Testing
@testable import TabletopKit

/// A Forgejo install at an address the user gives (B-055), against the same in-memory server as Codeberg.
@Suite struct SelfHostedForgejoTests {
    func client(_ token: String, _ connection: Connection) -> ForgejoClient {
        var c = ForgejoClient(connection: connection, token: token)
        c.session = StubForgejo.session
        return c
    }

    @Test func baseURLIsHTTPSOnlyAndNormalised() throws {
        let kind = HostKind.forgejo
        for (typed, base) in [("https://git.example.org", "git.example.org"),
                              ("git.example.org", "git.example.org"),
                              (" HTTPS://Git.Example.ORG:443/ ", "git.example.org"),
                              ("https://Git.Example.org:8443/Forgejo/", "git.example.org:8443/Forgejo"),
                              ("https://git.example.org/forgejo/api/v1/", "git.example.org/forgejo"),
                              ("https://git.example.org/API/V1", "git.example.org"),
                              ("https://127.0.0.1:4172/tools/forgejo//", "127.0.0.1:4172/tools/forgejo")] {
            #expect(try kind.connection(address: typed) == Connection(provider: .forgejo, host: base), "\(typed)")
        }
        let refused: [(String, ServerAddressError)] = [
            ("http://git.example.org", .notHTTPS), ("ftp://git.example.org", .notHTTPS),
            ("https://", .noHost), ("https:///forgejo", .noHost), ("", .invalid),
            ("https://git.example.org/forgejo?tab=repos", .query), ("https://git.example.org/#top", .fragment),
            ("https://steff:pw@git.example.org", .credentials), ("https://git.example.org/a/../b", .invalid),
        ]
        for (typed, error) in refused {
            #expect(throws: error, "\(typed)") { try kind.connection(address: typed) }
        }
        // Each problem reads differently.
        let texts = [ServerAddressError.invalid, .notHTTPS, .noHost, .credentials, .query, .fragment].compactMap(\.errorDescription)
        #expect(Set(texts).count == 6)
        #expect(ServerAddressError.query.errorDescription == "Leave out the part from the ? onwards: the address ends at the server name or its subpath.")
        // One parser for every kind: Codeberg gets the same messages.
        #expect(throws: ServerAddressError.query) { try HostKind.codeberg.connection(address: "https://codeberg.org/?x=1") }
        #expect(HostKind.allCases.map(\.name) == ["Codeberg", "GitLab", "Forgejo (self-hosted)"])
    }

    @Test func subpathInstallHasItsAPIBeneathTheSubpath() async throws {
        let connection = try HostKind.forgejo.connection(address: "https://git.example.org:8443/forgejo")
        #expect(connection.id == "forgejo:git.example.org:8443/forgejo")
        #expect(Connection(id: connection.id) == connection)
        #expect(Credentials.account(for: connection) == "token:forgejo:git.example.org:8443/forgejo")
        #expect(client("x", connection).api == URL(string: "https://git.example.org:8443/forgejo/api/v1"))

        let c = client("tok-subpath", connection)
        #expect(await HostKind.forgejo.check(c) == .valid(login: "steff", repos: [RepoRef(connection: connection, namespace: ["steff"], name: "tabletop")]))
        let repo = try #require(try await c.listRepos().first)
        #expect(repo.id == "forgejo:git.example.org:8443%2Fforgejo/steff/tabletop")
        let back = try #require(RepoRef(id: repo.id))
        #expect(back == repo && back.connection == connection)
        let decoded = try JSONDecoder().decode([RepoRef].self, from: JSONEncoder().encode([repo]))
        #expect(decoded == [repo])

        #expect(try await c.readFile(back, path: "BACKLOG.md") == nil)
        let first = try await c.writeFile(back, path: "BACKLOG.md", text: "# Backlog\n", revision: nil, message: "Create")
        let read = try #require(try await c.readFile(back, path: "BACKLOG.md"))
        #expect(read.text == "# Backlog\n" && read.revision == first)
        _ = try await c.writeFile(back, path: "BACKLOG.md", text: "# Backlog\n\n## Open\n", revision: first, message: "Save")

        let seen = StubForgejo.requests { $0.authorization == "token tok-subpath" }
        #expect(seen.allSatisfy { $0.host == "git.example.org" })
        #expect(seen.map { "\($0.method) \($0.path)" } == [
            "GET /forgejo/api/v1/version", "GET /forgejo/api/v1/user", "GET /forgejo/api/v1/user/repos",
            "GET /forgejo/api/v1/user/repos",
            "GET /forgejo/api/v1/repos/steff/tabletop/contents/BACKLOG.md",
            "POST /forgejo/api/v1/repos/steff/tabletop/contents/BACKLOG.md",
            "GET /forgejo/api/v1/repos/steff/tabletop/contents/BACKLOG.md",
            "PUT /forgejo/api/v1/repos/steff/tabletop/contents/BACKLOG.md",
        ])
        // The subpath keeps its case: a proxy at /Forgejo is not one at /forgejo.
        let upper = try HostKind.forgejo.connection(address: "https://GIT.example.org/Forgejo")
        #expect(upper.host == "git.example.org/Forgejo" && upper != Connection(provider: .forgejo, host: "git.example.org/forgejo"))
        #expect(RepoRef(id: RepoRef(connection: upper, namespace: ["a"], name: "b").id)?.connection == upper)
    }

    @Test func sameOwnerAndNameOnTwoHostsStayApart() async throws {
        let own = try HostKind.forgejo.connection(address: "https://git.example.org/forgejo")
        let onCodeberg = RepoRef(connection: .codeberg, namespace: ["steff"], name: "tabletop")
        let onOwn = RepoRef(connection: own, namespace: ["steff"], name: "tabletop")
        #expect(onCodeberg.fullName == onOwn.fullName && onCodeberg.id != onOwn.id)
        #expect(Credentials.account(for: .codeberg) != Credentials.account(for: own))

        let keychain = FakeSecrets(["github-token": "g"])
        var list = ConnectionList()
        list.add(.codeberg, credential: "tok-two-cb", in: Credentials(store: keychain))
        list.add(own, credential: "tok-two-own", in: Credentials(store: keychain))
        #expect(keychain.all == ["github-token": "g", "token:forgejo:codeberg.org": "tok-two-cb",
                                 "token:forgejo:git.example.org/forgejo": "tok-two-own"])
        #expect(ConnectionList(ids: list.ids) == list)

        let registry = ProviderRegistry(credentials: Credentials(store: keychain), list: list) { connection, token -> (any RepositoryProvider)? in
            connection.provider == .forgejo ? client(token, connection) : FixedProvider(connection: connection)
        }
        let (repos, failures) = await registry.availableRepos()
        #expect(failures.isEmpty && repos == [onCodeberg, onOwn])
        // Each token went to its own host only.
        #expect(StubForgejo.requests { $0.authorization == "token tok-two-cb" }.allSatisfy { $0.host == "codeberg.org" })
        #expect(StubForgejo.requests { $0.authorization == "token tok-two-own" }.allSatisfy { $0.host == "git.example.org" && $0.path.hasPrefix("/forgejo/") })

        // Both followed at once, both kept apart in settings.json.
        let json = SharedSettings(repos: [onCodeberg.id, onOwn.id]).json
        #expect(try SharedSettings(json: json).repos.compactMap(RepoRef.init(id:)) == [onCodeberg, onOwn])
        try await registry.provider(for: own).writeFile(onOwn, path: "BACKLOG.md", text: "own\n", revision: nil, message: "c")
        try await registry.provider(for: .codeberg).writeFile(onCodeberg, path: "BACKLOG.md", text: "cb\n", revision: nil, message: "c")
        #expect(StubForgejo.file(token: "tok-two-own", path: "BACKLOG.md")?.text == "own\n")
        #expect(StubForgejo.file(token: "tok-two-cb", path: "BACKLOG.md")?.text == "cb\n")
    }

    @Test func releaseBelowTheMinimumIsRefusedBeforeTheToken() async {
        let own = Connection(provider: .forgejo, host: "git.example.org")
        #expect(HostKind.minimumForgejo.description == "15.0")
        #expect(await HostKind.forgejo.check(client("tok-old", own)) == .failed(.unsupportedVersion(found: "11.0.2+gitea-1.22.0", minimum: "15.0")))
        #expect(await HostKind.forgejo.check(client("tok-gitea", own)) == .failed(.unsupportedVersion(found: "1.22.6", minimum: "15.0")))
        #expect(StubForgejo.requests { ["token tok-old", "token tok-gitea"].contains($0.authorization) }.map(\.path)
            == ["/api/v1/version", "/api/v1/version"])
        #expect(await HostKind.forgejo.check(client("tok-lts", own)) == .valid(login: "steff", repos: [RepoRef(connection: own, namespace: ["steff"], name: "tabletop")]))
        #expect(RepoError.unsupportedVersion(found: "11.0.2+gitea-1.22.0", minimum: "15.0").description(on: own)
            == "git.example.org runs version 11.0.2+gitea-1.22.0. Tabletop needs Forgejo 15.0 or newer.")

        #expect(ForgejoRelease("15.0.0+gitea-1.22.0") == ForgejoRelease(15, 0, 0))
        #expect(ForgejoRelease("17.0.0-dev-1a2b+gitea-1.22.0") == ForgejoRelease(17, 0, 0))
        #expect(ForgejoRelease("16") == ForgejoRelease(16, 0, 0))
        #expect(ForgejoRelease("14.9.9")! < HostKind.minimumForgejo)
        #expect(ForgejoRelease("") == nil && ForgejoRelease("next") == nil)
    }

    @Test func untrustedCertificateAndStaleSaveOnASubpath() async throws {
        let selfSigned = try HostKind.forgejo.connection(address: "https://selfsigned.example/forgejo")
        #expect(await HostKind.forgejo.check(client("tok-sub-cert", selfSigned)) == .failed(.untrustedCertificate(host: "selfsigned.example/forgejo")))

        let own = try HostKind.forgejo.connection(address: "https://git.example.org/forgejo")
        let repo = RepoRef(connection: own, namespace: ["steff"], name: "tabletop")
        StubForgejo.seed(token: "tok-sub-stale", path: "BACKLOG.md", text: "v1\n", revision: "r1")
        let c = client("tok-sub-stale", own)
        let newer = try await c.writeFile(repo, path: "BACKLOG.md", text: "newer\n", revision: "r1", message: "Save")
        await #expect(throws: RepoError.conflict) {
            try await c.writeFile(repo, path: "BACKLOG.md", text: "stale\n", revision: "r1", message: "Save")
        }
        #expect(StubForgejo.file(token: "tok-sub-stale", path: "BACKLOG.md")?.text == "newer\n")
        #expect(StubForgejo.file(token: "tok-sub-stale", path: "BACKLOG.md")?.revision == newer)
    }
}
