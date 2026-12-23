import Foundation

/// How long ago an Open or Blocked item was last checked. An undated "still open" is a rumour.
public struct CheckAge: Equatable, Sendable {
    /// Whole days since the `Checked:` date, or nil when it is missing or unreadable.
    public var days: Int?

    public static let staleAfterDays = 14

    public var isStale: Bool { days.map { $0 > Self.staleAfterDays } ?? true }
}

extension BacklogItem {
    /// The check age of this item, or nil when its section does not track checks
    /// (only Open and Blocked do). `today` is `yyyy-MM-dd`.
    public func checkAge(in section: SectionKind?, today: String) -> CheckAge? {
        guard section == .open || section == .blocked else { return nil }
        guard let raw = field("Checked")?.trimmingCharacters(in: .whitespaces),
              let checked = CheckAge.date(String(raw.prefix(10))),
              let now = CheckAge.date(today),
              let days = CheckAge.calendar.dateComponents([.day], from: checked, to: now).day
        else { return CheckAge(days: nil) }
        return CheckAge(days: max(0, days))
    }
}

extension CheckAge {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    static func date(_ text: String) -> Date? {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard text.count == 10, parts.count == 3,
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]) else { return nil }
        let components = DateComponents(year: y, month: m, day: d)
        guard components.isValidDate(in: calendar) else { return nil }
        return calendar.date(from: components)
    }
}
