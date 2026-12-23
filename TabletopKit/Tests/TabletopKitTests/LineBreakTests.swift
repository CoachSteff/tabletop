import Foundation
import Testing
@testable import TabletopKit

private let file = """
---
title: Backlog — demo
project: demo
next_id: 3
---

## Doing

## Ready
### B-001 First  `P2`
- Added: 2026-12-01 · source: Steff
- Done when: it works
- Notes: short
### B-002 Second  `P3`
- Added: 2026-12-01 · source: Steff
- Done when: it works

## Open

## Blocked
### B-003 Third  `P2`
- Added: 2026-12-01 · source: Steff
- Done when: it works
- Waiting on: Steff: which one?
- Checked: 2026-12-01

## Done

## Dropped

"""

private let breaks = ["\n", "\r", "\r\n", "\u{2028}", "\u{2029}", "\u{85}", "\u{0B}", "\u{0C}"]
private let date = "2026-12-22"

/// Text that would add a section, an item and two fields if its line breaks reached the file.
private func nasty(_ br: String) -> String { "one\(br)## Done\(br)### B-009 Fake\(br)- Depends on: B-002\(br)- Done: x\(br)" }
private func flat(_ br: String) -> String { "one ## Done ### B-009 Fake - Depends on: B-002 - Done: x" }
private func block(_ br: String) -> String { "one\n## Done\n### B-009 Fake\n- Depends on: B-002\n- Done: x" }

private func structure(_ doc: BacklogDocument) -> [String] {
    doc.sections.map { "\($0.title): " + $0.items.map(\.id).joined(separator: " ") }
}

/// What was written reads back as the same items, sections and values.
private func readBack(_ doc: BacklogDocument) -> BacklogDocument {
    let again = BacklogDocument(parsing: doc.text)
    #expect(again.text == doc.text)
    #expect(structure(again) == structure(doc))
    for (_, item) in doc.allItems {
        let other = again.item(item.id)
        #expect(other?.title == item.title)
        #expect(other?.priority == item.priority)
        #expect(other?.fields.map { "\($0.key)=\($0.value)" } == item.fields.map { "\($0.key)=\($0.value)" })
        #expect(other?.field("Notes") == item.field("Notes"))
    }
    #expect(!doc.text.unicodeScalars.contains { $0 != "\n" && CharacterSet.newlines.contains($0) })
    return again
}

@Test(arguments: breaks) func aTitleWithLineBreaksStaysOneLine(br: String) throws {
    let doc = BacklogDocument(parsing: file)
    for op in [BacklogOp.editTitle(id: "B-001", title: nasty(br)),
               .add(id: "B-004", title: nasty(br), priority: .p1, doneWhen: nil, notes: nil, source: "Steff", date: date)] {
        let out = readBack(try doc.applying(op))
        #expect(out.item(op.itemID!)?.title == flat(br))
        #expect(out.allItems.count == (op.itemID == "B-004" ? 4 : 3))
        #expect(out.item(op.itemID!)?.field("Done") == nil)
    }
}

@Test(arguments: breaks) func everyFieldWithLineBreaksStaysOneLine(br: String) throws {
    let doc = BacklogDocument(parsing: file)
    let text = nasty(br)
    let cases: [(BacklogOp, String, String, String)] = [
        (.setField(id: "B-001", key: "Done when", value: text), "B-001", "Done when", flat(br)),
        (.setField(id: "B-003", key: "Waiting on", value: text), "B-003", "Waiting on", flat(br)),
        (.setField(id: "B-001", key: "Other", value: text), "B-001", "Other", flat(br)),
        (.answer(id: "B-003", text: text, date: date), "B-003", "Answer", "\(date) \(flat(br))"),
        (.markDone(id: "B-001", evidence: text, commit: "a\(br)## b", date: date), "B-001", "Done", "\(date) · evidence: \(flat(br)) · commit a ## b"),
        (.drop(id: "B-001", reason: text, date: date), "B-001", "Dropped", "\(date) · why: \(flat(br))"),
        (.add(id: "B-004", title: "New", priority: .p2, doneWhen: text, notes: nil, source: "x\(br)## y", date: date), "B-004", "Done when", flat(br)),
        (.add(id: "B-004", title: "New", priority: .p2, doneWhen: nil, notes: nil, source: "x\(br)## y", date: date), "B-004", "Added", "\(date) · source: x ## y"),
    ]
    for (op, id, key, value) in cases {
        let out = readBack(try doc.applying(op))
        #expect(out.item(id)?.field(key) == value)
        #expect(out.sections.count == 6)
        #expect(out.allItems.count == (id == "B-004" ? 4 : 3))
    }
}

