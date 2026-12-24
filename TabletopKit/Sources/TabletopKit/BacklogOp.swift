import Foundation

/// One edit to a backlog. Edits are kept as a list rather than applied once, so that after a
/// conflict they can be replayed on top of the newer file from GitHub.
public enum BacklogOp: Equatable, Sendable {
    case add(id: String, title: String, priority: Priority, doneWhen: String?, notes: String?, source: String, date: String)
    case editTitle(id: String, title: String)
    case setPriority(id: String, priority: Priority)
    case setField(id: String, key: String, value: String?)
    /// The IDs in the item's `Depends on` line; none removes the line. The only edit that writes it (B-122).
    case setDependencies(id: String, ids: [String])
    /// One line of one of the item's checklists. The only edit that writes them (B-121).
    case editChecklist(id: String, list: ChecklistKind, change: ChecklistChange)
    case move(id: String, to: SectionKind, index: Int?, date: String)
    case reorder(id: String, index: Int)
    case markDone(id: String, evidence: String, commit: String?, date: String)
    case drop(id: String, reason: String, date: String)
    case stampChecked(id: String, date: String)
    /// Steff's answer to a parked question: one `- Answer:` line after `Waiting on:`, and the item to the top of Ready,
    /// or of Open, which needs no Done when.
    case answer(id: String, text: String, date: String, to: SectionKind = .ready)
    case createFile(project: String, date: String)
    /// Set fields of the `autopilot:` block in the frontmatter.
    case setAutopilot([AutopilotChange])
    /// Put the known `format_version` in a file without one, before the first edit that needs it. No other edit does.
    case upgradeFormat

    public var itemID: String? {
        switch self {
        case .add(let id, _, _, _, _, _, _), .editTitle(let id, _), .setPriority(let id, _),
             .setField(let id, _, _), .setDependencies(let id, _), .editChecklist(let id, _, _), .move(let id, _, _, _), .reorder(let id, _),
             .markDone(let id, _, _, _), .drop(let id, _, _), .stampChecked(let id, _), .answer(let id, _, _, _):
            return id
        case .createFile, .setAutopilot, .upgradeFormat:
            return nil
        }
    }

    /// Whether this writes a shape that came with version 1, so the file has to have that version first.
    var needsFormatVersion: Bool {
        switch self {
        case .setDependencies(_, let ids): return !ids.isEmpty
        case .editChecklist(_, _, .remove): return false
        case .editChecklist: return true
        default: return false
        }
    }

    /// The edit with the items it depends on under the IDs they were given in a rebase.
    func renumberingDependencies(_ renamed: [String: String]) -> BacklogOp {
        guard case let .setDependencies(id, ids) = self else { return self }
        return .setDependencies(id: id, ids: ids.map { renamed[$0] ?? $0 })
    }

    func replacingID(_ newID: String) -> BacklogOp {
        switch self {
        case let .add(_, t, p, d, n, s, date): return .add(id: newID, title: t, priority: p, doneWhen: d, notes: n, source: s, date: date)
        case let .editTitle(_, t): return .editTitle(id: newID, title: t)
        case let .setPriority(_, p): return .setPriority(id: newID, priority: p)
        case let .setField(_, k, v): return .setField(id: newID, key: k, value: v)
        case let .setDependencies(_, ids): return .setDependencies(id: newID, ids: ids)
        case let .editChecklist(_, list, change): return .editChecklist(id: newID, list: list, change: change)
        case let .move(_, to, i, d): return .move(id: newID, to: to, index: i, date: d)
        case let .reorder(_, i): return .reorder(id: newID, index: i)
        case let .markDone(_, e, c, d): return .markDone(id: newID, evidence: e, commit: c, date: d)
        case let .drop(_, r, d): return .drop(id: newID, reason: r, date: d)
        case let .stampChecked(_, d): return .stampChecked(id: newID, date: d)
        case let .answer(_, t, d, to): return .answer(id: newID, text: t, date: d, to: to)
        case .createFile, .setAutopilot, .upgradeFormat: return self
        }
    }

    /// Short phrase for the commit message.
    var summary: String {
        switch self {
        case .add(let id, _, _, _, _, _, _): return "add \(id)"
        case .editTitle(let id, _): return "\(id) retitled"
        case .setPriority(let id, let p): return "\(id) \(p.rawValue)"
        case .setField(let id, let k, _): return "\(id) \(k.lowercased())"
        case .setDependencies(let id, _): return "\(id) depends on"
        case .editChecklist(let id, let list, _): return "\(id) \(list.rawValue.lowercased())"
        case .move(let id, let to, _, _): return "\(id) to \(to.rawValue)"
        case .reorder(let id, _): return "\(id) reordered"
        case .markDone(let id, _, _, _): return "\(id) done"
        case .drop(let id, _, _): return "drop \(id)"
        case .stampChecked(let id, _): return "\(id) checked"
        case .answer(let id, _, _, _): return "answer \(id)"
        case .createFile: return "create backlog"
        case .setAutopilot(let changes): return "autopilot " + changes.map(\.field.rawValue).joined(separator: ", ")
        case .upgradeFormat: return "format version \(BacklogFormat.knownVersion)"
        }
    }
}

