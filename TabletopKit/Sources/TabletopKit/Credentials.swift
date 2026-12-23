import Foundation

/// Where secrets are kept on this device, by account name: the Keychain in the app, a dictionary in tests.
public protocol SecretStore: Sendable {
    func secret(account: String) -> String?
    func setSecret(_ secret: String?, account: String)
}

/// One credential per connection, each in its own account of the store. Never synced.
public struct Credentials: Sendable {
    public let store: any SecretStore

    public init(store: any SecretStore) {
        self.store = store
    }

    /// github.com keeps the account its token had before connections existed, so that token is
    /// read where it is: nothing is copied, rewritten or deleted by the update.
    public static func account(for connection: Connection) -> String {
        connection == .gitHub ? "github-token" : "token:\(connection.id)"
    }

    public func credential(for connection: Connection) -> String? {
        store.secret(account: Self.account(for: connection)).flatMap { $0.isEmpty ? nil : $0 }
    }

    /// A token as pasted, without the spaces and line breaks a copy can carry around it.
    public static func cleaned(_ token: String) -> String {
        token.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Nil or empty removes this connection's credential and no other.
    public func setCredential(_ credential: String?, for connection: Connection) {
        let trimmed = credential.map(Self.cleaned)
        store.setSecret(trimmed?.isEmpty == false ? trimmed : nil, account: Self.account(for: connection))
    }
}

/// The one gate a credential passes on its way out. An adapter's credential goes only to an
/// `https` request on the adapter's own API base (same scheme, host and port, path beneath it);
/// anything else throws `RepoError.wrongHost` before it is sent. Redirects elsewhere are refused.
public struct CredentialGuard: Sendable {
    public let base: URL

    public init(base: URL) {
        self.base = base
    }

    public func allows(_ url: URL?) -> Bool {
        guard let url, url.scheme?.lowercased() == "https", base.scheme?.lowercased() == "https",
              let host = url.host?.lowercased(), host == base.host?.lowercased(),
              (url.port ?? 443) == (base.port ?? 443) else { return false }
        let root = base.path.hasSuffix("/") ? base.path : base.path + "/"
        return root == "/" || url.path == base.path || url.path.hasPrefix(root)
    }

    /// The request with `value` as its Authorization header, or `wrongHost` without it.
    public func authorize(_ request: URLRequest, with value: String) throws -> URLRequest {
        guard allows(request.url) else { throw RepoError.wrongHost }
        var request = request
        request.setValue(value, forHTTPHeaderField: "Authorization")
        return request
    }

    /// Sends an authorized request so that a redirect can never carry the credential to another origin.
    public func send(_ request: URLRequest, with value: String, session: URLSession) async throws -> (Data, URLResponse) {
        try await session.data(for: authorize(request, with: value), delegate: RedirectGate(guard: self))
    }
}

/// Follows a redirect only within the guard's API base; any other redirect ends the request with the 3xx.
final class RedirectGate: NSObject, URLSessionTaskDelegate, Sendable {
    let gate: CredentialGuard

    init(guard gate: CredentialGuard) {
        self.gate = gate
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest) async -> URLRequest? {
        gate.allows(request.url) ? request : nil
    }
}
