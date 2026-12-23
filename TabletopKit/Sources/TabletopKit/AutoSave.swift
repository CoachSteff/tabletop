import Foundation

/// When an applied change saves by itself: a fixed quiet time after the last edit, so a burst
/// of quick edits becomes one save (and one commit) instead of one per tap.
public struct AutoSave: Sendable, Equatable {
    public static let quiet: TimeInterval = 10

    public private(set) var lastEdit: Date?

    public init() {}

    public mutating func edited(at time: Date) {
        lastEdit = time
    }

    /// Nil when there is nothing waiting to save.
    public var dueAt: Date? { lastEdit.map { $0.addingTimeInterval(Self.quiet) } }

    public func isDue(at now: Date) -> Bool {
        guard let dueAt else { return false }
        return now >= dueAt
    }

    /// A save has started: the edits so far are on their way.
    public mutating func saving() {
        lastEdit = nil
    }
}
