import Foundation

/// The GitHub adapter: the handful of REST calls the app needs, list repos, read a file, write a
/// file. The only place that knows GitHub's URLs, headers and encodings.
public struct GitHubClient: RepositoryProvider {
    public let connection: Connection
    public var token: String
    var session: URLSession = .shared

    public init(connection: Connection = .gitHub, token: String) {
        self.connection = connection
        self.token = token
    }

    /// github.com answers on api.github.com; GitHub Enterprise Server on its own host under /api/v3.
    var api: URL {
        connection == .gitHub ? URL(string: "https://api.github.com")! : URL(string: "https://\(connection.host)/api/v3")!
    }

    public func listRepos() async throws -> [RepoRef] {
        var repos: [RepoRef] = []
        var page = 1
        while true {
            let data = try await request("GET", "/user/repos?per_page=100&sort=full_name&page=\(page)")
            struct Repo: Decodable { let name: String; let owner: Owner; struct Owner: Decodable { let login: String } }
            let batch = try JSONDecoder().decode([Repo].self, from: data)
            repos += batch.map { RepoRef(connection: connection, namespace: [$0.owner.login], name: $0.name) }
            if batch.count < 100 { break }
            page += 1
        }
        return repos.sorted()
    }

    public func isPrivate(_ repo: RepoRef) async throws -> Bool {
        guard repo.connection == connection, repo.namespace.count == 1 else { throw RepoError.wrongHost }
        let data = try await request("GET", "/repos/\(repo.fullName)")
        struct Repo: Decodable { let `private`: Bool }
        guard let found = try? JSONDecoder().decode(Repo.self, from: data) else { throw SettingsRepoError.visibilityUnknown(repo: repo.fullName) }
        return found.`private`
    }

    public func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? {
        do {
            let data = try await request("GET", try contents(repo, path))
            struct Content: Decodable { let content: String; let sha: String; let size: Int?; let encoding: String? }
            let c = try JSONDecoder().decode(Content.self, from: data)
            let cleaned = c.content.replacingOccurrences(of: "\n", with: "")
            // Over 1 MB GitHub leaves the content out ("encoding": "none"): read that version's blob.
            let omitted = c.encoding == "none" || (cleaned.isEmpty && (c.size ?? 0) > 0)
            let found = omitted ? try await blob(repo, sha: c.sha, size: c.size) : Data(base64Encoded: cleaned)
            guard let bytes = found, let text = String(data: bytes, encoding: .utf8) else {
                throw RepoError.badResponse
            }
            return RemoteFile(text: text, revision: c.sha)
        } catch RepoError.notFound {
            return nil
        }
    }

    /// The bytes of a file too large for the contents answer. Never returns a part of it, and a
    /// missing blob is an error: the file itself exists.
    private func blob(_ repo: RepoRef, sha: String, size: Int?) async throws -> Data {
        do {
            let data = try await send("GET", "/repos/\(repo.fullName)/git/blobs/\(sha)", accept: "application/vnd.github.raw+json").0
            guard !data.isEmpty, data.count == size ?? data.count else { throw RepoError.badResponse }
            return data
        } catch RepoError.notFound {
            throw RepoError.badResponse
        }
    }

    /// Reads the git tree, because the contents API stops at 1000 entries without saying so.
    public func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? {
        guard repo.connection == connection, repo.namespace.count == 1 else { throw RepoError.wrongHost }
        let folder = path.isEmpty ? "" : ":" + (path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path)
        do {
            let data = try await request("GET", "/repos/\(repo.fullName)/git/trees/HEAD\(folder)")
            struct Tree: Decodable { let tree: [Entry]; let truncated: Bool; struct Entry: Decodable { let path: String; let type: String } }
            guard let tree = try? JSONDecoder().decode(Tree.self, from: data), !tree.truncated else { throw RepoError.badResponse }
            return tree.tree.map { DirectoryEntry(name: $0.path, kind: $0.type == "tree" ? .directory : .file) }
        } catch RepoError.http(409, _) {
            // A repo without commits.
            return nil
        } catch RepoError.http(422, _) {
            // The path is a file.
            return nil
        } catch RepoError.notFound where !path.isEmpty {
            // Every repo with commits has a root: without one, the token cannot see the repo, and that is thrown.
            return nil
        }
    }

    /// github.com blocks files larger than 100 MiB:
    /// https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github
    /// The contents API documents no limit of its own (https://docs.github.com/en/rest/repos/contents), and an
    /// Enterprise Server administrator can set another one, so only github.com is checked before sending.
    static let maxFileSize = 100 * 1024 * 1024

