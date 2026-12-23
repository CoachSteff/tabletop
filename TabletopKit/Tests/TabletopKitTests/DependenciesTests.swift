import Foundation
import Testing
@testable import TabletopKit

/// `- Depends on: B-005, B-012`: read always, written only with the switch on (B-122).
@Suite struct DependenciesTests {
    static let on = BacklogFormat(writesNewFormat: true)
    static let v1 = "format_version: 1\n"

    /// B-001 in Ready with `lines` below its Done when; B-002 and B-003 in Open, B-004 in Done.
    static func file(_ lines: String = "", version: String = v1) -> String {
        """
        ---
        title: Backlog — demo
        next_id: 5
        \(version)---

        ## Ready

        ### B-001 First  `P2`
        - Done when: it works
        \(lines)
        ## Open

        ### B-002 Second  `P3`
        - Checked: 2026-12-01

        ### B-003 Third  `P3`
        - Checked: 2026-12-01

        ## Blocked

        ## Done

        ### B-004 Fourth  `P3`
        - Done: 2026-12-02 · evidence: seen

        ## Dropped

        """
    }

    static func doc(_ lines: String = "", version: String = v1) -> BacklogDocument { BacklogDocument(parsing: file(lines, version: version)) }

    static func item(_ lines: String...) -> BacklogItem { BacklogItem(id: "B-001", title: "First", priority: .p2, body: lines) }

    // MARK: Reading

    @Test(arguments: [
        ("B-005", ["B-005"]), ("B-005, B-012", ["B-005", "B-012"]), ("B-005,B-012", ["B-005", "B-012"]),
        ("  B-005 ,   B-012  ", ["B-005", "B-012"]), ("B-012, B-005, B-012", ["B-012", "B-005"]), ("B-1000", ["B-1000"]),
    ])
    func aListOfIDsIsRead(_ value: String, _ ids: [String]) {
        let it = Self.item("- Added: 2026-12-01", "- Depends on: \(value)")
        #expect(it.dependsOn == ids)
        #expect(it.record(in: .ready).map(\.key) == ["Added"])
    }

    @Test(arguments: ["", "B-005 and B-012", "B-005, the new server", "the new server", "B-005,", ", B-005", "B-005; B-012", "B-005 B-012",
                      "b-005", "B-", "B-x", "B-+5", "B-005 (first)", "TASK-5", "`B-005`"])
    func anythingElseStaysText(_ value: String) throws {
        let it = Self.item("- Depends on: \(value)")
        #expect(it.dependsOn.isEmpty)
        #expect(it.record(in: .ready).map { "\($0.key): \($0.value)" } == ["Depends on: \(value)"])

        // A list goes on a line of its own; the text is never rewritten.
        let line = "- Depends on: \(value)\n"
        let set = try Self.doc(line).applying(.setDependencies(id: "B-001", ids: ["B-002"]), format: Self.on)
        #expect(set.text == Self.file(line + "- Depends on: B-002\n"))
        #expect(set.item("B-001")?.dependsOn == ["B-002"] && set.item("B-001")?.record(in: .ready).map(\.value) == [value])
        #expect(try set.applying(.setDependencies(id: "B-001", ids: []), format: Self.on).text == Self.file(line))
    }

    @Test func onlyTheFirstListCounts() {
        let it = Self.item("- Depends on: B-002", "- Depends on: B-003", "  - Depends on: B-004")
        #expect(it.dependsOn == ["B-002"])
        #expect(it.record(in: .ready).map(\.value) == ["B-003"])
        #expect(Self.item("- Waiting on: B-002").dependsOn.isEmpty)
    }

