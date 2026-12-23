import Foundation

/// How an open BACKLOG.md board is shown. `allCases` is what the control on the board offers, in this order.
public enum BoardLayout: String, CaseIterable, Identifiable, Sendable {
    case list, kanban

    public static let `default` = BoardLayout.list

    /// The stored value read back, with anything unknown falling back to List.
    public init(stored: String?) {
        self = stored.flatMap(BoardLayout.init(rawValue:)) ?? .default
    }

    public var id: String { rawValue }

    /// The Kanban columns, in this order: every section except Dropped.
    public static let kanbanColumns: [SectionKind] = [.doing, .ready, .open, .blocked, .done]
}

/// The layout chosen for each board, stored as one dictionary from `RepoRef.id` to the layout's raw value.
public struct BoardLayouts: Equatable, Sendable {
    /// The key in UserDefaults.
    public static let storageKey = "boardLayouts"

    /// What is stored. A layout from a newer version stays in it until this board is given another one here.
    public private(set) var stored: [String: String]

    public init(stored: [String: Any]?) {
        self.stored = (stored ?? [:]).compactMapValues { $0 as? String }
    }

    public subscript(repo: RepoRef) -> BoardLayout {
        get { BoardLayout(stored: stored[repo.id]) }
        set { stored[repo.id] = newValue.rawValue }
    }
}