    /// The revision is the blob sha GitHub's Contents API checks the write against.
    public func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
        let endpoint = try contents(repo, path)
        if connection == .gitHub, text.utf8.count > Self.maxFileSize { throw RepoError.tooLarge }
        var body: [String: String] = [
            "message": message,
            "content": Data(text.utf8).base64EncodedString(),
        ]
        if let revision { body["sha"] = revision }
        let payload = try JSONSerialization.data(withJSONObject: body)
        // GitHub does not check the revision of a file that is not there: it answers 201 and creates it
        // (B-180). So look first. A file deleted between these two calls still comes back.
        if revision != nil {
            do { _ = try await request("GET", endpoint) } catch RepoError.notFound { throw RepoError.conflict }
        }
        do {
            let data = try await request("PUT", endpoint, body: payload)
            struct Result: Decodable { let content: Content; struct Content: Decodable { let sha: String } }
            return try JSONDecoder().decode(Result.self, from: data).content.sha
        } catch RepoError.http(422, _) where revision == nil {
            // Creating a file that someone else created meanwhile.
            throw RepoError.conflict
        }
    }

    /// A repo from another connection is refused before anything is sent, so this token never
    /// travels with a request meant for a different host.
    private func contents(_ repo: RepoRef, _ path: String) throws -> String {
        guard repo.connection == connection, repo.namespace.count == 1 else { throw RepoError.wrongHost }
        return "/repos/\(repo.fullName)/contents/\(path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path)"
    }

    /// Asks GitHub who the token belongs to and which repos it reaches, before the token is kept.
    /// Never throws: every outcome, offline included, is one of `TokenCheck`'s cases.
    public func checkToken() async -> TokenCheck {
        do {
            let (data, response) = try await send("GET", "/user")
            struct User: Decodable { let login: String }
            let login = try JSONDecoder().decode(User.self, from: data).login
            let repos = try await listRepos()
            return TokenCheck.verdict(login: login, scopes: response.value(forHTTPHeaderField: "X-OAuth-Scopes"), repos: repos)
        } catch {
            return TokenCheck.classify(error)
        }
    }

    private func request(_ method: String, _ path: String, body: Data? = nil) async throws -> Data {
        try await send(method, path, body: body).0
    }

    private func send(_ method: String, _ path: String, body: Data? = nil, accept: String = "application/vnd.github+json") async throws -> (Data, HTTPURLResponse) {
        guard !token.isEmpty else { throw RepoError.noToken }
        guard let url = URL(string: api.absoluteString + path) else { throw RepoError.badResponse }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue(accept, forHTTPHeaderField: "Accept")
        req.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        req.cachePolicy = .reloadIgnoringLocalCacheData
        if let body {
            req.httpBody = body
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await CredentialGuard(base: api).send(req, with: "Bearer \(token)", session: session)
        guard let http = response as? HTTPURLResponse else { throw RepoError.badResponse }
        if (200..<300).contains(http.statusCode) { return (data, http) }
        let message = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["message"] as? String
        throw Self.error(status: http.statusCode, message: message)
    }

    static func error(status: Int, message: String?) -> RepoError {
        switch status {
        case 401: return .unauthorized
        case 404: return .notFound
        // The git endpoints answer 409 for a repo without commits, which is no conflict.
        case 409 where message?.localizedCaseInsensitiveContains("repository is empty") == true: return .http(status, message ?? "")
        case 409: return .conflict
        case 413: return .tooLarge
        case 422 where message?.localizedCaseInsensitiveContains("too large") == true: return .tooLarge
        case 429: return .rateLimited
        default:
            if status == 422, message?.contains("does not match") == true { return .conflict }
            // GitHub normally answers a bad token with 401, but some endpoints say it with a 403.
            if status == 403, message?.localizedCaseInsensitiveContains("bad credentials") == true { return .unauthorized }
            // Primary and secondary rate limits both arrive as a 403 that says "rate limit".
            if status == 403, message?.localizedCaseInsensitiveContains("rate limit") == true { return .rateLimited }
            return .http(status, message ?? "")
        }
    }
}

/// Why `.tabletop/settings.json` cannot be used as it stands. The file is left untouched.
public enum SharedSettingsError: Error, Equatable, LocalizedError {
    /// Not valid JSON, or not a JSON object.
    case unreadable
    /// `repos` or `otherRepos` is there but is not a list of strings.
    case badRepos

    public var errorDescription: String? {
        switch self {
        case .unreadable: return "The settings file is not valid JSON, so it was left as it is."
        case .badRepos: return "The settings file has a 'repos' entry that is not a list of repo names, so it was left as it is."
        }
    }
}