    @Test func eachIDIsFoundOrReportedMissing() {
        let doc = Self.doc("- Depends on: B-002, B-004, B-099, B-001\n")
        #expect(doc.dependencies(doc.item("B-001")!.dependsOn, of: "B-001") == [
            .item(id: "B-002", title: "Second", kind: .open), .item(id: "B-004", title: "Fourth", kind: .done),
            .missing(id: "B-099"), .itself(id: "B-001"),
        ])
    }

    @Test func readingNeedsNoVersionAndOrdinaryEditsLeaveTheLineAlone() throws {
        for version in ["", Self.v1] {
            let line = "- Depends on: B-002 ,B-099, B-001\n"
            let doc = Self.doc(line, version: version)
            #expect(doc.text == Self.file(line, version: version) && doc.item("B-001")?.dependsOn.count == 3)
            #expect(try doc.applying(.setPriority(id: "B-001", priority: .p1)).text
                == Self.file(line, version: version).replacingOccurrences(of: "First  `P2`", with: "First  `P1`"))
            let moved = try doc.applying(.move(id: "B-001", to: .doing, index: nil, date: "2026-12-22"))
            #expect(moved.text.contains("\n" + line) && moved.formatVersion == doc.formatVersion)
        }
    }

    // MARK: Writing

    @Test func setChangeAndClear() throws {
        var session = EditSession(base: Self.doc(), sha: "a", format: Self.on)
        try session.perform(.setDependencies(id: "B-001", ids: ["B-003", "B-002", "B-003"]))
        #expect(session.current.text == Self.file("- Depends on: B-003, B-002\n"))
        #expect(session.commitMessage == "backlog: B-001 depends on")
        try session.perform(.setDependencies(id: "B-001", ids: ["B-004"]))
        #expect(session.current.text == Self.file("- Depends on: B-004\n"))
        try session.perform(.setDependencies(id: "B-001", ids: []))
        #expect(session.current.text == Self.file())
        session.undo()
        #expect(session.current.text == Self.file("- Depends on: B-004\n"))
    }

    @Test func theSameListKeepsItsLineAsWritten() throws {
        let line = "- Depends on:  B-002 ,B-003\n"
        #expect(try Self.doc(line).applying(.setDependencies(id: "B-001", ids: ["B-002", "B-003"]), format: Self.on).text == Self.file(line))
    }

    @Test func theSwitchOffRefusesEveryWay() throws {
        for lines in ["", "- Depends on: B-002\n", "- Depends on: the server\n"] {
            for version in ["", Self.v1] {
                let text = Self.file(lines, version: version)
                var session = EditSession(base: BacklogDocument(parsing: text), sha: "a")
                let ways: [BacklogOp] = [
                    .setDependencies(id: "B-001", ids: ["B-003"]), .setDependencies(id: "B-001", ids: []),
                    .setField(id: "B-001", key: "Depends on", value: "B-003"), .setField(id: "B-001", key: "Depends on", value: nil),
                    .setField(id: "B-001", key: " Depends on ", value: "B-003"), .setField(id: "B-001", key: "Depends on", value: "the server"),
                ]
                for op in ways {
                    #expect(throws: BacklogRuleError.newFormatOff, "\(op)") { try session.perform(op) }
                    #expect(throws: BacklogRuleError.newFormatOff, "\(op)") { try session.perform(session.current.upgradingIfNeeded([op])) }
                }
                #expect(session.current.text == text && !session.hasChanges)
            }
        }
    }

    @Test func setFieldNeverWritesTheLineEvenWithTheSwitchOn() {
        for value in ["B-001", "B-099", "the server", nil] {
            #expect(throws: BacklogRuleError.useDependencies("B-001")) {
                try Self.doc("- Depends on: B-002\n").applying(.setField(id: "B-001", key: "Depends on", value: value), format: Self.on)
            }
        }
    }

    @Test func itselfAndUnknownIDsAreRefused() throws {
        let doc = Self.doc()
        #expect(throws: BacklogRuleError.dependsOnItself("B-001")) { try doc.applying(.setDependencies(id: "B-001", ids: ["B-002", "B-001"]), format: Self.on) }
        for bad in ["B-099", "B-2", "the server", "", "B-002\n## Done"] {
            #expect(throws: BacklogRuleError.noSuchItem(bad)) { try doc.applying(.setDependencies(id: "B-001", ids: [bad]), format: Self.on) }
        }
        #expect(throws: BacklogRuleError.noSuchItem("B-050")) { try doc.applying(.setDependencies(id: "B-050", ids: ["B-002"]), format: Self.on) }
        #expect(throws: BacklogRuleError.itemClosed("B-004")) { try doc.applying(.setDependencies(id: "B-004", ids: ["B-002"]), format: Self.on) }
        let inSprint = try doc.applying(.move(id: "B-001", to: .doing, index: nil, date: "2026-12-22"))
        let locked = BacklogDocument(parsing: inSprint.text.replacingOccurrences(of: "- Done when: it works\n", with: "- Done when: it works\n- Sprint: x\n"))
        #expect(throws: BacklogRuleError.inSprint("B-001")) { try locked.applying(.setDependencies(id: "B-001", ids: ["B-002"]), format: Self.on) }
    }

    /// An archived item keeps its place in the list while another is added or removed.
    @Test func aMissingIDAlreadyOnTheLineMayStay() throws {
        let doc = Self.doc("- Depends on: B-099, B-002\n")
        #expect(try doc.applying(.setDependencies(id: "B-001", ids: ["B-099", "B-003"]), format: Self.on).text == Self.file("- Depends on: B-099, B-003\n"))
        #expect(throws: BacklogRuleError.noSuchItem("B-098")) { try doc.applying(.setDependencies(id: "B-001", ids: ["B-099", "B-098"]), format: Self.on) }
    }

    @Test func aFileWithoutAVersionIsUpgradedInTheSameStep() throws {
        let old = Self.doc(version: ""), set = BacklogOp.setDependencies(id: "B-001", ids: ["B-002"])
        #expect(throws: BacklogRuleError.needsFormatVersion) { try old.applying(set, format: Self.on) }
        #expect(old.upgradingIfNeeded([set]) == [.upgradeFormat, set])
        var session = EditSession(base: old, sha: "a", format: Self.on)
        try session.perform(old.upgradingIfNeeded([set]))
        #expect(session.current.text == Self.file("- Depends on: B-002\n"))
        // Nothing to upgrade: a known version, an ordinary edit, or a line that goes away.
        #expect(Self.doc().upgradingIfNeeded([set]) == [set])
        let others: [BacklogOp] = [.setPriority(id: "B-001", priority: .p1), .setDependencies(id: "B-001", ids: [])]
        #expect(old.upgradingIfNeeded(others) == others)
        #expect(try Self.doc("- Depends on: B-002\n", version: "").applying(others[1], format: Self.on).text == Self.file(version: ""))
    }

    // MARK: The form

    @Test func theFormSendsTheListOnlyWhenItChanged() throws {
        let doc = Self.doc("- Depends on: B-002\n"), item = doc.item("B-001")!
        var edit = ItemEdit(item)
        #expect(try edit.ops(for: item, in: .ready, date: "2026-12-22").isEmpty)
        edit.dependsOn.append("B-003")
        #expect(try edit.ops(for: item, in: .ready, date: "2026-12-22") == [.setDependencies(id: "B-001", ids: ["B-002", "B-003"])])
        // Before the action that closes the item.
        #expect(try doc.ops(.done(evidence: "seen", commit: nil), on: "B-001", draft: edit, date: "2026-12-22").first
            == .setDependencies(id: "B-001", ids: ["B-002", "B-003"]))
        // Someone else made the same change.
        #expect(try edit.ops(for: Self.doc("- Depends on: B-002, B-003\n").item("B-001")!, in: .ready, date: "2026-12-22").isEmpty)
    }

    /// Closing with a typed answer looks at the item as the draft leaves it, in an old file too.
    @Test func aDraftWithAnAnswerWorksInAFileWithoutAVersion() throws {
        let blocked = Self.file(version: "").replacingOccurrences(of: "## Blocked\n", with: "## Blocked\n\n### B-006 Sixth  `P2`\n- Waiting on: Steff, which one?\n")
        var session = EditSession(base: BacklogDocument(parsing: blocked), sha: "a", format: Self.on)
        var edit = ItemEdit(session.current.item("B-006")!)
        edit.dependsOn = ["B-002"]
        edit.answer = "that one"
        let ops = try session.current.ops(.drop(reason: "no"), on: "B-006", draft: edit, date: "2026-12-22", format: Self.on)
        try session.perform(session.current.upgradingIfNeeded(ops))
        #expect(session.current.formatVersion == .known && session.current.sectionKind(of: "B-006") == .dropped)
        #expect(session.current.item("B-006")?.dependsOn == ["B-002"])
    }

    // MARK: Rebase

    @Test func aRenumberedItemIsRenumberedInTheListsOfTheSameSession() throws {
        func add(_ id: String, _ title: String) -> BacklogOp {
            .add(id: id, title: title, priority: .p2, doneWhen: "it works", notes: nil, source: "app", date: "2026-12-22")
        }
        var session = EditSession(base: Self.doc(), sha: "a", format: Self.on)
        try session.perform([add("B-005", "Mine"), add("B-006", "Mine too")])
        try session.perform(.setDependencies(id: "B-001", ids: ["B-006", "B-002", "B-005"]))
        try session.perform(.setDependencies(id: "B-005", ids: ["B-006"]))

        let remote = try Self.doc().applying(add("B-005", "Theirs"))
        #expect(session.rebase(onto: remote, sha: "b", keepTheirs: []).isEmpty)
        let now = session.current
        #expect(now.item("B-005")?.title == "Theirs" && now.item("B-006")?.title == "Mine" && now.item("B-007")?.title == "Mine too")
        #expect(now.item("B-001")?.dependsOn == ["B-007", "B-002", "B-006"])
        #expect(now.item("B-006")?.dependsOn == ["B-007"] && now.item("B-005")?.dependsOn == [])
        #expect(session.ops.suffix(2) == [.setDependencies(id: "B-001", ids: ["B-007", "B-002", "B-006"]), .setDependencies(id: "B-006", ids: ["B-007"])])
    }

    @Test func anItemThatLeftTheFileMeanwhileIsReportedNotWritten() throws {
        var session = EditSession(base: Self.doc(), sha: "a", format: Self.on)
        try session.perform(.setDependencies(id: "B-001", ids: ["B-004"]))
        let archived = Self.file().replacingOccurrences(of: "### B-004 Fourth  `P3`\n- Done: 2026-12-02 · evidence: seen\n\n", with: "")
        let skipped = session.rebaseReportingErrors(onto: BacklogDocument(parsing: archived), sha: "b", keepTheirs: [])
        #expect(skipped.map { $0.error as? BacklogRuleError } == [.noSuchItem("B-004")])
        #expect(session.current.text == archived && !session.hasChanges)
    }
}