public enum BacklogWarning: Equatable, Hashable, Sendable {
    case tooManyP1(Int)
    case unchecked([String])

    public var text: String {
        switch self {
        case .tooManyP1(let n): return "\(n) items are P1. At most three: if everything is urgent, nothing is."
        case .unchecked(let ids): return "\(ids.joined(separator: ", ")) in Open or Blocked without a Checked date."
        }
    }
}

public enum BacklogRuleError: Error, Equatable, LocalizedError, Sendable {
    case noSuchItem(String)
    case needsDoneWhen(String)
    case needsWaitingOn(String)
    case needsEvidence(String)
    case needsReason(String)
    case needsAnswer(String)
    case notBlocked(String)
    /// The question now names someone else.
    case notWaitingOnYou(String)
    /// A question was typed while the item left Blocked.
    case questionNotBlocked(String)
    case useDoneOrDrop(String)
    case itemClosed(String)
    case inSprint(String)
    case emptyTitle
    case fileExists
    case dependsOnItself(String)
    /// `setField` does not write the `Depends on` line; `setDependencies` does.
    case useDependencies(String)
    /// `setField` does not write a checklist; `editChecklist` does.
    case useChecklist(String)
    /// The line with this text is gone, or there are now more or fewer lines with it.
    case noSuchCriterion(String, String)
    case emptyCriterion(String)
    /// The edit writes a shape of version 1 in a file without `format_version`.
    case needsFormatVersion
    /// The file has a `format_version` this app does not know.
    case newerFormat
    /// `BacklogFormat.writesNewFormat` is off.
    case newFormatOff

    public var errorDescription: String? {
        switch self {
        case .noSuchItem(let id): return "\(id) is not in the backlog."
        case .needsDoneWhen(let id): return "\(id) needs a 'Done when' or an acceptance criterion before it can be Ready or Doing."
        case .needsWaitingOn(let id): return "\(id) needs a 'Waiting on' question before it can be Blocked."
        case .needsEvidence(let id): return "\(id) can only be closed with evidence."
        case .needsReason(let id): return "Dropping \(id) needs a reason."
        case .needsAnswer(let id): return "Write an answer for \(id) first."
        case .notBlocked(let id): return "\(id) is not waiting on an answer."
        case .notWaitingOnYou(let id): return "\(id) is no longer waiting on you for an answer."
        case .questionNotBlocked(let id): return "\(id) is no longer Blocked, so your question can no longer be saved."
        case .useDoneOrDrop(let id): return "Use Done or Drop to close \(id)."
        case .itemClosed(let id): return "\(id) is closed and can no longer change."
        case .inSprint(let id): return "\(id) is in a sprint: the sprint lead closes it."
        case .emptyTitle: return "A title cannot be empty."
        case .fileExists: return "This repo already has a backlog."
        case .dependsOnItself(let id): return "\(id) cannot depend on itself."
        case .useDependencies(let id): return "What \(id) depends on can only be set as a list of item IDs."
        case .useChecklist(let id): return "The checklists of \(id) can only be changed line by line."
        case .noSuchCriterion(let id, let text): return "The checklist line \"\(text)\" of \(id) has changed or is gone."
        case .emptyCriterion(let id): return "A checklist line of \(id) cannot be empty. Remove the line instead."
        case .needsFormatVersion: return "This backlog needs a format version before this can be added."
        case .newerFormat: return "This backlog was made for a newer version of Tabletop, so it cannot be changed here. Update Tabletop."
        case .newFormatOff: return "This version of Tabletop does not write the new backlog format yet."
        }
    }
}

extension BacklogDocument {
    /// Apply one edit, enforcing the backlog skill's rules.
    public func applying(_ op: BacklogOp, format: BacklogFormat = BacklogFormat()) throws -> BacklogDocument {
        var doc = self
        try doc.apply(op, format: format)
        doc.normalizeChanged(from: self)
        return doc
    }

