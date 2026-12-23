import Testing
@testable import TabletopKit

// B-005 is in Doing with a Sprint line in `sample`: the sprint lead owns it.

private let lockedOps: [(String, BacklogOp)] = [
    ("editTitle", .editTitle(id: "B-005", title: "Something else")),
    ("setPriority", .setPriority(id: "B-005", priority: .p3)),
    ("setField Notes", .setField(id: "B-005", key: "Notes", value: "changed")),
    ("setField Done when", .setField(id: "B-005", key: "Done when", value: "other criteria")),
    ("setField Sprint", .setField(id: "B-005", key: "Sprint", value: nil)),
    ("move", .move(id: "B-005", to: .ready, index: nil, date: today)),
    ("move within Doing", .move(id: "B-005", to: .doing, index: 0, date: today)),
    ("reorder", .reorder(id: "B-005", index: 0)),
    ("markDone", .markDone(id: "B-005", evidence: "tests pass", commit: nil, date: today)),
    ("drop", .drop(id: "B-005", reason: "no longer needed", date: today)),
    ("stampChecked", .stampChecked(id: "B-005", date: today)),
]

@Test(arguments: lockedOps.map(\.0))
func sprintLockRefuses(_ name: String) {
    let op = lockedOps.first { $0.0 == name }!.1
    let doc = BacklogDocument(parsing: sample)
    var result = doc
    #expect(throws: BacklogRuleError.inSprint("B-005")) { result = try doc.applying(op) }
    #expect(result.text == sample)
    var session = EditSession(base: doc, sha: "a")
    #expect(throws: BacklogRuleError.inSprint("B-005")) { try session.perform(op) }
    #expect(session.current.text == sample)
    #expect(!session.hasChanges)
}

@Test func lockMessageSaysWhy() {
    #expect(BacklogRuleError.inSprint("B-005").localizedDescription == "B-005 is in a sprint: the sprint lead closes it.")
    let doc = BacklogDocument(parsing: sample)
    #expect(doc.isLocked("B-005"))
    #expect(!doc.isLocked("B-006"))
    #expect(!doc.isLocked("B-404"))
}

@Test func doingWithoutSprintStaysEditable() throws {
    var doc = BacklogDocument(parsing: sample)
    doc = try doc.applying(.move(id: "B-006", to: .doing, index: nil, date: today))
    #expect(doc.sectionKind(of: "B-006") == .doing)
    #expect(!doc.isLocked("B-006"))
    doc = try doc.applying(.editTitle(id: "B-006", title: "Show an empty state"))
    doc = try doc.applying(.setPriority(id: "B-006", priority: .p1))
    doc = try doc.applying(.setField(id: "B-006", key: "Notes", value: "fine"))
    doc = try doc.applying(.reorder(id: "B-006", index: 0))
    doc = try doc.applying(.move(id: "B-006", to: .ready, index: nil, date: today))
    doc = try doc.applying(.move(id: "B-006", to: .doing, index: nil, date: today))
    doc = try doc.applying(.markDone(id: "B-006", evidence: "seen in the browser", commit: nil, date: today))
    #expect(doc.sectionKind(of: "B-006") == .done)
}

@Test func sprintLineOutsideDoingDoesNotLock() throws {
    let text = sample.replacingOccurrences(of: "- Added: 2026-11-21 · source: Steff\n",
                                           with: "- Added: 2026-11-21 · source: Steff\n- Sprint: old · attempt: 1\n")
    let doc = BacklogDocument(parsing: text)
    #expect(doc.item("B-006")?.sprint != nil)
    #expect(!doc.isLocked("B-006"))
    _ = try doc.applying(.setPriority(id: "B-006", priority: .p1))
}

@Test func addIsNotLocked() throws {
    let doc = try BacklogDocument(parsing: sample).applying(
        .add(id: "B-008", title: "New", priority: .p2, doneWhen: nil, notes: nil, source: "Steff", date: today))
    #expect(doc.item("B-008") != nil)
}

/// Steff changes B-006 on her phone; meanwhile a sprint picks it up on GitHub. Saving hits the
/// newer file: her edit to B-006 is left out and the merge says which item and why.
@Test func mergeLeavesOutEditsToAnItemThatGotLocked() throws {
    let base = BacklogDocument(parsing: sample)
    var session = EditSession(base: base, sha: "a")
    try session.perform(.setPriority(id: "B-006", priority: .p1))
    try session.perform(.editTitle(id: "B-007", title: "Offline mode, first look"))

    var remote = try base.applying(.move(id: "B-006", to: .doing, index: nil, date: today))
    remote = try remote.applying(.setField(id: "B-006", key: "Notes", value: "picked up"))
    // The sprint skill writes its line straight into the file.
    remote = BacklogDocument(parsing: remote.text.replacingOccurrences(
        of: "- Notes: picked up", with: "- Notes: picked up\n- Sprint: 261206-x · worker: 261206-y · attempt: 1"))
    #expect(remote.isLocked("B-006"))

    // A locked item is not a question of which version wins: the sprint's does.
    #expect(session.conflicts(with: remote).isEmpty)
    let skipped = session.rebase(onto: remote, sha: "b", keepTheirs: [])
    #expect(skipped == ["B-006 P1: B-006 is in a sprint: the sprint lead closes it."])
    #expect(session.current.item("B-006") == remote.item("B-006"))
    #expect(session.current.item("B-007")?.title == "Offline mode, first look")
    #expect(session.ops == [.editTitle(id: "B-007", title: "Offline mode, first look")])
}

/// Everything Steff changed was on items now locked: nothing is left to save.
@Test func mergeWithOnlyLockedEditsLeavesNothingToSave() throws {
    let base = BacklogDocument(parsing: sample)
    var session = EditSession(base: base, sha: "a")
    try session.perform(.setPriority(id: "B-006", priority: .p3))
    var remote = try base.applying(.move(id: "B-006", to: .doing, index: nil, date: today))
    remote = BacklogDocument(parsing: remote.text.replacingOccurrences(
        of: "- Started: \(today)", with: "- Started: \(today)\n- Sprint: s · attempt: 1"))
    #expect(remote.isLocked("B-006"))
    let skipped = session.rebase(onto: remote, sha: "b", keepTheirs: [])
    #expect(skipped.count == 1)
    #expect(!session.hasChanges)
    #expect(session.current.text == remote.text)
}
