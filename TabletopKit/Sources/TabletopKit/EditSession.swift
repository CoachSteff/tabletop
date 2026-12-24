import Foundation

/// The backlog as loaded from GitHub, plus the unsaved edits on top of it.
public struct EditSession: Sendable {
    public private(set) var base: BacklogDocument
    public private(set) var baseSHA: String?
    public private(set) var ops: [BacklogOp] = []
    public private(set) var current: BacklogDocument
    /// Edits the user undid while the save that wrote them was on its way (B-167): `base` holds them, the board does
    /// not, and the next save takes them out of the file.
    public private(set) var takenBack: [BacklogOp] = []
    /// What `ops` go on top of: `base` without the edits in `takenBack`.
    private var start: BacklogDocument
    /// The save that is on its way.
    private var writing: Write?
    /// The file these edits are for is known to be gone from the repo (B-136). The copy and its edits stay, but no
    /// ordinary save goes out until the file is there again or is put back.
    public private(set) var fileIsGone = false
    /// The file is out of reach because the token cannot see the repo (B-181): it may well still be there, so
    /// there is nothing to put back.
    public var repoIsHidden: Bool { fileIsGone && hidden }
    private var hidden = false
    /// What these edits may write, also when they are replayed.
    public let format: BacklogFormat

    public init(base: BacklogDocument, sha: String?, format: BacklogFormat = BacklogFormat()) {
        self.format = format
        self.base = base
        self.baseSHA = sha
        self.current = base
        self.start = base
    }

    private struct Write {
        let document: BacklogDocument
        /// How many of the first `ops` are in `document`. An undo or a discard makes it fewer.
        var kept: Int
        /// The ones in `document` that were undone since, the last one first.
        var undone: [BacklogOp] = []
    }

    public var hasChanges: Bool { unsavedCount > 0 }

    /// Edits the file does not have yet, and undone ones it still has or is about to have.
    public var unsavedCount: Int { userOps.count + takenBack.count + (writing?.undone.count ?? 0) }

    /// `ops` as the user made them: the format upgrade only comes along with another edit (B-168). Alone, it counts.
    private var userOps: [BacklogOp] {
        let own = ops.filter { $0 != .upgradeFormat }
        return own.isEmpty ? ops : own
    }

    /// Whether there is an edit to undo or discard. One that was taken back stays so.
    public var canUndo: Bool { ops.count > settled }

    /// Creating the file cannot be undone once it is on its way: without it there is no board to save.
    private var settled: Int {
        if let writing, writing.kept > 0, createsFile { return 1 }
        return 0
    }

    private var createsFile: Bool { ops.first?.isCreateFile == true }

    /// Whether there are unsaved edits that matter when the repo turns out to have a file: creating one does not (B-170).
    public var hasEditsToKeep: Bool { unsavedCount > (createsFile ? 1 : 0) }

    /// Edits an ordinary save, by itself or asked for, may send.
    public var canSave: Bool { hasChanges && !fileIsGone }

    /// A read or a save found no file. A session that never came from a file has none to miss.
    public mutating func fileWentMissing(repoHidden: Bool = false) {
        fileIsGone = baseSHA != nil
        hidden = repoHidden
    }

    public mutating func fileIsBack() { fileIsGone = false }

    /// Apply an edit, or throw the rule it breaks and leave everything as it was.
    public mutating func perform(_ op: BacklogOp) throws {
        try perform([op])
    }

    /// Apply edits that belong together: all of them, or none when one breaks a rule.
    public mutating func perform(_ new: [BacklogOp]) throws {
        current = try new.reduce(current) { try $0.applying($1, format: format) }
        ops += new
    }

    public mutating func undo() {
        guard canUndo else { return }
        let last = ops.removeLast()
        let wasWritten = ops.count < writing?.kept ?? 0
        let result = replay(ops, on: start)
        ops = result.applied
        current = result.doc
        if wasWritten {
            writing?.undone.append(last)
            writing?.kept = ops.count
        }
    }

