import Foundation

/// Which kind of service a repo lives on. Open rather than an enum, so a repo id written by a newer
/// version (say `gitlab:…`) still parses here and survives a rewrite of the followed list.
public struct Provider: RawRepresentable, Hashable, Codable, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue.lowercased() }

    public static let github = Provider(rawValue: "github")
    /// Forgejo and the services that run it, Codeberg first.
    public static let forgejo = Provider(rawValue: "forgejo")
    public static let gitlab = Provider(rawValue: "gitlab")

    /// The service's name as people know it, for messages.
    public var displayName: String {
        switch self {
        case .github: return "GitHub"
        case .forgejo: return "Forgejo"
        case .gitlab: return "GitLab"
        default: return rawValue
        }
    }
}

/// One place repos are reached through, with one credential: a provider on a host.
/// The host is a lowercased authority (`gitlab.example.org:8443`), optionally with the subpath
/// of an install that does not sit at the root (`example.org/forgejo`); the subpath keeps its case.
public struct Connection: Hashable, Codable, Sendable, Identifiable {
    public var provider: Provider
    public var host: String
    public var id: String { "\(provider.rawValue):\(host)" }

    public init(provider: Provider, host: String) {
        self.provider = provider
        if let slash = host.firstIndex(of: "/") {
            self.host = host[..<slash].lowercased() + host[slash...]
        } else {
            self.host = host.lowercased()
        }
    }

    public static let gitHub = Connection(provider: .github, host: "github.com")
    public static let codeberg = Connection(provider: .forgejo, host: "codeberg.org")

    /// Parses `id`: the provider up to the first colon, the host after it.
    public init?(id: String) {
        guard let colon = id.firstIndex(of: ":") else { return nil }
        let provider = id[..<colon], host = id[id.index(after: colon)...]
        guard !provider.isEmpty, provider.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "-" }), !host.isEmpty else { return nil }
        self.init(provider: Provider(rawValue: String(provider)), host: String(host))
    }

    /// What the service is called in messages: Codeberg for codeberg.org, otherwise the provider's name.
    public var service: String {
        self == .codeberg ? "Codeberg" : provider.displayName
    }

    /// The connection for a server address someone typed: `codeberg.org`, `https://codeberg.org/` or
    /// `https://example.org:8443/forgejo`. Only https; the port and any subpath are kept, a pasted
    /// API path (`/api/v1`, `/api/v4`) is dropped. The host is lowercased and `:443` dropped; the subpath
    /// keeps its case and loses trailing slashes. Throws `ServerAddressError` before anything is sent.
    public init(address: String, provider: Provider) throws {
        var text = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw ServerAddressError.invalid }
        if !text.contains("://") { text = "https://" + text }
        guard let parts = URLComponents(string: text), let scheme = parts.scheme?.lowercased() else { throw ServerAddressError.invalid }
        guard scheme == "https" else { throw ServerAddressError.notHTTPS }
        guard let host = parts.host, !host.isEmpty else { throw ServerAddressError.noHost }
        guard parts.user == nil, parts.password == nil else { throw ServerAddressError.credentials }
        guard parts.query == nil else { throw ServerAddressError.query }
        guard parts.fragment == nil else { throw ServerAddressError.fragment }
        guard host.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "." || $0 == "-" }) else { throw ServerAddressError.invalid }
        var path = parts.percentEncodedPath
        while path.hasSuffix("/") { path.removeLast() }
        if let api = path.range(of: #"/api/v[0-9]+$"#, options: [.regularExpression, .caseInsensitive]) { path.removeSubrange(api) }
        while path.hasSuffix("/") { path.removeLast() }
        guard !path.split(separator: "/", omittingEmptySubsequences: false).dropFirst()
            .contains(where: { $0.isEmpty || $0 == "." || $0 == ".." }) else { throw ServerAddressError.invalid }
        let port = parts.port.map { $0 == 443 ? "" : ":\($0)" } ?? ""
        self.init(provider: provider, host: host + port + path)
    }
}

/// Why a typed server address cannot be used. Nothing is sent anywhere for it.
public enum ServerAddressError: Error, Equatable, LocalizedError, Sendable {
    /// Empty, or not an address at all.
    case invalid
    /// http, or any scheme other than https: a token never travels unencrypted.
    case notHTTPS
    /// No server name after `https://`.
    case noHost
    /// A user name or password in the address.
    case credentials
    /// Something after a `?`.
    case query
    /// Something after a `#`.
    case fragment

