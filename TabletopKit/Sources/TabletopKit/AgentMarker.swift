import Foundation

/// Who put an item on the backlog, as far as the row needs to know.
public enum AgentMarker: Equatable, Sendable {
    /// An agent added it or promoted it, and nothing waits on the user.
    case byAgent
    /// An agent promoted it and the user has not confirmed the promotion yet.
    case awaitingConfirmation
}

extension BacklogItem {
    /// Nil for the user's own items. An item counts as an agent's when it has a `Promoted:` line
    /// (the backlog skill's promotion marker), or when its `source:` does not start with `name`, the
    /// user's name, and names a session, sprint, worker or Claude.
    public func agentMarker(name: String) -> AgentMarker? {
        if let promoted = field("Promoted") {
            return Self.isConfirmed(promoted) ? .byAgent : .awaitingConfirmation
        }
        guard let source, Self.isAgentSource(source, name: name) else { return nil }
        return .byAgent
    }

    /// The marker for a row in `kind`: once an item is Done or Dropped its promotion no longer
    /// waits on anyone, so it reads as a plain agent item.
    public func agentMarker(in kind: SectionKind?, name: String) -> AgentMarker? {
        guard let marker = agentMarker(name: name) else { return nil }
        return kind?.isClosed == true ? .byAgent : marker
    }

    /// The `source:` part of the `Added:` line, or a separate `Source:` line.
    var source: String? {
        if let added = field("Added"),
           let part = added.components(separatedBy: "·")
               .map({ $0.trimmingCharacters(in: .whitespaces) })
               .first(where: { $0.lowercased().hasPrefix("source:") }) {
            return part.dropFirst("source:".count).trimmingCharacters(in: .whitespaces)
        }
        return field("Source")
    }

    /// `Promoted: <date> · by: <who> · confirmed: <date>`; any `confirmed:` part counts.
    static func isConfirmed(_ promoted: String) -> Bool {
        promoted.components(separatedBy: "·")
            .contains { $0.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("confirmed:") }
    }

    /// The name is matched as for `Waiting on:`; a blank one matches no source.
    static func isAgentSource(_ source: String, name: String) -> Bool {
        guard WaitingOnMe.question(in: source, for: name) == nil else { return false }
        let words = source.lowercased()
            .components(separatedBy: CharacterSet.letters.inverted)
            .filter { !$0.isEmpty }
        return words.contains { ["session", "sprint", "worker", "claude"].contains($0) }
    }
}