    /// Drops every edit. Those a save on its way is writing are taken back, as when they are undone one by one.
    public mutating func discard() {
        let left = settled
        if let kept = writing?.kept, kept > left {
            writing?.undone += ops[left..<kept].reversed().filter { $0 != .upgradeFormat }
            writing?.kept = left
        }
        let result = replay(Array(ops.prefix(left)), on: start)
        ops = result.applied
        current = result.doc
    }

    /// The next free ID, for an add.
    public var nextID: String { BacklogDocument.formatID(current.nextID) }

    public var commitMessage: String {
        var seen = Set<String>()
        let parts = (takenBack.map { "undo \($0.summary)" } + userOps.map(\.summary)).filter { seen.insert($0).inserted }
        let head = parts.prefix(6).joined(separator: ", ")
        return "backlog: " + head + (parts.count > 6 ? ", and \(parts.count - 6) more" : "")
    }

    /// For the write that puts a missing file back, which may have no edits to name.
    var putBackMessage: String {
        "backlog: put BACKLOG.md back" + (hasChanges ? ", " + commitMessage.dropFirst("backlog: ".count) : "")
    }

    // MARK: Saving

    /// A save of `current` goes out. Until `saved` or `saveStopped`, the session keeps apart what is being written.
    public mutating func startSave() {
        writing = Write(document: current, kept: ops.count)
    }

    /// Whether a save is on its way. Not so in a session that was loaded afresh meanwhile: that save is not its own.
    public var isSaving: Bool { writing != nil }

    /// The save did not write anything, so what was undone meanwhile is not in the file either.
    public mutating func saveStopped() { writing = nil }

    /// The save is in the file, which becomes the new base. Edits made while it was on its way stay unsaved on top of it,
    /// and so does taking back the ones undone meanwhile. Without `startSave`, everything was written.
    public mutating func saved(sha: String) {
        let write = writing ?? Write(document: current, kept: ops.count)
        let rest = Array(ops.dropFirst(write.kept))
        writing = nil
        // As it reads back from the file: an edited item keeps its old heading line, and would pass for changed elsewhere.
        base = BacklogDocument(parsing: write.document.text)
        baseSHA = sha
        fileIsGone = false
        if write.undone.isEmpty {
            start = base
            takenBack = []
            let result = replay(rest, on: start)
            ops = result.applied
            current = result.doc
        } else if current.text == base.text {
            // Undone and done again: the file is as shown.
            start = base
            takenBack = []
            ops = []
            current = base
        } else {
            // The board stays exactly as shown, whether or not an edit has a reverse.
            start = BacklogDocument(parsing: replay(Array(ops.prefix(write.kept)), on: start).doc.text)
            takenBack = write.undone
            ops = rest
        }
    }

    // MARK: Conflicts

    /// Items Steff edited that someone else also changed on GitHub since she loaded the file.
    /// An item a sprint has locked meanwhile is no question: the sprint's version wins, and
    /// the rebase leaves Steff's edits to it out and says so.
    public func conflicts(with remote: BacklogDocument) -> [String] {
        // An item taken back that is by now as the board shows it leaves nothing to ask.
        let back = Set(takenBack.compactMap(\.itemID)).filter { id in
            start.item(id) != remote.item(id) || start.sectionKind(of: id) != remote.sectionKind(of: id)
        }
        let touched = Set(ops.compactMap(\.itemID)).subtracting(addedIDs).union(back)
        return touched.filter { id in
            !remote.isLocked(id) && (base.item(id) != remote.item(id) || base.sectionKind(of: id) != remote.sectionKind(of: id))
        }.sorted()
    }

    /// Items that are new in `ops`. One can have the ID of an added item that was taken back: the file has that one still.
    private var addedIDs: Set<String> {
        Set(ops.compactMap { op in
            if case .add(let id, _, _, _, _, _, _) = op { return id }
            return nil
        })
    }