    public var errorDescription: String? {
        switch self {
        case .invalid: return "That is not a server address Tabletop can use. Type it like https://codeberg.org."
        case .notHTTPS: return "Tabletop only connects over https, so your token never travels unencrypted. Use the server's https address."
        case .noHost: return "The address needs a server name after https://, such as codeberg.org."
        case .credentials: return "Leave the user name and password out of the address: the token is all Tabletop needs."
        case .query: return "Leave out the part from the ? onwards: the address ends at the server name or its subpath."
        case .fragment: return "Leave out the part from the # onwards: the address ends at the server name or its subpath."
        }
    }
}

/// A repo on a connection. `namespace` is the owner, or a chain of nested groups (`a/b` in `a/b/c`).
public struct RepoRef: Hashable, Sendable, Identifiable, Comparable {
    public var connection: Connection
    public var namespace: [String]
    public var name: String

    public var provider: Provider { connection.provider }
    public var host: String { connection.host }
    /// The namespace as one piece of text, for display.
    public var owner: String { namespace.joined(separator: "/") }
    /// `owner/name`, for display and search. Unique only within one connection; persist `id`.
    public var fullName: String { (namespace + [name]).joined(separator: "/") }

    /// The form that is stored and synced. A github.com repo keeps the bare `owner/name` it was
    /// stored as before connections existed; anything else is `provider:host/namespace/name`,
    /// with a `/` inside the host written as `%2F`.
    public var id: String {
        if connection == .gitHub { return fullName }
        let host = connection.host.replacingOccurrences(of: "%", with: "%25").replacingOccurrences(of: "/", with: "%2F")
        return "\(connection.provider.rawValue):\(host)/\(fullName)"
    }

    public init(connection: Connection, namespace: [String], name: String) {
        self.connection = connection
        self.namespace = namespace
        self.name = name
    }

    /// A github.com repo.
    public init(owner: String, name: String) {
        self.init(connection: .gitHub, namespace: owner.split(separator: "/").map(String.init), name: name)
    }

    /// Parses `id`. The bare form means github.com and has exactly `owner/name`, as before.
    public init?(id: String) {
        let connection: Connection
        let path: Substring
        if let colon = id.firstIndex(of: ":") {
            let provider = id[..<colon]
            guard !provider.isEmpty, provider.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "-" }) else { return nil }
            let rest = id[id.index(after: colon)...]
            guard let slash = rest.firstIndex(of: "/"),
                  let host = String(rest[..<slash]).removingPercentEncoding, !host.isEmpty else { return nil }
            connection = Connection(provider: Provider(rawValue: String(provider)), host: host)
            path = rest[rest.index(after: slash)...]
        } else {
            connection = .gitHub
            path = id[...]
        }
        let parts = path.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard parts.count >= 2, !parts.contains(where: \.isEmpty) else { return nil }
        if connection == .gitHub, parts.count != 2 { return nil }
        self.init(connection: connection, namespace: Array(parts.dropLast()), name: parts.last!)
    }

    /// Where a file or folder of the default branch shows on the service's website. Nil for a service this version does not know.
    public func webURL(path: String, isDirectory: Bool = false) -> URL? {
        func encode(_ text: String) -> String { text.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? text }
        let repo = encode(fullName), path = encode(path), kind = isDirectory ? "tree" : "blob"
        switch provider {
        case .github: return URL(string: "https://\(host)/\(repo)/\(kind)/HEAD/\(path)")
        // Forgejo sends this on to the default branch, for files and folders alike.
        case .forgejo: return URL(string: "https://\(host)/\(repo)/src/HEAD/\(path)")
        case .gitlab: return URL(string: "https://\(host)/\(repo)/-/\(kind)/HEAD/\(path)")
        default: return nil
        }
    }

    public static func < (a: RepoRef, b: RepoRef) -> Bool {
        if a.host != b.host { return a.host < b.host }
        let l = a.fullName.lowercased(), r = b.fullName.lowercased()
        return l != r ? l < r : a.id < b.id
    }
}

extension RepoRef: Codable {
    private enum Legacy: String, CodingKey { case owner, name }

