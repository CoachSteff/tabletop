import Foundation

/// A kind of service a user can add in Settings besides github.com. Each kind knows its
/// provider, its usual address and the token it needs; more kinds join the list as adapters do.
public enum HostKind: String, CaseIterable, Identifiable, Sendable {
    case codeberg
    /// gitlab.com, or a self-managed GitLab at its own address.
    case gitlab
    /// Any Forgejo install at an https address the user gives, at the root or under a subpath.
    case forgejo

    public var id: String { rawValue }
    public var provider: Provider {
        switch self {
        case .codeberg, .forgejo: .forgejo
        case .gitlab: .gitlab
        }
    }
    public var name: String {
        switch self {
        case .codeberg: "Codeberg"
        case .gitlab: "GitLab"
        case .forgejo: "Forgejo (self-hosted)"
        }
    }
    /// Prefilled in the address field.
    public var defaultAddress: String {
        switch self {
        case .codeberg: "https://codeberg.org"
        case .gitlab: "https://gitlab.com"
        case .forgejo: "https://"
        }
    }
    /// The least a token needs to list the user's repos and read and write their backlogs.
    public var scopes: [String] {
        switch self {
        case .codeberg, .forgejo: ["read:user", "write:repository"]
        // GitLab's narrower scopes cannot write a file through the API.
        case .gitlab: ["api"]
        }
    }
    public var scopeHelp: URL {
        switch self {
        case .codeberg, .forgejo: URL(string: "https://forgejo.org/docs/latest/user/token-scope/")!
        case .gitlab: URL(string: "https://docs.gitlab.com/user/profile/personal_access_tokens/#personal-access-token-scopes")!
        }
    }

    /// What the service says about repos run by AI agents, for one that does not welcome them (B-081).
    public var agentTerms: URL? {
        self == .codeberg ? URL(string: "https://blog.codeberg.org/protecting-our-floss-commons-from-llms.html") : nil
    }

    /// The oldest self-managed release Tabletop is built for; nil for a kind that is one hosted service.
    /// GitLab 17.0: tokens made on `/-/user_settings/personal_access_tokens`, which this links to,
    /// and expiry dates required, as the help text says.
    public var minimumVersion: String? {
        switch self {
        case .codeberg: nil
        case .gitlab: "17.0"
        case .forgejo: Self.minimumForgejo.description
        }
    }
    public var versionHelp: URL? {
        switch self {
        case .codeberg: nil
        case .gitlab: URL(string: "https://docs.gitlab.com/policy/maintenance/")
        case .forgejo: Self.releaseSchedule
        }
    }

    /// The oldest Forgejo release still supported upstream: 15.0 LTS, until 15 July 2027.
    /// Raise it when that release reaches its end of life.
    public static let minimumForgejo = ForgejoRelease(15, 0, 0)
    /// Where Forgejo says which releases are supported.
    public static let releaseSchedule = URL(string: "https://forgejo.org/docs/latest/admin/release-schedule/")!

    /// Where the user makes a token on that service.
    public func tokenPage(_ connection: Connection) -> URL? {
        switch self {
        case .codeberg, .forgejo: URL(string: "https://\(connection.host)/user/settings/applications")
        case .gitlab: URL(string: "https://\(connection.host)/-/user_settings/personal_access_tokens?name=Tabletop&scopes=api")
        }
    }

    /// Asks the service who the token belongs to and which repos it reaches, before it is kept.
    /// A self-hosted Forgejo is first asked its release; one older than `minimumForgejo` is refused.
    public func check(_ connection: Connection, token: String) async -> TokenCheck {
        let token = Credentials.cleaned(token)
        switch self {
        case .codeberg, .forgejo: return await check(ForgejoClient(connection: connection, token: token))
        case .gitlab: return await GitLabClient(connection: connection, token: token).checkToken()
        }
    }

    func check(_ client: ForgejoClient) async -> TokenCheck {
        if self == .forgejo {
            do {
                let found = try await client.version()
                guard let release = ForgejoRelease(found), release >= Self.minimumForgejo else {
                    return .failed(.unsupportedVersion(found: found, minimum: Self.minimumForgejo.description))
                }
            } catch {
                return TokenCheck.classify(error)
            }
        }
        return await client.checkToken()
    }

    /// The connection an address typed by the user stands for.
    public func connection(address: String) throws -> Connection {
        try Connection(address: address, provider: provider)
    }
}

