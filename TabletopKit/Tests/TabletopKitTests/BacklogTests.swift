import Testing
@testable import TabletopKit

// The example from the backlog skill, verbatim.
let sample = """
---
title: Backlog — demo
project: demo
next_id: 8
last_groomed: 2026-11-26
---

## Doing
### B-005 Fix the delete crash on an empty list  `P1`
- Added: 2026-11-20 · source: handover 2026-11-20
- Done when: deleting from an empty list shows the empty state; `npm test` passes, delete-empty case included.
- Notes: crash is in app.js around line 42.
- Started: 2026-11-26
- Sprint: 261126-… · worker: 261126-… · attempt: 1

## Ready
### B-006 Add an empty-state message  `P2`
- Added: 2026-11-21 · source: Steff
- Done when: the list view shows "Nothing here yet" with zero items, verified in the browser.

## Open
### B-007 Look into offline mode  `P3`
- Added: 2026-11-22 · source: session 261122-…
- Done when: (not yet defined)
- Checked: 2026-11-26, still wanted per spec section 4.

## Blocked
### B-003 Switch the export to CSV  `P2`
- Added: 2026-11-10
- Done when: export downloads a CSV that the importer reads back without loss.
- Waiting on: Steff, which delimiter the accountant's tool expects.

## Done
### B-004 Persist items to localStorage  `P1`
- Done: 2026-11-25 · evidence: `npm test` 14/14, reload keeps items · commit a1b2c3d

## Dropped
### B-002 Dark theme  `P3`
- Dropped: 2026-11-26 · why: out of scope for v1 (non-goal in the spec).

"""

let today = "2026-12-06"

@Test func roundTripsTheSkillExample() {
    let doc = BacklogDocument(parsing: sample)
    #expect(doc.text == sample)
    #expect(doc.sections.map(\.kind) == SectionKind.allCases)
    #expect(doc.nextID == 8)
    let b5 = doc.item("B-005")!
    #expect(b5.priority == .p1)
    #expect(b5.title == "Fix the delete crash on an empty list")
    #expect(b5.sprint?.hasPrefix("261126") == true)
    #expect(doc.item("B-007")?.doneWhen == nil)
}

@Test func keepsUnknownContent() {
    let text = """
    ---
    title: x
    weird: keep me
    ---

    Some intro paragraph.

    ## Ready
    A note under the heading.

    ### B-001 Do a thing  `P2`
    - Done when: it works
    some free text line
      - nested bullet

    ## Ideas
    ### not an item heading
    - loose

    """
    let doc = BacklogDocument(parsing: text)
    #expect(doc.text == text)
}

@Test func addAssignsIDAndSection() throws {
    var doc = BacklogDocument(parsing: sample)
    doc = try doc.applying(.add(id: "B-008", title: "Ship it", priority: .p2, doneWhen: "app is on the phone", notes: nil, source: "Steff", date: today))
    doc = try doc.applying(.add(id: "B-009", title: "Think", priority: .p3, doneWhen: nil, notes: nil, source: "Steff", date: today))
    #expect(doc.sectionKind(of: "B-008") == .ready)
    #expect(doc.sectionKind(of: "B-009") == .open)
    #expect(doc.item("B-009")?.field("Checked") == today)
    #expect(doc.meta("next_id") == "10")
}

@Test func enforcesRules() throws {
    let doc = BacklogDocument(parsing: sample)
    #expect(throws: BacklogRuleError.needsDoneWhen("B-007")) { try doc.applying(.move(id: "B-007", to: .ready, index: nil, date: today)) }
    #expect(throws: BacklogRuleError.useDoneOrDrop("B-006")) { try doc.applying(.move(id: "B-006", to: .done, index: nil, date: today)) }
    #expect(throws: BacklogRuleError.needsEvidence("B-006")) { try doc.applying(.markDone(id: "B-006", evidence: " ", commit: nil, date: today)) }
    #expect(throws: BacklogRuleError.needsReason("B-006")) { try doc.applying(.drop(id: "B-006", reason: "", date: today)) }
    #expect(throws: BacklogRuleError.needsWaitingOn("B-006")) { try doc.applying(.move(id: "B-006", to: .blocked, index: nil, date: today)) }
    #expect(throws: BacklogRuleError.itemClosed("B-004")) { try doc.applying(.editTitle(id: "B-004", title: "x")) }
    #expect(throws: BacklogRuleError.needsDoneWhen("B-006")) { try doc.applying(.setField(id: "B-006", key: "Done when", value: "")) }
}

@Test func refusalNamesBothKindsOfCriteria() {
    #expect(BacklogRuleError.needsDoneWhen("B-007").errorDescription
        == "B-007 needs a 'Done when' or an acceptance criterion before it can be Ready or Doing.")
}