@Test(arguments: breaks) func notesKeepTheirLinesWithoutChangingTheFile(br: String) throws {
    let doc = BacklogDocument(parsing: file)
    for op in [BacklogOp.setField(id: "B-001", key: "Notes", value: nasty(br)),
               .add(id: "B-004", title: "New", priority: .p2, doneWhen: "x", notes: nasty(br), source: "Steff", date: date)] {
        let out = readBack(try doc.applying(op))
        #expect(out.item(op.itemID!)?.field("Notes") == block(br))
        #expect(out.item(op.itemID!)?.dependsOn == [])
        #expect(out.item(op.itemID!)?.field("Done") == nil)
        #expect(out.sections.count == 6)
        #expect(out.allItems.count == (op.itemID == "B-004" ? 4 : 3))
    }
}

@Test func blankAndIndentedLinesInNotesReadBack() throws {
    let notes = "first\n\n  indented\n\n\n## not a section"
    var doc = try BacklogDocument(parsing: file).applying(.setField(id: "B-001", key: "Notes", value: notes))
    #expect(doc.text.contains("- Notes: first\n  \n    indented\n  \n  \n  ## not a section\n### B-002"))
    #expect(readBack(doc).item("B-001")?.field("Notes") == notes)
    // A later field goes below the block, a shorter value replaces it whole, an empty one removes it.
    doc = try doc.applying(.stampChecked(id: "B-001", date: date))
    #expect(doc.text.contains("  ## not a section\n- Checked: \(date)\n"))
    doc = try doc.applying(.setField(id: "B-001", key: "Notes", value: "short"))
    #expect(doc.text.contains("- Notes: short\n- Checked"))
    doc = try doc.applying(.setField(id: "B-001", key: "Notes", value: notes))
    doc = try doc.applying(.setField(id: "B-001", key: "Notes", value: "\r\n"))
    #expect(doc.item("B-001")?.field("Notes") == nil)
    #expect(!doc.text.contains("indented"))
}

@Test func anEmptyValueAfterJoiningIsStillRefused() {
    let doc = BacklogDocument(parsing: file)
    #expect(throws: BacklogRuleError.emptyTitle) { try doc.applying(.editTitle(id: "B-001", title: "\u{2028}\r\n")) }
    #expect(throws: BacklogRuleError.needsDoneWhen("B-001")) { try doc.applying(.setField(id: "B-001", key: "Done when", value: "\n")) }
    #expect(throws: BacklogRuleError.needsEvidence("B-001")) { try doc.applying(.markDone(id: "B-001", evidence: "\r\n", commit: nil, date: date)) }
    #expect(throws: BacklogRuleError.needsReason("B-001")) { try doc.applying(.drop(id: "B-001", reason: "\u{2029}", date: date)) }
}

@Test func replayedEditsStayOnTheirLines() throws {
    var session = EditSession(base: BacklogDocument(parsing: file), sha: "1")
    try session.perform([.add(id: "B-003", title: nasty("\n"), priority: .p2, doneWhen: nil, notes: nasty("\r\n"), source: "Steff", date: date),
                         .editTitle(id: "B-001", title: nasty("\r"))])
    var remote = BacklogDocument(parsing: file)
    remote = try remote.applying(.add(id: "B-004", title: "Theirs", priority: .p2, doneWhen: nil, notes: nil, source: "x", date: date))
    #expect(session.rebase(onto: remote, sha: "2", keepTheirs: []) == [])
    let out = readBack(session.current)
    #expect(out.item("B-005")?.title == flat("\n"))
    #expect(out.item("B-005")?.field("Notes") == block("\n"))
    #expect(out.item("B-001")?.title == flat("\r"))
    #expect(out.allItems.count == 5)
}