    /// A single string, `id`. The keyed `{"owner", "name"}` form from before connections still decodes.
    public init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(), let text = try? single.decode(String.self) {
            guard let repo = RepoRef(id: text) else {
                throw DecodingError.dataCorruptedError(in: single, debugDescription: "Not a repo id: \(text)")
            }
            self = repo
            return
        }
        let keyed = try decoder.container(keyedBy: Legacy.self)
        self.init(owner: try keyed.decode(String.self, forKey: .owner), name: try keyed.decode(String.self, forKey: .name))
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(id)
    }
}

public struct RemoteFile: Sendable {
    public var text: String
    /// What a write must name to replace this version: GitHub's blob sha, another provider's equivalent.
    public var revision: String

    public init(text: String, revision: String) {
        self.text = text
        self.revision = revision
    }
}

public enum RepoError: Error, LocalizedError, Sendable, Equatable {
    case noToken
    case unauthorized
    case notFound
    case conflict
    case rateLimited
    case http(Int, String)
    case badResponse
    /// The file is too large to write: over a service's fixed limit, or the server said so. Nothing was saved.
    case tooLarge
    /// A request would have taken a credential somewhere other than its own connection. Never sent.
    case wrongHost
    /// This version of the app has no adapter for the repo's provider.
    case unsupported(Connection)
    /// The server's certificate could not be verified, so nothing was sent to it.
    case untrustedCertificate(host: String)
    /// The server runs a release older than the oldest one Tabletop supports, or is not Forgejo at all.
    case unsupportedVersion(found: String, minimum: String)

    /// The text for a github.com error; `description(on:)` names another service.
    public var errorDescription: String? { description(on: .gitHub) }

    /// The text, naming the service the connection is on. For GitHub word for word what it always was.
    public func description(on connection: Connection) -> String {
        let s = connection.service
        switch self {
        case .noToken: return "Add a \(s) token in Settings first."
        case .unauthorized: return "\(s) did not accept your token. It may have expired, been revoked or mistyped. Add a new one in Settings."
        case .notFound: return "Not found on \(s), or the token has no access to it."
        case .conflict: return "The file changed on \(s) since it was loaded."
        case .rateLimited: return "\(s) is asking the app to slow down. Wait a minute, then try again."
        case .http(let code, let message): return "\(s) answered \(code): \(message)"
        case .badResponse: return "\(s) sent an answer the app could not read."
        case .tooLarge: return "This file is too large to save on \(s). Your changes are still here."
        case .wrongHost: return "Tabletop refused to send a token to a server it does not belong to."
        case .unsupported(let c): return "This version of Tabletop cannot open repos on \(c.host) yet."
        case .untrustedCertificate(let host): return "The certificate of \(host) could not be verified, so Tabletop sent nothing to it."
        case .unsupportedVersion(let found, let minimum): return "\(connection.host) runs version \(found). Tabletop needs Forgejo \(minimum) or newer."
        }
    }
}

/// One name in a directory of a repo.
public struct DirectoryEntry: Equatable, Sendable {
    /// Links and submodules count as files: they cannot be listed as a directory here.
    public enum Kind: Sendable { case file, directory }
    public var name: String
    public var kind: Kind

    public init(name: String, kind: Kind) {
        self.name = name
        self.kind = kind
    }
}

/// What the app needs from any service that holds repos. Everything provider-specific (URLs,
/// headers, encodings) stays inside the adapter that implements it.
public protocol RepositoryProvider: Sendable {
    var connection: Connection { get }
    func listRepos() async throws -> [RepoRef]
    /// Whether only people who were given access can see the repo, asked before the settings file is written.
    /// Throws when the service does not say.
    func isPrivate(_ repo: RepoRef) async throws -> Bool
    /// Nil when the file does not exist.
    func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile?
    /// Everything directly in a directory of the default branch, the root for an empty path. Nil when the
    /// directory does not exist, also in a repo without commits. Never a partial list: that throws.
    func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]?
    /// Writes the file and returns its new revision. Pass the revision it was read at, or nil to
    /// create it. Throws `RepoError.conflict` when the service has a newer version.
    func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String
}

public enum Providers {
    /// The adapter for a connection, or nil when this version has none for its provider.
    public static func make(_ connection: Connection, credential: String) -> (any RepositoryProvider)? {
        switch connection.provider {
        case .github: return GitHubClient(connection: connection, token: credential)
        case .forgejo: return ForgejoClient(connection: connection, token: credential)
        case .gitlab: return GitLabClient(connection: connection, token: credential)
        default: return nil
        }
    }
}