@Test func doneAndDropKeepTheRecord() throws {
    // B-005 is in a sprint, so the app closes B-006 and drops B-007 instead (B-024).
    var doc = BacklogDocument(parsing: sample)
    doc = try doc.applying(.markDone(id: "B-006", evidence: "tests 20/20", commit: "abc1234", date: today))
    doc = try doc.applying(.drop(id: "B-007", reason: "not needed", date: today))
    #expect(doc.items(in: .done).first?.id == "B-006")
    #expect(doc.item("B-006")?.field("Done") == "\(today) · evidence: tests 20/20 · commit abc1234")
    #expect(doc.item("B-007")?.field("Dropped") == "\(today) · why: not needed")
}

@Test func movingToDoingStampsStarted() throws {
    let doc = try BacklogDocument(parsing: sample).applying(.move(id: "B-006", to: .doing, index: 0, date: today))
    #expect(doc.items(in: .doing).map(\.id) == ["B-006", "B-005"])
    #expect(doc.item("B-006")?.field("Started") == today)
}

@Test func createsEmptyBacklog() throws {
    let doc = try BacklogDocument(parsing: "").applying(.createFile(project: "tabletop", date: today))
    #expect(doc.text.hasPrefix("---\ntitle: Backlog — tabletop\nproject: tabletop\nnext_id: 1\n"))
    #expect(BacklogDocument(parsing: doc.text) == doc)
}

@Test func rebaseRenumbersAddsAndDetectsConflicts() throws {
    var session = EditSession(base: BacklogDocument(parsing: sample), sha: "a")
    try session.perform(.add(id: "B-008", title: "Mine", priority: .p2, doneWhen: nil, notes: nil, source: "Steff", date: today))
    try session.perform(.setPriority(id: "B-006", priority: .p1))
    try session.perform(.setPriority(id: "B-007", priority: .p1))

    // Meanwhile an agent added B-008 and edited B-007 on GitHub.
    var remote = try BacklogDocument(parsing: sample)
        .applying(.add(id: "B-008", title: "Theirs", priority: .p3, doneWhen: nil, notes: nil, source: "agent", date: today))
    remote = try remote.applying(.setField(id: "B-007", key: "Notes", value: "agent note"))

    #expect(session.conflicts(with: remote) == ["B-007"])
    let skipped = session.rebase(onto: remote, sha: "b", keepTheirs: ["B-007"])
    #expect(skipped.isEmpty)
    #expect(session.current.item("B-008")?.title == "Theirs")
    #expect(session.current.item("B-009")?.title == "Mine")
    #expect(session.current.item("B-006")?.priority == .p1)
    #expect(session.current.item("B-007")?.priority == .p3)
    #expect(session.baseSHA == "b")
    #expect(session.commitMessage == "backlog: add B-009, B-006 P1")
}

@Test func undoReplaysTheRest() throws {
    var session = EditSession(base: BacklogDocument(parsing: sample), sha: nil)
    try session.perform(.setPriority(id: "B-006", priority: .p1))
    try session.perform(.editTitle(id: "B-006", title: "Renamed"))
    session.undo()
    #expect(session.current.item("B-006")?.title == "Add an empty-state message")
    #expect(session.current.item("B-006")?.priority == .p1)
}

@Test func settingsJSON() throws {
    let s = SharedSettings(repos: ["CoachSteff/tabletop"])
    #expect(try SharedSettings(json: s.json) == s)
}

@Test func newItemsFollowTheFileSpacing() throws {
    let spaced = """
    ---
    next_id: 3
    ---

    ## Ready

    ### B-001 One  `P2`
    - Done when: a

    ### B-002 Two  `P2`
    - Done when: b

    ## Open

    """
    let doc = try BacklogDocument(parsing: spaced)
        .applying(.add(id: "B-003", title: "Three", priority: .p2, doneWhen: "c", notes: nil, source: "Steff", date: today))
    #expect(doc.text.contains("- Done when: b\n\n### B-003 Three  `P2`\n- Added: \(today) · source: Steff\n- Done when: c\n\n## Open\n"))

    let compact = try BacklogDocument(parsing: sample)
        .applying(.move(id: "B-006", to: .doing, index: nil, date: today))
    #expect(compact.text.contains("attempt: 1\n### B-006 Add an empty-state message  `P2`"))
    #expect(compact.text.contains("## Ready\n\n## Open\n"))
}

// The top of the real BACKLOG.md just before commit cffe4b9, which made B-008 P1 from the iPhone.
let beforePriorityChange = """
---
title: Backlog — tabletop
project: tabletop
next_id: 19
last_groomed: 2026-12-06
---

## Doing
### B-012 Refresh unchanged backlogs when the app comes back to the front  `P2`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: after BACKLOG.md is changed on GitHub (another device or a session), bringing the app to the front shows the change without Reload; a backlog with unsaved edits is left alone.
- Notes: today a backlog loads once per launch, so the Mac and the iPhone drift until a save hits a conflict.
- Started: 2026-12-06
- Notes: refresh seen on the iPhone 2026-12-06: B-012 moved from Ready to Doing after switching apps, no Reload.

## Ready
### B-008 Verify that a priority change reaches GitHub  `P2`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: changing the priority of an existing item and saving makes a commit whose message names the item and new priority and whose BACKLOG.md shows the new badge; a TabletopKit test covers setPriority through to the file text.
- Notes: none of the three saves so far (6413e95, bbd705a, 4e36f4a) carried a priority change, so this path is untested on a real repo.

### B-009 Keep an unfollowed repo from coming back after a settings conflict  `P2`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: the merge of two followed lists is a three-way merge against the last synced list; a TabletopKit test passes where one device unfollows a repo while the other follows a new one, and the result has the new repo and not the unfollowed one.

"""