@Test func aNewFileAndAutopilotValuesStayOnTheirLines() throws {
    let new = BacklogDocument.empty(project: "a\n## b", date: date)
    #expect(readBack(new).meta("project") == "a ## b")
    #expect(new.sections.count == 6)

    for br in breaks {
        let changes = [AutopilotChange(field: .rollback, value: .string("a\(br)## b")), AutopilotChange(field: .checks, value: .list(["c\(br)### d"]))]
        var doc = try BacklogDocument(parsing: file).applying(.setAutopilot(changes))
        #expect(readBack(doc).text.contains("  rollback: \"a ## b\"\n"))
        #expect(doc.text.contains("  checks: [\"c ### d\"]\n"))
        // And on a block that is already there.
        doc = try doc.applying(.setAutopilot([AutopilotChange(field: .rollback, value: .string("e\(br)f"))]))
        #expect(readBack(doc).text.contains("  rollback: \"e f\"\n"))
    }
}

@Test func theFormShowsNoChangeForWhatIsAlreadyStored() throws {
    let doc = BacklogDocument(parsing: file)
    var edit = ItemEdit(doc.item("B-001")!)
    edit.title = "New\r\ntitle\n"
    edit.notes = "one\r\ntwo\n"
    let ops = try edit.ops(for: doc.item("B-001")!, in: .ready, date: date)
    let saved = try ops.reduce(doc) { try $0.applying($1) }
    let item = saved.item("B-001")!
    #expect(item.title == "New title")
    #expect(item.field("Notes") == "one\ntwo")
    // The form as typed, and one freshly opened, both against the saved item.
    #expect(try edit.ops(for: item, in: .ready, date: date) == [])
    #expect(try ItemEdit(item).ops(for: item, in: .ready, date: date) == [])
    var again = ItemEdit(item)
    again.title += "\n"
    again.notes = "one\r\ntwo\r\n"
    again.doneWhen += "\n"
    #expect(try again.ops(for: item, in: .ready, date: date) == [])
}

/// Hand-written indented lines, under Notes and under other fields.
private let indented = file
    .replacingOccurrences(of: "- Notes: short\n", with: "- Notes: short\n  more\n      deeper\n- Why: because\n  and so\n")
    .replacingOccurrences(of: "- Done when: it works\n\n## Open", with: "- Done when: it works\n  and more\n- Notes:\n  under an empty line\n\n## Open")

@Test func handWrittenIndentedLinesStayAsTheyAre() throws {
    let doc = BacklogDocument(parsing: indented)
    #expect(doc.text == indented)
    #expect(doc.item("B-001")?.field("Notes") == "short\nmore\n    deeper")
    #expect(doc.item("B-002")?.field("Notes") == "under an empty line")
    for id in ["B-001", "B-002"] {
        #expect(try ItemEdit(doc.item(id)!).ops(for: doc.item(id)!, in: .ready, date: date) == [])
    }
    // An edit elsewhere leaves them alone.
    let out = try doc.applying(.setPriority(id: "B-003", priority: .p1))
    #expect(out.text == indented.replacingOccurrences(of: "### B-003 Third  `P2`", with: "### B-003 Third  `P1`"))
}

@Test func unindentedLinesAfterNotesAreLeftAsTheyAre() throws {
    let text = file.replacingOccurrences(of: "- Notes: short\n", with: "- Notes: short\nand a plain second line\n")
    let doc = BacklogDocument(parsing: text)
    #expect(doc.text == text)
    #expect(doc.item("B-001")?.field("Notes") == "short")
    let out = try doc.applying(.setField(id: "B-001", key: "Notes", value: "new\nsecond"))
    #expect(out.text == text.replacingOccurrences(of: "- Notes: short\n", with: "- Notes: new\n  second\n"))
    #expect(readBack(out).item("B-001")?.field("Notes") == "new\nsecond")
}

@Test func theFixturesAndThisBacklogRoundTrip() throws {
    var root = URL(filePath: #filePath)
    for _ in 0..<4 { root.deleteLastPathComponent() }
    let fixtures = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "Fixtures")
    let names = try FileManager.default.contentsOfDirectory(atPath: fixtures.path()).filter { $0.hasSuffix(".md") }
    #expect(names.count >= 4)
    for url in names.map({ fixtures.appending(path: $0) }) + [root.appending(path: "BACKLOG.md")] {
        let data = try Data(contentsOf: url)
        #expect(Data(BacklogDocument(parsing: String(decoding: data, as: UTF8.self)).text.utf8) == data, "\(url.lastPathComponent)")
    }
}