    /// An item in Doing with a `Sprint:` line belongs to the sprint lead until it closes it.
    /// The app cannot change it; editing BACKLOG.md on GitHub stays the way around.
    public func isLocked(_ id: String) -> Bool {
        sectionKind(of: id) == .doing && item(id)?.sprint != nil
    }

    mutating func apply(_ op: BacklogOp, format: BacklogFormat) throws {
        guard formatVersion != .unknown else { throw BacklogRuleError.newerFormat }
        if case .add = op {} else if let id = op.itemID, isLocked(id) {
            throw BacklogRuleError.inSprint(id)
        }
        switch op {
        case let .createFile(project, date):
            guard sections.isEmpty else { throw BacklogRuleError.fileExists }
            self = .empty(project: project, date: date, format: format)

        case let .add(id, title, priority, doneWhen, notes, source, date):
            let title = BacklogText.oneLine(title)
            guard !title.isEmpty else { throw BacklogRuleError.emptyTitle }
            var item = BacklogItem(id: id, title: title, priority: priority)
            item.setField("Added", "\(date) · source: \(BacklogText.oneLine(source))")
            let criteria = BacklogText.oneLine(doneWhen ?? "")
            item.setField("Done when", criteria.isEmpty ? BacklogItem.noDoneWhen : criteria)
            if let notes, !BacklogText.lines(notes).isEmpty { item.setField("Notes", notes) }
            let kind: SectionKind = item.hasCriteria ? .ready : .open
            if kind == .open { item.setField("Checked", date) }
            let s = ensureSection(kind)
            sections[s].items.append(item)
            let n = Int(id.dropFirst(2)) ?? 0
            setMeta("next_id", String(max(nextID, n + 1)))

        case let .editTitle(id, title):
            let title = BacklogText.oneLine(title)
            guard !title.isEmpty else { throw BacklogRuleError.emptyTitle }
            try mutateOpen(id) { $0.title = title }

        case let .setPriority(id, priority):
            try mutateOpen(id) { $0.priority = priority }

        case let .setField(id, key, value):
            let kind = sectionKind(of: id)
            let cleaned = value.map(key == BacklogItem.notesKey ? BacklogText.lines : BacklogText.oneLine)
            if key == "Done when", kind == .ready || kind == .doing, ["", BacklogItem.noDoneWhen].contains(cleaned ?? ""),
               item(id)?.checklist(.acceptance).isEmpty != false {
                throw BacklogRuleError.needsDoneWhen(id)
            }
            if key == "Waiting on", kind == .blocked, (cleaned ?? "").isEmpty {
                throw BacklogRuleError.needsWaitingOn(id)
            }
            if key.trimmingCharacters(in: .whitespaces) == BacklogItem.dependsOnKey {
                throw format.writesNewFormat ? BacklogRuleError.useDependencies(id) : BacklogRuleError.newFormatOff
            }
            if ChecklistKind.allCases.contains(where: { $0.rawValue == key.trimmingCharacters(in: .whitespaces) }) {
                throw format.writesNewFormat ? BacklogRuleError.useChecklist(id) : BacklogRuleError.newFormatOff
            }
            if key == "Sprint" { return } // owned by the sprint skill
            try mutateOpen(id) { $0.setField(key, (cleaned ?? "").isEmpty ? nil : cleaned) }

        case let .setDependencies(id, ids):
            guard format.writesNewFormat else { throw BacklogRuleError.newFormatOff }
            if op.needsFormatVersion, formatVersion == .none { throw BacklogRuleError.needsFormatVersion }
            try setDependencies(of: id, to: ids)

        case let .editChecklist(id, list, change):
            guard format.writesNewFormat else { throw BacklogRuleError.newFormatOff }
            if op.needsFormatVersion, formatVersion == .none { throw BacklogRuleError.needsFormatVersion }
            try editChecklist(list, of: id, change)

        case let .move(id, to, index, date):
            guard let loc = locate(id) else { throw BacklogRuleError.noSuchItem(id) }
            let from = sections[loc.section].kind
            if from?.isClosed == true { throw BacklogRuleError.itemClosed(id) }
            if to.isClosed { throw BacklogRuleError.useDoneOrDrop(id) }
            var item = sections[loc.section].items[loc.index]
            switch to {
            case .ready, .doing:
                guard item.hasCriteria else { throw BacklogRuleError.needsDoneWhen(id) }
                if to == .doing, item.field("Started") == nil { item.setField("Started", date) }
            case .blocked:
                guard !(item.field("Waiting on") ?? "").isEmpty else { throw BacklogRuleError.needsWaitingOn(id) }
                item.setField("Checked", date)
            case .open:
                item.setField("Checked", date)
            default: break
            }
            if from == .blocked, to != .blocked { item.parkUnansweredQuestion() }
            sections[loc.section].items.remove(at: loc.index)
            let s = ensureSection(to)
            let at = min(max(index ?? sections[s].items.count, 0), sections[s].items.count)
            sections[s].items.insert(item, at: at)

        case let .reorder(id, index):
            guard let loc = locate(id) else { throw BacklogRuleError.noSuchItem(id) }
            let item = sections[loc.section].items.remove(at: loc.index)
            let at = min(max(index, 0), sections[loc.section].items.count)
            sections[loc.section].items.insert(item, at: at)

        case let .markDone(id, evidence, commit, date):
            guard let loc = locate(id) else { throw BacklogRuleError.noSuchItem(id) }
            if sections[loc.section].kind?.isClosed == true { throw BacklogRuleError.itemClosed(id) }
            let evidence = BacklogText.oneLine(evidence)
            guard !evidence.isEmpty else { throw BacklogRuleError.needsEvidence(id) }
            var item = sections[loc.section].items.remove(at: loc.index)
            if sections[loc.section].kind == .blocked { item.parkUnansweredQuestion() }
            var line = "\(date) · evidence: \(evidence)"
            if case let commit = BacklogText.oneLine(commit ?? ""), !commit.isEmpty {
                line += " · commit \(commit)"
            }
            item.setField("Sprint", nil)
            item.setField("Done", line)
            let s = ensureSection(.done)
            sections[s].items.insert(item, at: 0)

        case let .drop(id, reason, date):
            guard let loc = locate(id) else { throw BacklogRuleError.noSuchItem(id) }
            if sections[loc.section].kind?.isClosed == true { throw BacklogRuleError.itemClosed(id) }
            let reason = BacklogText.oneLine(reason)
            guard !reason.isEmpty else { throw BacklogRuleError.needsReason(id) }
            var item = sections[loc.section].items.remove(at: loc.index)
            if sections[loc.section].kind == .blocked { item.parkUnansweredQuestion() }
            item.setField("Dropped", "\(date) · why: \(reason)")
            let s = ensureSection(.dropped)
            sections[s].items.insert(item, at: 0)

        case let .stampChecked(id, date):
            try mutateOpen(id) { $0.setField("Checked", date) }

        case let .answer(id, text, date, to):
            guard let loc = locate(id) else { throw BacklogRuleError.noSuchItem(id) }
            guard sections[loc.section].kind == .blocked else { throw BacklogRuleError.notBlocked(id) }
            let flat = text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
            guard !flat.isEmpty else { throw BacklogRuleError.needsAnswer(id) }
            var item = sections[loc.section].items[loc.index]
            guard let at = item.body.firstIndex(where: { BacklogItem.parseField($0)?.0 == "Waiting on" }) else {
                throw BacklogRuleError.needsWaitingOn(id)
            }
            guard to == .open || item.hasCriteria else { throw BacklogRuleError.needsDoneWhen(id) }
            item.body.insert("- Answer: \(date) \(flat)", at: item.end(of: "Waiting on", at: at))
            if to == .open { item.setField("Checked", date) }
            sections[loc.section].items.remove(at: loc.index)
            sections[ensureSection(to)].items.insert(item, at: 0)

        case let .setAutopilot(changes):
            try setAutopilot(changes)

        case .upgradeFormat:
            guard format.writesNewFormat else { throw BacklogRuleError.newFormatOff }
            // Already there after a merge with a file that was upgraded elsewhere: nothing left to do.
            if formatVersion == .none { setMeta(BacklogFormat.key, String(BacklogFormat.knownVersion)) }
        }
    }

    mutating func mutateOpen(_ id: String, _ change: (inout BacklogItem) -> Void) throws {
        guard let loc = locate(id) else { throw BacklogRuleError.noSuchItem(id) }
        if sections[loc.section].kind?.isClosed == true { throw BacklogRuleError.itemClosed(id) }
        change(&sections[loc.section].items[loc.index])
    }

    /// Soft warnings: the file is valid but breaks a guideline.
    public var warnings: [String] { guidelineWarnings.map(\.text) }

    /// The same warnings as values, so the app can word them in its own language.
    public var guidelineWarnings: [BacklogWarning] {
        var w: [BacklogWarning] = []
        let p1 = allItems.filter { $0.item.priority == .p1 && !($0.section?.isClosed ?? false) }.count
        if p1 > 3 { w.append(.tooManyP1(p1)) }
        let stale = allItems.filter { ($0.section == .open || $0.section == .blocked) && $0.item.field("Checked") == nil }
        if !stale.isEmpty { w.append(.unchecked(stale.map(\.item.id))) }
        return w
    }
}
