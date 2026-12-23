import Foundation

/// A status action: Block, Done and Drop ask one thing first, Move to does not.
public enum ItemTransition: Equatable, Sendable {
    /// `index` is the place in Blocked, when the item was dragged there.
    case block(question: String, index: Int?)
    case done(evidence: String, commit: String?)
    case drop(reason: String)
    /// To Doing, Ready or Open, chosen in the item sheet.
    case move(to: SectionKind)

    func ops(on id: String, date: String) -> [BacklogOp] {
        switch self {
        case let .block(question, index):
            [.setField(id: id, key: "Waiting on", value: question), .move(id: id, to: .blocked, index: index, date: date)]
        case let .done(evidence, commit):
            [.markDone(id: id, evidence: evidence, commit: commit, date: date)]
        case let .drop(reason):
            [.drop(id: id, reason: reason, date: date)]
        case let .move(target):
            [.move(id: id, to: target, index: nil, date: date)]
        }
    }
}

extension BacklogDocument {
    /// The edits a status action makes. Chosen in the item sheet, the form's draft goes first,
    /// because a closed item can no longer change.
    public func ops(_ transition: ItemTransition, on id: String, draft: ItemEdit?, date: String, name: String? = nil, format: BacklogFormat = BacklogFormat()) throws -> [BacklogOp] {
        guard let draft else { return transition.ops(on: id, date: date) }
        guard let item = item(id), let kind = sectionKind(of: id) else { throw BacklogRuleError.noSuchItem(id) }
        var edits = try draft.ops(for: item, in: kind, date: date, name: name)
        if case let .answer(_, text, _, _)? = edits.last {
            // An answer that goes where Move to points needs no move after it.
            if transition == .move(to: .ready) { return edits }
            // The action decides where the item ends up, so its answer does not have to wait for criteria.
            let noCriteria = try upgradingIfNeeded(edits.dropLast()).reduce(self) { try $0.applying($1, format: format) }.item(id)?.hasCriteria != true
            if noCriteria || transition == .move(to: .open) {
                edits[edits.count - 1] = .answer(id: id, text: text, date: date, to: .open)
            }
            if transition == .move(to: .open) { return edits }
        }
        return edits + transition.ops(on: id, date: date)
    }
}