/// A Forgejo release as `/api/v1/version` reports it: `15.0.3+gitea-1.22.0`, `17.0.0-dev-abc+gitea-1.22.0`.
/// Gitea, and Forgejo before 7.0, report `1.x`, which sorts below every supported release.
public struct ForgejoRelease: Comparable, Sendable, CustomStringConvertible {
    public var major: Int, minor: Int, patch: Int

    public init(_ major: Int, _ minor: Int, _ patch: Int) {
        (self.major, self.minor, self.patch) = (major, minor, patch)
    }

    public init?(_ version: String) {
        let core = version.trimmingCharacters(in: .whitespaces).prefix { $0 != "+" && $0 != "-" }
        let numbers = core.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard (1...3).contains(numbers.count), !numbers.contains(nil) else { return nil }
        let n = numbers.compactMap { $0 } + [0, 0]
        self.init(n[0], n[1], n[2])
    }

    public var description: String { "\(major).\(minor)" }

    public static func < (a: ForgejoRelease, b: ForgejoRelease) -> Bool {
        (a.major, a.minor, a.patch) < (b.major, b.minor, b.patch)
    }
}

/// The connections added on this device besides github.com, kept as ids only: their credentials
/// live in `Credentials`, one account each, and never in this list.
public struct ConnectionList: Equatable, Sendable {
    public private(set) var connections: [Connection]

    public init(ids: [String] = []) {
        var seen: [Connection] = []
        for c in ids.compactMap(Connection.init(id:)) where c != .gitHub && !seen.contains(c) { seen.append(c) }
        connections = seen
    }

    /// What is stored on the device.
    public var ids: [String] { connections.map(\.id) }

    /// Keeps the credential under this connection's own account, then lists it once.
    public mutating func add(_ connection: Connection, credential: String, in credentials: Credentials) {
        guard connection != .gitHub else { return }
        credentials.setCredential(credential, for: connection)
        if !connections.contains(connection) { connections.append(connection) }
    }

    /// Forgets the connection and its own credential, and no other.
    public mutating func remove(_ connection: Connection, in credentials: Credentials) {
        guard connections.contains(connection) else { return }
        credentials.setCredential(nil, for: connection)
        connections.removeAll { $0 == connection }
    }
}

/// What the app opens on: the GitHub setup while nothing is connected, else the repo list,
/// whichever service the connection is to (B-060).
public enum StartScreen: Equatable, Sendable {
    case setup, repos

    public init(hasGitHubToken: Bool, connections: ConnectionList) {
        self = hasGitHubToken || !connections.connections.isEmpty ? .repos : .setup
    }
}

/// A connection that could not list its repos, and why.
public struct ConnectionFailure: Sendable {
    public var connection: Connection
    public var error: any Error
}

/// Every connection the app can reach, each with its own credential: github.com and the ones
/// added in Settings.
public struct ProviderRegistry: Sendable {
    public var credentials: Credentials
    public var list: ConnectionList
    var make: @Sendable (Connection, String) -> (any RepositoryProvider)?

    public init(credentials: Credentials, list: ConnectionList,
                make: @escaping @Sendable (Connection, String) -> (any RepositoryProvider)? = Providers.make) {
        self.credentials = credentials
        self.list = list
        self.make = make
    }

    /// The connections that have a credential: github.com first, then the added ones in order.
    public var connected: [Connection] {
        ([.gitHub] + list.connections).filter { credentials.credential(for: $0) != nil }
    }

    /// The adapter for a connection, with that connection's own credential and no other.
    public func provider(for connection: Connection) throws -> any RepositoryProvider {
        guard let credential = credentials.credential(for: connection) else { throw RepoError.noToken }
        guard let provider = make(connection, credential) else { throw RepoError.unsupported(connection) }
        return provider
    }

    /// The repos of every connected service, sorted. One that fails leaves the others' repos in.
    /// With nothing connected, that is github.com's missing token.
    public func availableRepos() async -> (repos: [RepoRef], failures: [ConnectionFailure]) {
        let all = connected
        guard !all.isEmpty else { return ([], [ConnectionFailure(connection: .gitHub, error: RepoError.noToken)]) }
        var repos: [RepoRef] = [], failures: [ConnectionFailure] = []
        for connection in all {
            do { repos += try await provider(for: connection).listRepos() } catch {
                failures.append(ConnectionFailure(connection: connection, error: error))
            }
        }
        return (repos.sorted(), failures)
    }
}
