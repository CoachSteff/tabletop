import Foundation

/// A question parked for the user: a Blocked item whose `Waiting on:` names them.
public struct WaitingQuestion: Equatable, Sendable, Identifiable {
    public var repo: RepoRef
    public var itemID: String
    public var title: String
    /// What follows the name and its comma in the `Waiting on:` line; empty when nothing does.
    public var question: String

    public var id: String { "\(repo.id)#\(itemID)" }

    public init(repo: RepoRef, itemID: String, title: String, question: String) {
        self.repo = repo
        self.itemID = itemID
        self.title = title
        self.question = question
    }
}

public enum WaitingOnMe {
    /// Every Blocked item across these backlogs that waits on `name`, in repo order and then file order.
    /// The name is matched ignoring case and leading spaces, as a whole word, so "Steffen" does not count for "Steff". A blank name matches nothing.
    public static func gather(_ backlogs: [(repo: RepoRef, document: BacklogDocument)], name: String) -> [WaitingQuestion] {
        backlogs.flatMap { repo, document in
            document.items(in: .blocked).compactMap { item -> WaitingQuestion? in
                guard let value = item.field("Waiting on"),
                      let question = question(in: value, for: name) else { return nil }
                return WaitingQuestion(repo: repo, itemID: item.id, title: item.title, question: question)
            }
        }
    }

    /// The question in a `Waiting on:` value when it starts with `name`, or nil when it waits on someone else.
    public static func question(in value: String, for name: String) -> String? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        let v = value.drop(while: { $0.isWhitespace })
        guard v.prefix(name.count).compare(name, options: .caseInsensitive) == .orderedSame else { return nil }
        let rest = v.dropFirst(name.count)
        if let next = rest.first, next.isLetter || next.isNumber { return nil }
        var q = rest.drop(while: { $0.isWhitespace })
        if q.first == "," || q.first == ":" { q = q.dropFirst() }
        return q.trimmingCharacters(in: .whitespaces)
    }
}