/// Settings shared between devices, kept as `.tabletop/settings.json` in the settings repo.
/// Keys other than `repos` and `otherRepos` (such as the backlog skill's `autopilot`) are kept
/// as read and written back untouched. Repo ids only: credentials never sync.
public struct SharedSettings: Equatable, Sendable {
    /// Every followed repo, as `RepoRef.id`. On disk, github.com repos stay in `repos` in the
    /// `owner/name` form they always had; repos elsewhere (`provider:host/…`) go to `otherRepos`,
    /// so a version from before connections never meets an id it would drop.
    public var repos: [String]
    var others: [String: JSONValue]
    /// Entries this version cannot read as a repo, such as a newer app's (B-108). They are never followed
    /// or shown, and are written back under the key they were read from.
    private var unreadRepos: [String] = []
    private var unreadOtherRepos: [String] = []

    public init(repos: [String] = []) {
        self.repos = repos
        self.others = [:]
    }

    public static let path = ".tabletop/settings.json"

    public var json: String {
        var object = others
        let elsewhere = repos.filter { $0.contains(":") } + unreadOtherRepos
        object["repos"] = .array((repos.filter { !$0.contains(":") } + unreadRepos).map(JSONValue.string))
        if !elsewhere.isEmpty { object["otherRepos"] = .array(elsewhere.map(JSONValue.string)) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return String(data: try! encoder.encode(JSONValue.object(object)), encoding: .utf8)! + "\n"
    }

    /// A missing `repos` means no repos yet. Throws `SharedSettingsError` for a file that cannot be
    /// trusted to be written back.
    public init(json: String) throws {
        guard case .object(var object)? = try? JSONDecoder().decode(JSONValue.self, from: Data(json.utf8)) else {
            throw SharedSettingsError.unreadable
        }
        func names(_ key: String) throws -> [String] {
            switch object.removeValue(forKey: key) {
            case nil: return []
            case .array(let items)?:
                return try items.map {
                    guard case .string(let name) = $0 else { throw SharedSettingsError.badRepos }
                    return name
                }
            default: throw SharedSettingsError.badRepos
            }
        }
        func isRepo(_ name: String) -> Bool { RepoRef(id: name) != nil }
        let github = try names("repos"), elsewhere = try names("otherRepos")
        repos = github.filter(isRepo) + elsewhere.filter { isRepo($0) && !github.contains($0) }
        unreadRepos = github.filter { !isRepo($0) }
        unreadOtherRepos = elsewhere.filter { !isRepo($0) }
        others = object
    }

    /// Three-way merge of two followed lists against `base`, the list as last read from or
    /// written to GitHub: theirs, plus what was followed here since base, minus what was
    /// unfollowed here since base. Sorted, without duplicates.
    public static func merge(base: [String], mine: [String], theirs: [String]) -> [String] {
        let base = Set(base), mine = Set(mine)
        let added = mine.subtracting(base)
        let removed = base.subtracting(mine)
        return Set(theirs).union(added).subtracting(removed).sorted()
    }

    /// Whether `mine`, this device's followed list, holds a follow or unfollow that `synced`, the list as
    /// last read or written, does not. Order and duplicates do not count, nor does an id this version
    /// cannot read: it is never in `mine`.
    public static func isUnsaved(_ mine: [String], since synced: [String]) -> Bool {
        Set(mine) != Set(readable(synced))
    }

    /// The followed list to take over after reading the file: theirs, with what was followed or unfollowed
    /// here since `base` still on it, so a choice that could not be saved is not lost.
    public static func refreshed(_ mine: [String], since base: [String], on theirs: [String]) -> [String] {
        isUnsaved(mine, since: base) ? merge(base: readable(base), mine: mine, theirs: readable(theirs)) : theirs
    }

    private static func readable(_ ids: [String]) -> [String] {
        ids.compactMap { RepoRef(id: $0)?.id }
    }
}

/// Any JSON value, so keys Tabletop does not know survive a rewrite of the file.
enum JSONValue: Codable, Equatable, Sendable {
    case null, bool(Bool), int(Int), double(Double), string(String)
    case array([JSONValue]), object([String: JSONValue])

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let v = try? c.decode(Bool.self) { self = .bool(v) }
        else if let v = try? c.decode(Int.self) { self = .int(v) }
        else if let v = try? c.decode(Double.self) { self = .double(v) }
        else if let v = try? c.decode(String.self) { self = .string(v) }
        else if let v = try? c.decode([JSONValue].self) { self = .array(v) }
        else { self = .object(try c.decode([String: JSONValue].self)) }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case .bool(let v): try c.encode(v)
        case .int(let v): try c.encode(v)
        case .double(let v): try c.encode(v)
        case .string(let v): try c.encode(v)
        case .array(let v): try c.encode(v)
        case .object(let v): try c.encode(v)
        }
    }
}
