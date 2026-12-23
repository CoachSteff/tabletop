import Foundation

/// The Forgejo adapter, for Codeberg and any other Forgejo install: list repos, read a file,
/// write a file. The connection's host may carry a port and a subpath (`example.org/forgejo`);
/// the API is always `https://<host>/api/v1`.
public struct ForgejoClient: RepositoryProvider {
    public let connection: Connection
    public var token: String
    var session: URLSession = .shared
    static let pageSize = 50

    public init(connection: Connection = .codeberg, token: String) {
        self.connection = connection
        self.token = token
    }

    /// Nil when the host does not make an https URL with a host in it.
    var api: URL? {
        guard let url = URL(string: "https://\(connection.host)/api/v1"), url.host?.isEmpty == false else { return nil }
        return url
    }

    /// Follows the pages until the server says there is no next one.
    public func listRepos() async throws -> [RepoRef] {
        var repos: [RepoRef] = []
        var page = 1
        while true {
            let (data, response) = try await send("GET", "/user/repos?limit=\(Self.pageSize)&page=\(page)")
            struct Repo: Decodable { let name: String; let owner: Owner; struct Owner: Decodable { let login: String } }
            guard let batch = try? JSONDecoder().decode([Repo].self, from: data) else { throw RepoError.badResponse }
            repos += batch.map { RepoRef(connection: connection, namespace: [$0.owner.login], name: $0.name) }
            // Forgejo sends a Link header with rel="next" while more pages follow.
            let more = if let link = response.value(forHTTPHeaderField: "Link") {
                link.contains(#"rel="next""#)
            } else {
                batch.count >= Self.pageSize
            }
            if !more || batch.isEmpty || page >= 1000 { break }
            page += 1
        }
        return repos.sorted()
    }

    public func isPrivate(_ repo: RepoRef) async throws -> Bool {
        guard repo.connection == connection, repo.namespace.count == 1 else { throw RepoError.wrongHost }
        let parts = [repo.owner, repo.name].map { $0.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed.subtracting(["/"])) ?? $0 }
        let data = try await send("GET", "/repos/\(parts[0])/\(parts[1])").0
        struct Repo: Decodable { let `private`: Bool }
        guard let found = try? JSONDecoder().decode(Repo.self, from: data) else { throw SettingsRepoError.visibilityUnknown(repo: repo.fullName) }
        return found.`private`
    }

    /// Without a ref, Forgejo reads the repo's default branch. The revision is the blob sha.
    public func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? {
        do {
            let data = try await send("GET", try contents(repo, path)).0
            struct Content: Decodable { let content: String?; let sha: String; let size: Int?; let type: String?; let last_commit_sha: String? }
            guard let c = try? JSONDecoder().decode(Content.self, from: data) else { throw RepoError.badResponse }
            let cleaned = (c.content ?? "").replacingOccurrences(of: "\n", with: "")
            var found = Data(base64Encoded: cleaned)
            // Over the server's DEFAULT_MAX_BLOB_SIZE (10 MiB) Forgejo leaves the content out.
            if cleaned.isEmpty, let size = c.size, size > 0 {
                guard c.type ?? "file" == "file" else { throw RepoError.badResponse }
                found = try await raw(repo, path: path, commit: c.last_commit_sha, size: size)
            }
            guard let bytes = found, let text = String(data: bytes, encoding: .utf8) else { throw RepoError.badResponse }
            return RemoteFile(text: text, revision: c.sha)
        } catch RepoError.notFound {
            return nil
        }
    }

    /// The bytes of a file too large for the contents answer, at the commit that answer named (the
    /// blob endpoint has the same limit). Never returns a part of it, and a missing file is an
    /// error: it was there a moment ago.
    private func raw(_ repo: RepoRef, path: String, commit: String?, size: Int) async throws -> Data {
        var endpoint = try contents(repo, path, "raw")
        if let commit { endpoint += "?ref=\(commit)" }
        do {
            let data = try await send("GET", endpoint).0
            guard data.count == size else { throw RepoError.badResponse }
            return data
        } catch RepoError.notFound {
            throw RepoError.badResponse
        }
    }