// B-008: the same path a save takes in the app, from the edit to the file text and commit message.
@Test func priorityChangeReachesFileAndCommitMessage() throws {
    var session = EditSession(base: BacklogDocument(parsing: beforePriorityChange), sha: "a")
    try session.perform(.setPriority(id: "B-008", priority: .p1))

    let before = beforePriorityChange.components(separatedBy: "\n")
    let after = session.current.text.components(separatedBy: "\n")
    #expect(after.count == before.count)
    let heading = before.firstIndex(of: "### B-008 Verify that a priority change reaches GitHub  `P2`")!
    #expect(after[heading] == "### B-008 Verify that a priority change reaches GitHub  `P1`")
    #expect(after[heading].hasSuffix("  `P1`"))
    for i in before.indices where i != heading {
        #expect(after[i] == before[i], "line \(i + 1) changed")
    }

    #expect(session.commitMessage == "backlog: B-008 P1")
}

// Frontmatter with a nested autopilot block whose children share names with top-level keys.
// Built from lines so the trailing spaces survive the editor.
private let nestedFrontmatterBacklog = [
    "---",
    "title: Backlog — tabletop",
    "project: tabletop",
    "# hand-edited, the app never writes this",
    "autopilot:",
    "  paused: manual   ",
    "  title: nightly groom",
    "  last_groomed: 2026-12-01",
    "  next_id: 99",
    "",
    "notes: keep these  ",
    "last_groomed: 2026-12-11",
    "next_id: 10",
    "---",
    "",
    "## Ready",
    "### B-008 Verify that a priority change reaches GitHub  `P2`",
    "- Added: 2026-12-06 · source: Steff",
    "- Done when: a priority change saves and the file keeps its frontmatter",
    "",
    "## Open",
    "### B-009 Look at offline mode  `P3`",
    "- Done when: (not yet defined)",
    "",
].joined(separator: "\n")

private func changedLines(_ before: String, _ after: String) -> [String] {
    let a = before.components(separatedBy: "\n"), b = after.components(separatedBy: "\n")
    guard a.count == b.count else { return ["<line count changed>"] }
    return a.indices.filter { a[$0] != b[$0] }.map { a[$0] }
}

@Test func nestedFrontmatterSurvivesAnItemEditByteForByte() throws {
    let before = nestedFrontmatterBacklog
    let closing = before.components(separatedBy: "\n").dropFirst().firstIndex(of: "---")!
    let frontmatter = before.components(separatedBy: "\n")[...closing].joined(separator: "\n") + "\n"

    var session = EditSession(base: BacklogDocument(parsing: before), sha: "a")
    try session.perform(.setPriority(id: "B-008", priority: .p1))
    let after = session.current.text

    #expect(after.hasPrefix(frontmatter))
    #expect(changedLines(before, after) == ["### B-008 Verify that a priority change reaches GitHub  `P2`"])
    #expect(after.components(separatedBy: "\n").contains("### B-008 Verify that a priority change reaches GitHub  `P1`"))
}

@Test func setMetaChangesOnlyTheTopLevelLine() {
    let before = nestedFrontmatterBacklog
    var doc = BacklogDocument(parsing: before)
    #expect(doc.meta("last_groomed") == "2026-12-11")
    #expect(doc.meta("next_id") == "10")

    doc.setMeta("last_groomed", "2026-12-21")
    doc.setMeta("next_id", "12")

    #expect(changedLines(before, doc.text) == ["last_groomed: 2026-12-11", "next_id: 10"])
    let lines = doc.text.components(separatedBy: "\n")
    #expect(lines.contains("last_groomed: 2026-12-21"))
    #expect(lines.contains("next_id: 12"))
    #expect(lines.contains("  last_groomed: 2026-12-01"))
    #expect(lines.contains("  next_id: 99"))
    #expect(doc.meta("last_groomed") == "2026-12-21")
}

@Test func setMetaAddsAKeyThatOnlyExistsNested() {
    let before = nestedFrontmatterBacklog
    var doc = BacklogDocument(parsing: before)
    #expect(doc.meta("paused") == nil)

    doc.setMeta("paused", "auto")

    #expect(doc.meta("paused") == "auto")
    var expected = before.components(separatedBy: "\n")
    expected.insert("paused: auto", at: expected.dropFirst().firstIndex(of: "---")!)
    #expect(doc.text == expected.joined(separator: "\n"))
    #expect(doc.text.components(separatedBy: "\n").contains("  paused: manual   "))
}
