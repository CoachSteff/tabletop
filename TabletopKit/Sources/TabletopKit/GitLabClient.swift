import Foundation

/// The GitLab adapter, for gitlab.com and self-managed GitLab: list projects, read a file, write a
/// file, through REST API v4. The only place that knows GitLab's URLs, headers and encodings.
public struct GitLabClient: RepositoryProvider {
    public let connection: Connection
    public var token: String
    var session: URLSession = .shared
    /// Lives as long as this value and its copies, which in the app is one load.
    private let branches = BranchMemory()

    public init(connection: Connection = .gitLabCom, token: String) {
        self.connection = connection
        self.token = token
    }

    /// `https://<host>[/subpath]/api/v4`. Always https: the scheme is not something a connection can choose.
    var api: URL { URL(string: "https://\(connection.host)/api/v4")! }

    public func listRepos() async throws -> [RepoRef] {
        struct Project: Decodable { let path_with_namespace: String }
        var repos: [RepoRef] = []
        var next: URL? = URL(string: api.absoluteString + "/projects?membership=true&simple=true&per_page=100&order_by=id&sort=asc")
        var pages = 0
        while let url = next, pages < 1000 {
            let (data, response) = try await send("GET", url)
            let batch = try JSONDecoder().decode([Project].self, from: data)
            repos += batch.compactMap { project in
                let parts = project.path_with_namespace.split(separator: "/").map(String.init)
                guard parts.count >= 2 else { return nil }
                return RepoRef(connection: connection, namespace: Array(parts.dropLast()), name: parts.last!)
            }
            next = Self.nextPage(after: url, response: response)
            pages += 1
        }
        return repos.sorted()
    }

    /// Asks GitLab who the token belongs to and which projects it reaches, before the token is kept.
    /// A token without the `api` scope cannot write files, so it is reported as insufficient.
    public func checkToken() async -> TokenCheck {
        do {
            let (data, _) = try await send("GET", api.appendingPathComponent("user"))
            struct User: Decodable { let username: String }
            guard let login = try? JSONDecoder().decode(User.self, from: data).username else { throw RepoError.badResponse }
            if let scopes = try? await tokenScopes(), !scopes.contains("api") { return .insufficient(.repoScope) }
            return TokenCheck.verdict(login: login, scopes: nil, repos: try await listRepos())
        } catch {
            return TokenCheck.classify(error)
        }
    }

    /// The scopes of the token itself (GitLab 16.0 and later); nil when the server cannot say.
    private func tokenScopes() async throws -> [String] {
        let (data, _) = try await send("GET", api.appendingPathComponent("personal_access_tokens/self"))
        struct Token: Decodable { let scopes: [String] }
        return try JSONDecoder().decode(Token.self, from: data).scopes
    }