    /// The contents endpoint lists a whole directory in one answer; it has no pages. Should a server page it
    /// after all, the count or the Link header says so, and that is not taken for the whole list.
    public func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? {
        do {
            let (data, response) = try await send("GET", try contents(repo, path))
            struct Entry: Decodable { let name: String; let type: String }
            // A file answers with one object instead of a list.
            if (try? JSONDecoder().decode(Entry.self, from: data)) != nil { return nil }
            guard let entries = try? JSONDecoder().decode([Entry]?.self, from: data) ?? [],
                  response.value(forHTTPHeaderField: "Link")?.contains(#"rel="next""#) != true,
                  response.value(forHTTPHeaderField: "X-Total-Count").flatMap(Int.init) ?? entries.count <= entries.count
            else { throw RepoError.badResponse }
            return entries.map { DirectoryEntry(name: $0.name, kind: $0.type == "dir" ? .directory : .file) }
        } catch RepoError.notFound {
            return nil
        }
    }

    /// No size limit is documented for a write through the contents API (`[repository.upload] FILE_MAX_SIZE` is
    /// about uploads: https://forgejo.org/docs/latest/admin/config-cheat-sheet/), and a server or the proxy in
    /// front of it sets its own, so nothing is checked here: its refusal becomes `tooLarge`.
    /// Creates with POST, updates with PUT naming the sha it was read at; both on the default branch.
    public func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
        let endpoint = try contents(repo, path)
        var body = ["message": message, "content": Data(text.utf8).base64EncodedString()]
        if let revision { body["sha"] = revision }
        let payload = try JSONSerialization.data(withJSONObject: body)
        let data = try await send(revision == nil ? "POST" : "PUT", endpoint, body: payload).0
        struct Result: Decodable { let content: Content; struct Content: Decodable { let sha: String } }
        guard let result = try? JSONDecoder().decode(Result.self, from: data) else { throw RepoError.badResponse }
        return result.content.sha
    }

    /// Asks the server who the token belongs to and which repos it reaches, before the token is kept.
    public func checkToken() async -> TokenCheck {
        do {
            let data = try await send("GET", "/user").0
            struct User: Decodable { let login: String }
            guard let login = try? JSONDecoder().decode(User.self, from: data).login else { throw RepoError.badResponse }
            return TokenCheck.verdict(login: login, scopes: nil, repos: try await listRepos())
        } catch {
            return TokenCheck.classify(error)
        }
    }

    /// The release the server runs, as `/api/v1/version` reports it (`15.0.3+gitea-1.22.0`).
    public func version() async throws -> String {
        let data = try await send("GET", "/version").0
        struct Version: Decodable { let version: String }
        guard let found = try? JSONDecoder().decode(Version.self, from: data).version else { throw RepoError.badResponse }
        return found
    }

    /// A repo from another connection is refused before anything is sent.
    private func contents(_ repo: RepoRef, _ path: String, _ endpoint: String = "contents") throws -> String {
        guard repo.connection == connection, repo.namespace.count == 1 else { throw RepoError.wrongHost }
        let parts = [repo.owner, repo.name] + path.split(separator: "/").map(String.init)
        let encoded = parts.map { $0.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed.subtracting(["/"])) ?? $0 }
        return (["/repos", encoded[0], encoded[1], endpoint] + encoded.dropFirst(2)).joined(separator: "/")
    }

    static let certificateErrors: Set<URLError.Code> = [
        .serverCertificateUntrusted, .serverCertificateHasBadDate, .serverCertificateHasUnknownRoot, .serverCertificateNotYetValid,
    ]

    private func send(_ method: String, _ path: String, body: Data? = nil) async throws -> (Data, HTTPURLResponse) {
        guard !token.isEmpty else { throw RepoError.noToken }
        guard let api, let url = URL(string: api.absoluteString + path) else { throw RepoError.wrongHost }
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
            (data, response) = try await CredentialGuard(base: api).send(req, with: "token \(token)", session: session)
        } catch let e as URLError where Self.certificateErrors.contains(e.code) {
            throw RepoError.untrustedCertificate(host: connection.host)
        }
        guard let http = response as? HTTPURLResponse else { throw RepoError.badResponse }
        if (200..<300).contains(http.statusCode) { return (data, http) }
        let message = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["message"] as? String
        throw Self.error(status: http.statusCode, message: message)
    }

    static func error(status: Int, message: String?) -> RepoError {
        switch status {
        case 401: return .unauthorized
        case 404: return .notFound
        // A stale sha is a 409; creating a file that exists meanwhile is a 422 that says so.
        case 409: return .conflict
        case 422 where message?.localizedCaseInsensitiveContains("already exists") == true: return .conflict
        case 413: return .tooLarge
        case 422 where message?.localizedCaseInsensitiveContains("too large") == true: return .tooLarge
        case 429: return .rateLimited
        default: return .http(status, message ?? "")
        }
    }
}
