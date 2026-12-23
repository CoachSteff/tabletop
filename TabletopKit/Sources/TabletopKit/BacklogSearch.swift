import Foundation

/// The items of one section that match a search, in file order.
public struct SectionMatches: Equatable, Sendable {
    public let kind: SectionKind
    public let items: [BacklogItem]
}

public enum BacklogSearch {
    /// Whether the query is empty once spaces are trimmed, so the list shows as usual.
    public static func isEmpty(_ query: String) -> Bool {
        query.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// Whether the item's ID or title contains the query, ignoring case and accents.
    public static func matches(_ item: BacklogItem, query: String) -> Bool {
        matches(id: item.id, title: item.title, query: query)
    }

    /// The one rule, for items and for the tasks of a Backlog.md (MrLesk) board.
    static func matches(id: String, title: String, query: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return true }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        return id.range(of: q, options: options) != nil || title.range(of: q, options: options) != nil
    }

    /// Every section with at least one match, in section order, whatever is collapsed on screen.
    public static func results(in doc: BacklogDocument, query: String) -> [SectionMatches] {
        SectionKind.allCases.compactMap { kind in
            let items = doc.items(in: kind).filter { matches($0, query: query) }
            return items.isEmpty ? nil : SectionMatches(kind: kind, items: items)
        }
    }

    /// The same for a Backlog.md (MrLesk) board: sections with only their matches. An empty query leaves the board as it is.
    public static func results(in sections: [UpstreamSection], query: String) -> [UpstreamSection] {
        guard !isEmpty(query) else { return sections }
        return sections.compactMap { section in
            var section = section
            section.rows.removeAll { !matches(id: $0.task.id, title: $0.task.title, query: query) }
            return section.rows.isEmpty ? nil : section
        }
    }
}