    /// GitLab names the next page in `x-next-page` (empty on the last one) and in a `Link` header.
    static func nextPage(after url: URL, response: HTTPURLResponse) -> URL? {
        if let page = response.value(forHTTPHeaderField: "x-next-page")?.trimmingCharacters(in: .whitespaces) {
            guard !page.isEmpty, var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
            parts.queryItems = (parts.queryItems ?? []).filter { $0.name != "page" } + [URLQueryItem(name: "page", value: page)]
            return parts.url
        }
        guard let link = response.value(forHTTPHeaderField: "Link") else { return nil }
        for entry in link.split(separator: ",") {
            let pieces = entry.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }
            guard pieces.count >= 2, pieces.dropFirst().contains(where: { $0.replacingOccurrences(of: " ", with: "") == #"rel="next""# }),
                  pieces[0].hasPrefix("<"), pieces[0].hasSuffix(">") else { continue }
            return URL(string: String(pieces[0].dropFirst().dropLast()))
        }
        return nil
    }

    /// GitLab has three levels. "internal" is seen by every user of the server, so only "private" counts.
    public func isPrivate(_ repo: RepoRef) async throws -> Bool {
        guard let url = URL(string: api.absoluteString + "/projects/\(try projectPath(repo))") else { throw RepoError.badResponse }
        let data = try await send("GET", url).0
        struct Project: Decodable { let visibility: String }
        guard let found = try? JSONDecoder().decode(Project.self, from: data) else { throw SettingsRepoError.visibilityUnknown(repo: repo.fullName) }
        return found.visibility == "private"
    }

    /// Reads the file on the project's default branch. The revision is the file's `last_commit_id`.
    public func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? {
        let project = try projectPath(repo)
        guard let branch = try await branches.branch(of: project, ask: { try await defaultBranch(project) }) else { return nil }
        do {
            let (data, _) = try await send("GET", try file(project, path, query: "?ref=\(Self.encode(branch))"))
            struct Content: Decodable { let content: String; let encoding: String?; let size: Int?; let last_commit_id: String }
            let c = try JSONDecoder().decode(Content.self, from: data)
            let text: String?
            if c.encoding == nil || c.encoding == "base64" {
                text = Data(base64Encoded: c.content.replacingOccurrences(of: "\n", with: "")).flatMap { String(data: $0, encoding: .utf8) }
            } else {
                text = c.content
            }
            // GitLab sends the whole file at any size; an empty text for a file that has bytes is not it.
            guard let text, !text.isEmpty || (c.size ?? 0) == 0 else { throw RepoError.badResponse }
            return RemoteFile(text: text, revision: c.last_commit_id)
        } catch RepoError.notFound {
            return nil
        }
    }

    /// Without a ref, GitLab lists the default branch; a project without commits answers 404 like a missing folder.
    /// Follows the pages, and throws when they do not end.
    public func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? {
        struct Entry: Decodable { let name: String; let type: String }
        let query = "?per_page=100" + (path.isEmpty ? "" : "&path=\(Self.encode(path))")
        var entries: [DirectoryEntry] = []
        var next = URL(string: api.absoluteString + "/projects/\(try projectPath(repo))/repository/tree" + query)
        var pages = 0
        do {
            while let url = next {
                guard pages < 1000 else { throw RepoError.badResponse }
                let (data, response) = try await send("GET", url)
                guard let batch = try? JSONDecoder().decode([Entry].self, from: data) else { throw RepoError.badResponse }
                entries += batch.map { DirectoryEntry(name: $0.name, kind: $0.type == "tree" ? .directory : .file) }
                next = Self.nextPage(after: url, response: response)
                pages += 1
            }
        } catch RepoError.notFound where pages == 0 {
            return nil
        }
        // GitLab before 17.7 answers an empty list for a folder that does not exist; git keeps no empty folders.
        return entries.isEmpty ? nil : entries
    }

    /// Creates (POST) or updates (PUT) the file on the default branch. An update names the
    /// `last_commit_id` it was read at, so GitLab refuses it when someone saved in between.
    /// Requests over 300 MB are refused with a 413 by default, but a self-managed server can set another size
    /// (https://docs.gitlab.com/administration/instance_limits/#commits-and-files-api-limits), so nothing is
    /// checked here: the refusal becomes `tooLarge`. Over 20 MB, 3 requests per 30 seconds (429).
    public func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
        let project = try projectPath(repo)
        // Asked fresh: a renamed default branch is never written to by its old name.
        let fresh = try await defaultBranch(project)
        await branches.remember(fresh, of: project)
        let branch = fresh ?? "main"
        var body: [String: String] = [
            "branch": branch,
            "commit_message": message,
            "encoding": "base64",
            "content": Data(text.utf8).base64EncodedString(),
        ]
        if let revision { body["last_commit_id"] = revision }
        let payload = try JSONSerialization.data(withJSONObject: body)
        do {
            _ = try await send(revision == nil ? "POST" : "PUT", try file(project, path), body: payload)
        } catch RepoError.http(400, let message) where revision == nil && message.localizedCaseInsensitiveContains("already exists") {
            // Creating a file that someone else created meanwhile.
            throw RepoError.conflict
        }
        // GitLab's answer names only the file and branch, so the new revision is read back. Someone
        // may save in the moment between: then the file no longer holds this text, and the revision
        // handed back is one GitLab will refuse, so the next save is a conflict instead of an overwrite.
        guard let back = try await readFile(repo, path: path) else { throw RepoError.badResponse }
        return back.text == text ? back.revision : Self.superseded + back.revision
    }

    /// Marks a revision that already belongs to someone else's save. It matches no commit id.
    static let superseded = "superseded-"

