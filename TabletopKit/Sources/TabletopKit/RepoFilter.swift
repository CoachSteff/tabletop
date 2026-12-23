import Foundation

/// The repos of one service in "Add repos".
public struct RepoGroup: Identifiable, Equatable, Sendable {
    public var connection: Connection
    public var repos: [RepoRef]
    public var id: Connection { connection }

    /// What "Follow all" would follow, and "Unfollow all" unfollow. Nil when that would change nothing.
    public func followAll(_ on: Bool, followed: [RepoRef]) -> BulkFollow? {
        let followed = Set(followed)
        let changing = repos.filter { followed.contains($0) != on }
        return changing.isEmpty ? nil : BulkFollow(connection: connection, repos: changing, on: on)
    }
}

/// Following or unfollowing every repo of one service at once (B-088).
public struct BulkFollow: Equatable, Sendable {
    /// Following up to this many repos at once is easily put right by hand, so it goes without a question.
    public static let followsUnasked = 5

    public var connection: Connection
    /// Only the repos that change.
    public var repos: [RepoRef]
    public var on: Bool

    /// Unfollowing always asks: a list picked by hand is gone after it.
    public var needsConfirmation: Bool { !on || repos.count > Self.followsUnasked }
}

public enum RepoFilter {
    /// The repos the sidebar shows, in their original order. The query matches the owner or the
    /// name, ignoring case; `onlyWithBacklog` hides only repos known to have no BACKLOG.md, so one
    /// still loading or that failed to load stays visible. A search finds the hidden ones too:
    /// otherwise it would say no repo matches one that is followed.
    public static func visible(_ repos: [RepoRef], query: String, onlyWithBacklog: Bool,
                               missing: Set<RepoRef>) -> [RepoRef] {
        let q = trimmed(query)
        guard q.isEmpty else { return repos.filter { matches($0, q) } }
        return onlyWithBacklog ? repos.filter { !missing.contains($0) } : repos
    }

    /// The repos a sidebar search finds that are not followed yet. Nothing without a query.
    public static func notFollowed(_ available: [RepoRef], followed: [RepoRef], query: String) -> [RepoRef] {
        let q = trimmed(query)
        guard !q.isEmpty else { return [] }
        let followed = Set(followed)
        return available.filter { !followed.contains($0) && matches($0, q) }
    }

    /// "Add repos": every repo a connected service lists, per service in the order of `connections`, with
    /// `first` on top. Followed repos a service does not list (any more) are in there too, so they can be
    /// unfollowed. Without a query a connected service with no repos keeps its empty group; a search drops it.
    public static func groups(available: [RepoRef], followed: [RepoRef], connections: [Connection],
                              first: Connection? = nil, query: String = "") -> [RepoGroup] {
        let q = trimmed(query)
        let byConnection = Dictionary(grouping: Set(available).union(followed).filter { q.isEmpty || matches($0, q) }, by: \.connection)
        let others = Set(byConnection.keys).subtracting(connections).sorted { $0.id < $1.id }
        // GitHub leads even when it is not connected and only its followed repos are left.
        var order = connections + others
        for top in [.gitHub, first] {
            if let top, let i = order.firstIndex(of: top) { order.insert(order.remove(at: i), at: 0) }
        }
        return order.compactMap { connection in
            let repos = (byConnection[connection] ?? []).sorted()
            return repos.isEmpty && !q.isEmpty ? nil : RepoGroup(connection: connection, repos: repos)
        }
    }

    private static func trimmed(_ query: String) -> String { query.trimmingCharacters(in: .whitespaces) }

    private static func matches(_ repo: RepoRef, _ query: String) -> Bool {
        repo.fullName.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
    }
}

extension Connection {
    /// The service's name, with the host when that name alone does not say where it is: "Forgejo · git.example.org".
    public var title: String {
        self == .gitHub || self == .codeberg || (provider == .gitlab && host == "gitlab.com") ? service : "\(service) · \(host)"
    }

    /// The service in a sentence: its name, or the host when that name alone does not say where it is.
    public var shortTitle: String { title == service ? service : host }
}
