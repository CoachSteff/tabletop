/// Counts the saves of each settings repo, so a read that was under way when one finished can be told
/// apart: what it found may be older than what was written (B-109).
public struct SettingsSaves: Sendable {
    private var count: [RepoRef: Int] = [:]

    public init() {}

    /// A save of the settings file in `repo` went through.
    public mutating func finished(_ repo: RepoRef) { count[repo, default: 0] += 1 }

    /// Taken when a read starts.
    public func mark(_ repo: RepoRef) -> Int { count[repo, default: 0] }

    /// No save finished since `mark` was taken, so what the read found can be used.
    public func isCurrent(_ mark: Int, of repo: RepoRef) -> Bool { mark == self.mark(repo) }
}
