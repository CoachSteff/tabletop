import Foundation

/// What GitHub said about a pasted token, so setup can say what to do next (B-048).
/// Only a `.valid` token is worth keeping; none of the cases carries the token itself.
public enum TokenCheck: Equatable, Sendable {
    case valid(login: String, repos: [RepoRef])
    /// Mistyped, expired or revoked.
    case invalid
    /// GitHub knows the token, but it cannot read and write the backlogs.
    case insufficient(Missing)
    /// GitHub could not be reached at all.
    case offline
    /// Anything else, such as a rate limit or a GitHub outage.
    case failed(RepoError)

    /// The service answered and turned this token down, so trying the same one again has no use.
    public var refusesToken: Bool {
        switch self {
        case .invalid, .insufficient: true
        case .valid, .offline, .failed: false
        }
    }

    public enum Missing: Equatable, Sendable {
        /// A classic token without the `repo` scope.
        case repoScope
        /// A token that reaches no repository, such as a fine-grained one with none selected.
        case repoAccess
        /// An organisation has to approve or authorise the token first (SAML single sign-on, token policy).
        case organisation
    }

    /// Classic tokens list their scopes in `X-OAuth-Scopes`; fine-grained tokens send no such header,
    /// so for them the repo list is what tells.
    static func verdict(login: String, scopes: String?, repos: [RepoRef]) -> TokenCheck {
        if let scopes, !scopes.split(separator: ",").contains(where: { $0.trimmingCharacters(in: .whitespaces) == "repo" }) {
            return .insufficient(.repoScope)
        }
        return repos.isEmpty ? .insufficient(.repoAccess) : .valid(login: login, repos: repos)
    }

    /// The URL errors that mean "no way to GitHub", as opposed to GitHub saying no.
    static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost,
        .dnsLookupFailed, .timedOut, .dataNotAllowed, .internationalRoamingOff, .secureConnectionFailed,
    ]

    static func classify(_ error: Error) -> TokenCheck {
        switch error {
        case let e as URLError where offlineCodes.contains(e.code):
            return .offline
        case RepoError.unauthorized, RepoError.noToken:
            return .invalid
        case RepoError.http(403, let message):
            let m = message.lowercased()
            if m.contains("saml") || m.contains("organization") || m.contains("forbids access") {
                return .insufficient(.organisation)
            }
            return .insufficient(.repoAccess)
        case let e as RepoError:
            return .failed(e)
        default:
            return .failed(.badResponse)
        }
    }
}