    /// Replay the edits on the newer remote file. For conflicting items in `keepTheirs`, Steff's
    /// edits are skipped. Edits that no longer fit the rules are skipped and reported.
    public mutating func rebase(onto remote: BacklogDocument, sha: String?, keepTheirs: Set<String>) -> [String] {
        rebaseReportingErrors(onto: remote, sha: sha, keepTheirs: keepTheirs).map { "\($0.op.summary): \($0.error.localizedDescription)" }
    }

    /// `rebase`, reporting each skipped edit with the rule it broke, so the app can word it itself.
    public mutating func rebaseReportingErrors(onto remote: BacklogDocument, sha: String?, keepTheirs: Set<String>) -> [(op: BacklogOp, error: any Error)] {
        let added = addedIDs
        var kept = ops.filter { op in op.itemID.map { added.contains($0) || !keepTheirs.contains($0) } ?? true }
        // Never over a file that is there, also one without sections, which the rule itself would let pass (B-170).
        let refused = sha == nil ? [] : kept.filter(\.isCreateFile).map { (op: $0, error: BacklogRuleError.fileExists as any Error) }
        if !refused.isEmpty { kept.removeAll(where: \.isCreateFile) }
        let back = takingBack(from: remote, keepTheirs: keepTheirs)
        let result = replay(kept, on: back.doc)
        base = remote
        start = back.doc
        takenBack = back.taken
        writing = nil
        baseSHA = sha
        fileIsGone = false
        ops = result.applied
        current = result.doc
        return refused + back.skipped + result.skipped
    }

    /// What to tell the user about the edits a rebase skipped.
    public enum RebaseNotice {
        /// Only creating the file: the repo has one already, and nothing of the user's was lost (B-170).
        case fileExists
        /// These edits no longer fit, each with the rule it broke. Creating the file is never among them.
        case leftOut([any Error])

        /// Nil when nothing was skipped.
        public init?(skipped: [(op: BacklogOp, error: any Error)]) {
            guard !skipped.isEmpty else { return nil }
            let edits = skipped.filter { !$0.op.isCreateFile }
            self = edits.isEmpty ? .fileExists : .leftOut(edits.map(\.error))
        }
    }

    /// `remote` without the edits in `takenBack`, as far as the rules and `keepTheirs` allow.
    private func takingBack(from remote: BacklogDocument, keepTheirs: Set<String>) -> (doc: BacklogDocument, taken: [BacklogOp], skipped: [(op: BacklogOp, error: any Error)]) {
        if remote.text == base.text { return (start, takenBack, []) }
        var doc = remote
        var taken: [BacklogOp] = []
        var skipped: [(op: BacklogOp, error: any Error)] = []
        let moved = Set(takenBack.compactMap { op -> String? in
            switch op {
            case .move(let id, _, _, _), .reorder(let id, _): return id
            default: return nil
            }
        })
        var left = keepTheirs, done = Set<String>()
        for op in takenBack {
            do {
                if let id = op.itemID {
                    if left.contains(id) { continue }
                    if done.insert(id).inserted {
                        try doc.putBack(id, from: base, to: start, moved: moved.contains(id))
                    }
                } else if case .setAutopilot(let changes) = op {
                    try doc.putBackAutopilot(changes.map(\.field), from: base, to: start)
                }
                taken.append(op)
            } catch {
                if let id = op.itemID { left.insert(id) }
                skipped.append((op, error))
            }
        }
        let addTaken = taken.contains { op in
            if case .add = op { return true }
            return false
        }
        if addTaken, let next = start.meta("next_id"), doc.meta("next_id") == base.meta("next_id") { doc.setMeta("next_id", next) }
        doc.normalizeChanged(from: remote)
        if doc.text == remote.text { return (remote, [], skipped) }
        return (doc, taken, skipped)
    }

