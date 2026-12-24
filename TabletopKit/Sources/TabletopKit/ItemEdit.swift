import Foundation

/// What the item detail form holds. It starts from the item itself, so a form nobody touched
/// gives no edits; an item without a priority badge keeps having none. Only what was changed in the
/// form counts, so a newer version of the item that arrives meanwhile keeps its other fields.
public struct ItemEdit: Equatable, Sendable {
    public var title: String
    public var priority: Priority?
    public var doneWhen: String
    public var notes: String
    public var waitingOn: String
    /// IDs. Only a form that offers to change them gives an edit.
    public var dependsOn: [String]
    /// As with `dependsOn`, only a form that offers to change them gives edits.
    public var acceptance: ChecklistDraft
    public var definitionOfDone: ChecklistDraft
    /// Typed in "Your answer" but not sent yet; it belongs to the form, not to the item.
    public var answer = ""
    private let start: BacklogItem

    public init(_ item: BacklogItem) {
        start = item
        title = item.title
        priority = item.priority
        doneWhen = item.doneWhen ?? ""
        notes = item.field("Notes") ?? ""
        waitingOn = item.field("Waiting on") ?? ""
        dependsOn = item.dependsOn
        acceptance = ChecklistDraft(item.checklist(.acceptance))
        definitionOfDone = ChecklistDraft(item.checklist(.done))
    }

    /// The edits Apply and Send answer make, in order. A typed answer goes last, because it moves the item to Ready.
    /// Throws when 'Done when' is emptied on a Ready or Doing item without acceptance criteria, and when an answer
    /// was typed to a question that no longer waits on `name`; without a name that is not checked. Throws too for a
    /// typed question outside Blocked, where the question cannot change.
    public func ops(for item: BacklogItem, in kind: SectionKind, date: String, name: String? = nil) throws -> [BacklogOp] {
        let id = item.id
        var ops: [BacklogOp] = []
        // Compared as they would be stored, so that a pasted or trailing line break is no change by itself.
        func changed(_ typed: String, from: String, now: String, _ stored: (String) -> String = BacklogText.oneLine) -> String? {
            let value = stored(typed)
            return value != stored(from) && value != stored(now) ? value : nil
        }
        if let title = changed(title, from: start.title, now: item.title) { ops.append(.editTitle(id: id, title: title)) }
        if let priority, priority != start.priority, priority != item.priority { ops.append(.setPriority(id: id, priority: priority)) }
        let criteria = acceptance.changes(for: item, in: .acceptance)
        let checks = criteria.map { BacklogOp.editChecklist(id: id, list: .acceptance, change: $0) }
            + definitionOfDone.changes(for: item, in: .done).map { .editChecklist(id: id, list: .done, change: $0) }
        if let doneWhen = changed(doneWhen, from: start.doneWhen ?? "", now: item.doneWhen ?? "") {
            let listed = item.checklist(.acceptance).count + criteria.reduce(0) { n, change in
                switch change {
                case .add: n + 1
                case .remove: n - 1
                case .tick, .reword: n
                }
            } > 0
            if doneWhen.isEmpty, !listed, kind == .ready || kind == .doing { throw BacklogRuleError.needsDoneWhen(id) }
            // Without a Done when the line goes, unless text below it would then belong to the line above.
            let none = listed && !item.hasTextBelow("Done when") ? nil : BacklogItem.noDoneWhen
            let set = BacklogOp.setField(id: id, key: "Done when", value: doneWhen.isEmpty ? none : doneWhen)
            // The item keeps criteria at every step: what comes first is what the other may then take away.
            ops += doneWhen.isEmpty ? checks + [set] : [set] + checks
        } else {
            ops += checks
        }
        if let notes = changed(notes, from: start.field("Notes") ?? "", now: item.field("Notes") ?? "", BacklogText.lines) {
            ops.append(.setField(id: id, key: "Notes", value: notes))
        }
        if kind == .blocked, let waitingOn = changed(waitingOn, from: start.field("Waiting on") ?? "", now: item.field("Waiting on") ?? "") {
            ops.append(.setField(id: id, key: "Waiting on", value: waitingOn))
        }
        switch unsentQuestion(for: item, in: kind, locked: kind == .doing && item.sprint != nil) {
        case nil: break
        case .closed: throw BacklogRuleError.itemClosed(id)
        case .inSprint: throw BacklogRuleError.inSprint(id)
        case .leftBlocked, .notForYou: throw BacklogRuleError.questionNotBlocked(id)
        }
        if dependsOn != start.dependsOn, dependsOn != item.dependsOn { ops.append(.setDependencies(id: id, ids: dependsOn)) }
        // Also when the item is no longer Blocked: the rule then refuses it aloud instead of dropping it.
        if hasAnswer {
            if let name, kind == .blocked, !item.asks(name) { throw BacklogRuleError.notWaitingOnYou(id) }
            ops.append(.answer(id: id, text: answer, date: date))
        }
        return ops
    }

    private var hasAnswer: Bool { !answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// Why the typed answer can no longer be sent, now that a newer version of the item arrived. Nil while it
    /// can be sent, and when nothing was typed.
    public func unsentAnswer(for item: BacklogItem, in kind: SectionKind, locked: Bool, name: String) -> UnsentReason? {
        guard hasAnswer else { return nil }
        return notBlocked(kind, locked: locked) ?? (item.asks(name) ? nil : .notForYou)
    }

    /// Why the typed question can no longer be saved. Nil while it can be, and when there is no typed question.
    public func unsentQuestion(for item: BacklogItem, in kind: SectionKind, locked: Bool) -> UnsentReason? {
        typedQuestion(on: item) == nil ? nil : notBlocked(kind, locked: locked)
    }

    /// The question as typed in the form, when it differs from the one the form started with and from the one
    /// `item` has now. Pass nil when the item is gone. Nil when the field was emptied: then there is no text to lose.
    public func typedQuestion(on item: BacklogItem?) -> String? {
        let typed = BacklogText.oneLine(waitingOn)
        let known = [start, item].compactMap { $0 }.map { BacklogText.oneLine($0.field("Waiting on") ?? "") }
        return typed.isEmpty || known.contains(typed) ? nil : typed
    }

    /// Back to the question the form started with, which is no edit.
    public mutating func clearQuestion() { waitingOn = start.field("Waiting on") ?? "" }

    private func notBlocked(_ kind: SectionKind, locked: Bool) -> UnsentReason? {
        kind.isClosed ? .closed : locked ? .inSprint : kind != .blocked ? .leftBlocked : nil
    }

    /// The other changes in the form, to save when the answer or the question no longer can be. Leaves out what
    /// `unsentAnswer` and `unsentQuestion` report, and nothing else.
    public func withoutUnsent(for item: BacklogItem, in kind: SectionKind, locked: Bool, name: String) -> ItemEdit {
        var rest = self
        if unsentAnswer(for: item, in: kind, locked: locked, name: name) != nil { rest.answer = "" }
        if unsentQuestion(for: item, in: kind, locked: locked) != nil { rest.clearQuestion() }
        return rest
    }
}

/// Why a typed answer or question can no longer be saved.
public enum UnsentReason: Equatable, Sendable {
    case leftBlocked, notForYou, closed, inSprint

    /// A closed item or one in a sprint takes no other changes either.
    public var canSaveTheRest: Bool { self == .leftBlocked || self == .notForYou }
}

private extension BacklogItem {
    func asks(_ name: String) -> Bool { WaitingOnMe.question(in: field("Waiting on") ?? "", for: name) != nil }
}