    /// The project as GitLab's API names it in a path: `group/sub/project`, URL-encoded into one segment.
    /// A repo from another connection is refused before anything is sent.
    private func projectPath(_ repo: RepoRef) throws -> String {
        guard repo.connection == connection, !repo.namespace.isEmpty else { throw RepoError.wrongHost }
        return Self.encode(repo.fullName)
    }

    private func file(_ project: String, _ path: String, query: String = "") throws -> URL {
        guard let url = URL(string: api.absoluteString + "/projects/\(project)/repository/files/\(Self.encode(path))" + query) else {
            throw RepoError.badResponse
        }
        return url
    }

    /// Nil for a project without any commits yet.
    private func defaultBranch(_ project: String) async throws -> String? {
        guard let url = URL(string: api.absoluteString + "/projects/\(project)") else { throw RepoError.badResponse }
        struct Project: Decodable { let default_branch: String? }
        return try JSONDecoder().decode(Project.self, from: try await send("GET", url).0).default_branch
    }

    /// Everything but unreserved characters percent-encoded, `/` included.
    static func encode(_ text: String) -> String {
        text.addingPercentEncoding(withAllowedCharacters: CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")) ?? text
    }

    private func send(_ method: String, _ url: URL, body: Data? = nil) async throws -> (Data, HTTPURLResponse) {
        guard !token.isEmpty else { throw RepoError.noToken }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.cachePolicy = .reloadIgnoringLocalCacheData
        if let body {
            req.httpBody = body
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let data: Data, response: URLResponse
        do {
            (data, response) = try await CredentialGuard(base: api).send(req, with: "Bearer \(token)", session: session)
        } catch let error as URLError where Self.untrustedCertificate.contains(error.code) {
            throw RepoError.untrustedCertificate(host: connection.host)
        }
        guard let http = response as? HTTPURLResponse else { throw RepoError.badResponse }
        if (200..<300).contains(http.statusCode) { return (data, http) }
        throw Self.error(status: http.statusCode, message: Self.message(in: data))
    }

    static let untrustedCertificate: Set<URLError.Code> = [
        .serverCertificateUntrusted, .serverCertificateHasBadDate, .serverCertificateHasUnknownRoot,
        .serverCertificateNotYetValid,
    ]

    /// GitLab puts its reason in `message` (text, or field errors as an object) or in `error`.
    static func message(in data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if let text = object["message"] as? String { return text }
        if let fields = object["message"] as? [String: Any] {
            return fields.keys.sorted().map { key in
                let value = fields[key]
                let text = (value as? [String])?.joined(separator: ", ") ?? (value as? String) ?? ""
                return "\(key) \(text)"
            }.joined(separator: "; ")
        }
        return object["error"] as? String
    }

    static func error(status: Int, message: String?) -> RepoError {
        switch status {
        case 401: return .unauthorized
        case 404: return .notFound
        case 409: return .conflict
        case 413: return .tooLarge
        case 429: return .rateLimited
        default:
            // A stale last_commit_id: "You are attempting to update a file that has changed since you started editing it."
            if status == 400, message?.localizedCaseInsensitiveContains("changed since you started editing") == true { return .conflict }
            return .http(status, message ?? "")
        }
    }
}

/// The default branch per project. Readers that come at the same time share one lookup.
private actor BranchMemory {
    private var lookups: [String: Task<String?, any Error>] = [:]

    /// A lookup that failed or found no branch is forgotten. It runs in its own task, so a cancelled reader does not stop it.
    func branch(of project: String, ask: @escaping @Sendable () async throws -> String?) async throws -> String? {
        let lookup = lookups[project] ?? Task { try await ask() }
        lookups[project] = lookup
        do {
            let branch = try await lookup.value
            if branch == nil, lookups[project] == lookup { lookups[project] = nil }
            return branch
        } catch {
            if lookups[project] == lookup { lookups[project] = nil }
            throw error
        }
    }

    func remember(_ branch: String?, of project: String) {
        lookups[project] = branch.map { name in Task { name } }
    }
}

extension Connection {
    public static let gitLabCom = Connection(provider: .gitlab, host: "gitlab.com")
}
