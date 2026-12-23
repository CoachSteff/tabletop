import Foundation

/// How an open BACKLOG.md board is shown. `offered` is what the control on the board offers, in this order.
public enum BoardLayout: String, CaseIterable, Identifiable, Sendable {
    case list, kanban, flow

    public static let `default` = BoardLayout.list

    /// Flow exists only with its switch on (B-164). Off, nothing offers it and a stored "flow" reads as List.
    public static func offered(flow: Bool = false) -> [BoardLayout] { allCases.filter { flow || $0 != .flow } }

    /// The stored value read back, with anything unknown or not offered falling back to List.
    public init(stored: String?, offered: [BoardLayout] = offered()) {
        self = offered.first { $0.rawValue == stored } ?? .default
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
    private let offered: [BoardLayout]

    public init(stored: [String: Any]?, offered: [BoardLayout] = BoardLayout.offered()) {
        self.offered = offered
        self.stored = (stored ?? [:]).compactMapValues { $0 as? String }
    }

    public subscript(repo: RepoRef) -> BoardLayout {
        get { BoardLayout(stored: stored[repo.id], offered: offered) }
        set { stored[repo.id] = newValue.rawValue }
    }
}