    private func replay(_ ops: [BacklogOp], on start: BacklogDocument) -> (doc: BacklogDocument, applied: [BacklogOp], skipped: [(op: BacklogOp, error: any Error)]) {
        var doc = start
        var applied: [BacklogOp] = []
        var skipped: [(op: BacklogOp, error: any Error)] = []
        var renamed: [String: String] = [:]
        for op in ops {
            var op = op.renumberingDependencies(renamed)
            if case .add(let oldID, _, _, _, _, _, _) = op {
                let newID = BacklogDocument.formatID(doc.nextID)
                renamed[oldID] = newID
                op = op.replacingID(newID)
            } else if let id = op.itemID, let newID = renamed[id] {
                op = op.replacingID(newID)
            }
            do {
                doc = try doc.applying(op, format: format)
                applied.append(op)
            } catch {
                skipped.append((op, error))
            }
        }
        // The upgrade is only ever there for another edit: it goes when none is left that needs it.
        if applied.contains(.upgradeFormat), !applied.contains(where: \.needsFormatVersion) {
            let without = replay(applied.filter { $0 != .upgradeFormat }, on: start)
            return (without.doc, without.applied, skipped)
        }
        return (doc, applied, skipped)
    }
}

private extension BacklogOp {
    var isCreateFile: Bool {
        if case .createFile = self { return true }
        return false
    }
}

private extension BacklogDocument {
    /// Gives an item back the title, priority, lines and place that edits changed between `written` and `wanted`, in a
    /// file that may have changed elsewhere since. What those edits left alone stays as it is here.
    mutating func putBack(_ id: String, from written: BacklogDocument, to wanted: BacklogDocument, moved: Bool) throws {
        guard let was = written.locate(id) else { return }
        let old = written.sections[was.section].items[was.index]
        guard let here = locate(id) else {
            // Removed elsewhere: fine for an add that was taken back.
            if wanted.item(id) == nil { return }
            throw BacklogRuleError.noSuchItem(id)
        }
        var item = sections[here.section].items[here.index]
        let untouched = item == old && sections[here.section].title == written.sections[was.section].title
        if !untouched {
            if isLocked(id) { throw BacklogRuleError.inSprint(id) }
            if sections[here.section].kind?.isClosed == true, written.sections[was.section].kind?.isClosed != true {
                throw BacklogRuleError.itemClosed(id)
            }
        }
        guard let goal = wanted.locate(id) else {
            sections[here.section].items.remove(at: here.index)
            return
        }
        let new = wanted.sections[goal.section].items[goal.index]
        if untouched {
            item = new
        } else {
            if old.title != new.title { item.title = new.title }
            if old.priority != new.priority { item.priority = new.priority }
            if old.body != new.body { item.body = new.body }
        }
        let title = wanted.sections[goal.section].title
        guard moved || title != written.sections[was.section].title else {
            sections[here.section].items[here.index] = item
            return
        }
        guard let target = sections.firstIndex(where: { $0.title == title }) ?? wanted.sections[goal.section].kind.map({ ensureSection($0) }),
              let from = locate(id) else { throw BacklogRuleError.noSuchItem(id) }
        sections[from.section].items.remove(at: from.index)
        // Below the nearest item it stood under that is still there.
        let above = wanted.sections[goal.section].items[..<goal.index].reversed().lazy
            .compactMap { [items = sections[target].items] item in items.firstIndex { $0.id == item.id } }.first
        sections[target].items.insert(item, at: above.map { $0 + 1 } ?? 0)
    }

    /// The same for fields of the autopilot block. One that was set elsewhere since stays as it is.
    mutating func putBackAutopilot(_ fields: [AutopilotField], from written: BacklogDocument, to wanted: BacklogDocument) throws {
        if frontmatter == written.frontmatter, written.formatVersion == wanted.formatVersion {
            frontmatter = wanted.frontmatter
            return
        }
        let here = autopilotValues, old = written.autopilotValues, new = wanted.autopilotValues
        let changes = AutopilotField.allCases.filter { fields.contains($0) && here[$0] == old[$0] && old[$0] != new[$0] }
            .map { AutopilotChange(field: $0, value: new[$0]) }
        if !changes.isEmpty { try setAutopilot(changes) }
    }

    private var autopilotValues: AutopilotSettings {
        AutopilotBlock.find(in: frontmatter ?? [])?.settings().0 ?? AutopilotSettings()
    }
}
