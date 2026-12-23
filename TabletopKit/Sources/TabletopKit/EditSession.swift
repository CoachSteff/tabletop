import Foundation

/// The backlog as loaded from GitHub, plus the unsaved edits on top of it.
public struct EditSession: Sendable {
    public private(set) var base: BacklogDocument
    public private(set) var baseSHA: String?
    public private(set) var ops: [BacklogOp] = []
    public private(set) var current: BacklogDocument
    /// The file these edits are for is known to be gone from the repo (B-136). The copy and its edits stay, but no
    /// ordinary save goes out until the file is there again or is put back.
    public private(set) var fileIsGone = false
    /// What these edits may write, also when they are replayed.
    public let format: BacklogFormat

    public init(base: BacklogDocument, sha: String?, format: BacklogFormat = BacklogFormat()) {
        self.format = format
        self.base = base
        self.baseSHA = sha
        self.current = base
    }

    public var hasChanges: Bool { !ops.isEmpty }

    /// Edits an ordinary save, by itself or asked for, may send.
    public var canSave: Bool { hasChanges && !fileIsGone }

    /// A read or a save found no file. A session that never came from a file has none to miss.
    public mutating func fileWentMissing() { fileIsGone = baseSHA != nil }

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
        guard !ops.isEmpty else { return }
        ops.removeLast()
        let result = replay(ops, on: base)
        ops = result.applied
        current = result.doc
    }

    public mutating func discard() {
        ops = []
        current = base
    }

    /// The next free ID, for an add.
    public var nextID: String { BacklogDocument.formatID(current.nextID) }

    public var commitMessage: String {
        var seen = Set<String>()
        let parts = ops.map(\.summary).filter { seen.insert($0).inserted }
        let head = parts.prefix(6).joined(separator: ", ")
        return "backlog: " + head + (parts.count > 6 ? ", and \(parts.count - 6) more" : "")
    }

    /// For the write that puts a missing file back, which may have no edits to name.
    var putBackMessage: String {
        "backlog: put BACKLOG.md back" + (hasChanges ? ", " + commitMessage.dropFirst("backlog: ".count) : "")
    }

    /// After a successful save the saved file becomes the new base.
    public mutating func saved(sha: String) {
        base = current
        baseSHA = sha
        fileIsGone = false
        ops = []
    }

    /// After a save that wrote `document`, built from the first `count` edits. Edits made while
    /// the write was on its way stay unsaved, on top of the new base.
    public mutating func saved(sha: String, document: BacklogDocument, count: Int) {
        // `count` may include an upgrade that an undo has since taken out: it must not count against a later edit.
        let upgradeUndone = !base.sections.isEmpty && base.formatVersion == .none && document.formatVersion == .known
            && !ops.prefix(count).contains(.upgradeFormat)
        let rest = Array(ops.dropFirst(min(upgradeUndone ? count - 1 : count, ops.count)))
        base = document
        baseSHA = sha
        fileIsGone = false
        let result = replay(rest, on: document)
        ops = result.applied
        current = result.doc
    }

    // MARK: Conflicts

    /// Items Steff edited that someone else also changed on GitHub since she loaded the file.
    /// An item a sprint has locked meanwhile is no question: the sprint's version wins, and
    /// the rebase leaves Steff's edits to it out and says so.
    public func conflicts(with remote: BacklogDocument) -> [String] {
        let added = Set(ops.compactMap { op -> String? in
            if case .add(let id, _, _, _, _, _, _) = op { return id }
            return nil
        })
        let touched = Set(ops.compactMap(\.itemID)).subtracting(added)
        return touched.filter { id in
            !remote.isLocked(id) && (base.item(id) != remote.item(id) || base.sectionKind(of: id) != remote.sectionKind(of: id))
        }.sorted()
    }

    /// Replay the edits on the newer remote file. For conflicting items in `keepTheirs`, Steff's
    /// edits are skipped. Edits that no longer fit the rules are skipped and reported.
    public mutating func rebase(onto remote: BacklogDocument, sha: String?, keepTheirs: Set<String>) -> [String] {
        rebaseReportingErrors(onto: remote, sha: sha, keepTheirs: keepTheirs).map { "\($0.op.summary): \($0.error.localizedDescription)" }
    }

    /// `rebase`, reporting each skipped edit with the rule it broke, so the app can word it itself.
    public mutating func rebaseReportingErrors(onto remote: BacklogDocument, sha: String?, keepTheirs: Set<String>) -> [(op: BacklogOp, error: any Error)] {
        let kept = ops.filter { op in op.itemID.map { !keepTheirs.contains($0) } ?? true }
        let result = replay(kept, on: remote)
        base = remote
        baseSHA = sha
        fileIsGone = false
        ops = result.applied
        current = result.doc
        return result.skipped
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
