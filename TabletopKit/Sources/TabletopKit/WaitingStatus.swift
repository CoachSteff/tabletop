/// Whether a followed repo was looked at for questions.
public enum RepoCheck: Equatable, Sendable {
    /// Its backlog is loaded, or it has none.
    case checked
    /// Loading, or still to start.
    case pending
    /// Could not be read, with the reason in words when there is one.
    case failed(String?)
}

/// How much of the followed list "Waiting on me" speaks for: all is clear only once every repo is checked (B-097).
public struct WaitingStatus: Equatable, Sendable {
    /// The repos that failed for the same reason.
    public struct Failure: Equatable, Sendable {
        public var reason: String?
        public var repos: [RepoRef]

        public init(reason: String?, repos: [RepoRef]) {
            self.reason = reason
            self.repos = repos
        }
    }

    public enum Screen: Equatable, Sendable {
        case allClear, loading, list
    }

    public private(set) var pending = 0
    /// One entry per reason, in the order the reasons first come up.
    public private(set) var failures: [Failure] = []

    public init(_ checks: [(repo: RepoRef, check: RepoCheck)]) {
        for (repo, check) in checks {
            switch check {
            case .checked: break
            case .pending: pending += 1
            case .failed(let reason):
                if let i = failures.firstIndex(where: { $0.reason == reason }) { failures[i].repos.append(repo) }
                else { failures.append(Failure(reason: reason, repos: [repo])) }
            }
        }
    }

    public var failedRepos: [RepoRef] { failures.flatMap(\.repos) }
    public var allChecked: Bool { pending == 0 && failures.isEmpty }

    /// The list also carries the warning, so a failed repo shows it even without a question.
    public func screen(hasQuestions: Bool) -> Screen {
        if hasQuestions || !failures.isEmpty { return .list }
        return allChecked ? .allClear : .loading
    }

    /// The count for the sidebar, which says when there may be more: "3+", or "?" when none is known yet (B-103).
    /// Nil when every repo is checked and nothing waits.
    public func badge(questions: Int) -> String? {
        if allChecked { return questions == 0 ? nil : "\(questions)" }
        return questions == 0 ? "?" : "\(questions)+"
    }
}

/// Reading loaded backlogs again. A board stays on screen when that fails, so this remembers that its repo
/// is no longer checked, and why, until a read or a save succeeds (B-104).
public struct Rechecks<Reason> {
    private enum Mark {
        case running
        case failed(Reason?)
    }

    private var marks: [RepoRef: Mark] = [:]

    public init() {}

    /// Asked for by hand, so the repo shows as loading instead of failed.
    public mutating func started(_ repo: RepoRef) { marks[repo] = .running }

    public mutating func failed(_ repo: RepoRef, _ reason: Reason?) { marks[repo] = .failed(reason) }

    /// The copy here is what the service holds.
    public mutating func succeeded(_ repo: RepoRef) {
        if marks[repo] != nil { marks[repo] = nil }
    }

    /// Neither a success nor a failure: what was known before still holds.
    public mutating func cancelled(_ repo: RepoRef) {
        if case .running = marks[repo] { marks[repo] = .failed(nil) }
    }

    /// The check of a repo whose backlog is loaded.
    public func check(_ repo: RepoRef, words: (Reason) -> String) -> RepoCheck {
        switch marks[repo] {
        case nil: .checked
        case .running: .pending
        case .failed(let reason): .failed(reason.map(words))
        }
    }
}
