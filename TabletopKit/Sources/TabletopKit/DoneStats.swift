import Foundation

/// How a repo's recent sprints went, read from its Done items only.
public struct DoneStats: Equatable, Sendable {
    public enum FirstAttempt: Equatable, Sendable {
        /// No Done item in the window carries `attempts:`.
        case notTracked
        /// `first` of `tracked` items closed on attempt 1.
        case share(first: Int, tracked: Int)
    }

    public static let windowDays = 30

    /// Done items whose `Done:` date lies within the window.
    public var count: Int
    /// Median days from `Added:` to `Done:`, nil when no item has both dates.
    public var medianLeadDays: Double?
    /// Items in the window left out of the lead time: `Added:` missing, unreadable or after `Done:`.
    public var skipped: Int
    public var firstAttempt: FirstAttempt
    /// Items in the window whose `source:` mentions "review".
    public var fromReview: Int
    /// Done items with no readable `Done:` date, so outside every window.
    public var undated: Int
}

extension BacklogDocument {
    /// Stats over Done items closed in the 30 days up to and including `today` (`yyyy-MM-dd`).
    public func doneStats(today: String) -> DoneStats {
        var stats = DoneStats(count: 0, medianLeadDays: nil, skipped: 0, firstAttempt: .notTracked, fromReview: 0, undated: 0)
        guard let now = CheckAge.date(today) else { return stats }
        let done = sections.filter { $0.kind == .done }.flatMap(\.items)
        var leads: [Int] = []
        var attempts: [Int] = []
        for item in done {
            guard let doneDate = Self.leadingDate(item.field("Done")) else { stats.undated += 1; continue }
            guard let age = Self.days(from: doneDate, to: now), (0...DoneStats.windowDays).contains(age) else { continue }
            stats.count += 1
            let added = item.field("Added")
            if let addedDate = Self.leadingDate(added), let lead = Self.days(from: addedDate, to: doneDate), lead >= 0 {
                leads.append(lead)
            } else {
                stats.skipped += 1
            }
            if let source = Self.part("source", of: added), source.localizedCaseInsensitiveContains("review") {
                stats.fromReview += 1
            }
            if let n = item.attempts { attempts.append(n) }
        }
        if !leads.isEmpty {
            let sorted = leads.sorted()
            let mid = sorted.count / 2
            stats.medianLeadDays = sorted.count.isMultiple(of: 2)
                ? Double(sorted[mid - 1] + sorted[mid]) / 2 : Double(sorted[mid])
        }
        if !attempts.isEmpty {
            stats.firstAttempt = .share(first: attempts.filter { $0 == 1 }.count, tracked: attempts.count)
        }
        return stats
    }

    static func leadingDate(_ value: String?) -> Date? {
        guard let value else { return nil }
        return CheckAge.date(String(value.trimmingCharacters(in: .whitespaces).prefix(10)))
    }

    static func days(from: Date, to: Date) -> Int? {
        CheckAge.calendar.dateComponents([.day], from: from, to: to).day
    }

    /// The text after `key:` in a `date · key: value · …` field, up to the next ` · `.
    static func part(_ key: String, of value: String?) -> String? {
        guard let value else { return nil }
        for piece in value.components(separatedBy: " · ") {
            let p = piece.trimmingCharacters(in: .whitespaces)
            if p.lowercased().hasPrefix(key + ":") {
                return p.dropFirst(key.count + 1).trimmingCharacters(in: .whitespaces)
            }
        }
        return nil
    }
}

extension BacklogItem {
    /// The attempt count, from an `- Attempts: N` line or an `attempts: N` part of the Done line.
    var attempts: Int? {
        let raw = field("Attempts") ?? BacklogDocument.part("attempts", of: field("Done"))
        guard let raw else { return nil }
        return Int(raw.prefix(while: \.isNumber))
    }
}
