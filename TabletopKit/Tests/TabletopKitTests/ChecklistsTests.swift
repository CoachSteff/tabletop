import Foundation
import Testing
@testable import TabletopKit

/// `- Acceptance criteria:` and `- Definition of Done:` with a state per line: read always, written only with the switch on (B-121).
@Suite struct ChecklistsTests {
    static let on = BacklogFormat(writesNewFormat: true)
    static let v1 = "format_version: 1\n"
    static let day = "2026-12-22"
    static let both = """
    - Acceptance criteria:
      - [x] deleting from an empty list shows the empty state
      - [ ] `npm test` passes
    - Definition of Done:
      - [ ] both builds pass

    """
    static let dod = "- Definition of Done:\n  - [ ] both builds pass\n"

    /// B-001 with `lines` in `section`; B-002 in Blocked, B-003 in Done, each with `lines` as well.
    static func file(_ lines: String, in section: SectionKind = .ready, version: String = v1) -> String {
        func b1(_ s: SectionKind) -> String { s == section ? "\n### B-001 First  `P2`\n- Added: 2026-12-01\n\(lines)" : "" }
        return """
        ---
        title: Backlog — demo
        next_id: 4
        \(version)---

        ## Doing
        \(b1(.doing))
        ## Ready
        \(b1(.ready))
        ## Open
        \(b1(.open))
        ## Blocked

        ### B-002 Second  `P3`
        - Waiting on: Steff, which one?
        \(lines)
        ## Done

        ### B-003 Third  `P3`
        - Done: 2026-12-02 · evidence: seen
        \(lines)
        ## Dropped

        """
    }

    static func doc(_ lines: String, in section: SectionKind = .ready, version: String = v1) -> BacklogDocument {
        BacklogDocument(parsing: file(lines, in: section, version: version))
    }

    static func item(_ text: String) -> BacklogItem {
        BacklogItem(id: "B-001", title: "First", priority: .p2, body: text.components(separatedBy: "\n"))
    }

    static func edit(_ change: ChecklistChange, _ list: ChecklistKind = .acceptance, of id: String = "B-001") -> BacklogOp {
        .editChecklist(id: id, list: list, change: change)
    }

    /// The body of B-001 after the edits, without the Added line and the blank at the end.
    static func after(_ lines: String, _ ops: BacklogOp..., in section: SectionKind = .open) throws -> String {
        let doc = try ops.reduce(doc(lines, in: section)) { try $0.applying($1, format: on) }
        return doc.item("B-001")!.body.dropFirst().dropLast().map { $0 + "\n" }.joined()
    }

    // MARK: Reading

    @Test func bothListsAreRead() {
        let it = Self.item("- Added: x\n" + Self.both + "- Notes: n")
        #expect(it.checklist(.acceptance) == [ChecklistLine("deleting from an empty list shows the empty state", checked: true), ChecklistLine("`npm test` passes")])
        #expect(it.checklist(.done) == [ChecklistLine("both builds pass")])
        #expect(it.record(in: .ready).map(\.key) == ["Added"])
    }

    @Test func oneListOrNone() {
        #expect(Self.item(Self.dod).checklist(.acceptance).isEmpty && Self.item(Self.dod).checklist(.done).count == 1)
        let none = Self.item("- Added: x\n- Done when: it works\n  - [ ] under no header")
        for list in ChecklistKind.allCases { #expect(none.checklist(list).isEmpty) }
    }

    @Test func statesAndIndents() {
        let it = Self.item("- Acceptance criteria:  \n  - [X] big\n\t- [x] tab\n    - [ ]  deeper \n\n  - [ ] after a blank\n  - [x] [ ] twice: B-001")
        #expect(it.checklist(.acceptance) == [
            ChecklistLine("big", checked: true), ChecklistLine("tab", checked: true), ChecklistLine("deeper"),
            ChecklistLine("after a blank"), ChecklistLine("[ ] twice: B-001", checked: true),
        ])
    }

    @Test func unknownLinesInAListAreSkippedNotTheEnd() {
        let it = Self.item("- Acceptance criteria:\n  - [ ] a\n    more about a\n  - no box\n  - [-] odd\n  - []\n  - [ ]\n  - [ ]b\n  * [ ] star\n  - [x] c\n- [ ] not indented\n  - [ ] outside")
        #expect(it.checklist(.acceptance).map(\.text) == ["a", "c"])
    }

    @Test(arguments: ["- Acceptance criteria:", "- Acceptance criteria:\n  some text", "- Acceptance criteria: see the design\n  - [ ] a", "- Acceptance criteria:\n- [ ] a"])
    func aHeaderWithoutAListStaysText(_ text: String) {
        let it = Self.item(text)
        #expect(it.checklist(.acceptance).isEmpty && !it.hasCriteria)
        #expect(it.record(in: .ready).map(\.key) == ["Acceptance criteria"])
    }

    @Test func onlyTheFirstListCountsAndOtherHeadersStayInRecord() {
        let it = Self.item("- Definition of Done:\n- Acceptance criteria:\n  - [ ] a\n- Acceptance criteria:\n  - [ ] b\n- acceptance criteria:\n  - [ ] c")
        #expect(it.checklist(.acceptance).map(\.text) == ["a"])
        #expect(it.record(in: .ready).map(\.key) == ["Definition of Done", "Acceptance criteria", "acceptance criteria"])
    }

    @Test func ordinaryEditsLeaveTheListsAlone() throws {
        let odd = "- Acceptance criteria: \n  - [X]  a \n    more\n\n\t- [ ] b\n- Definition of Done:\n  - [ ] c\n"
        for version in ["", Self.v1] {
            let doc = Self.doc(odd, version: version)
            #expect(doc.text == Self.file(odd, version: version))
            let ops: [BacklogOp] = [
                .setPriority(id: "B-001", priority: .p1), .editTitle(id: "B-001", title: "New"), .setField(id: "B-001", key: "Notes", value: "n"),
                .setField(id: "B-001", key: "Done when", value: "it works"), .stampChecked(id: "B-001", date: Self.day),
                .move(id: "B-001", to: .doing, index: nil, date: Self.day), .move(id: "B-001", to: .open, index: nil, date: Self.day),
                .answer(id: "B-002", text: "that one", date: Self.day), .markDone(id: "B-001", evidence: "seen", commit: nil, date: Self.day),
                .drop(id: "B-002", reason: "no", date: Self.day),
            ]
            for op in ops {
                let after = try doc.applying(op)
                #expect(after.text.components(separatedBy: odd).count == 4 && after.formatVersion == doc.formatVersion, "\(op)")
            }
        }
    }

    // MARK: Criteria

    @Test func anAcceptanceCriterionIsEnoughForReadyAndDoing() throws {
        for lines in [Self.both, "- Done when: (not yet defined)\n- Acceptance criteria:\n  - [ ] a\n"] {
            let doc = Self.doc(lines, in: .open)
            #expect(doc.item("B-001")!.hasCriteria && doc.item("B-001")!.doneWhen == nil)
            for to in [SectionKind.ready, .doing] {
                #expect(try doc.applying(.move(id: "B-001", to: to, index: nil, date: Self.day)).sectionKind(of: "B-001") == to)
            }
            #expect(try doc.applying(.answer(id: "B-002", text: "x", date: Self.day)).sectionKind(of: "B-002") == .ready)
        }
    }

    @Test func aDefinitionOfDoneAloneIsNot() {
        let doc = Self.doc(Self.dod, in: .open)
        #expect(!doc.item("B-001")!.hasCriteria)
        for to in [SectionKind.ready, .doing] {
            #expect(throws: BacklogRuleError.needsDoneWhen("B-001")) { try doc.applying(.move(id: "B-001", to: to, index: nil, date: Self.day)) }
        }
        #expect(throws: BacklogRuleError.needsDoneWhen("B-002")) { try doc.applying(.answer(id: "B-002", text: "x", date: Self.day)) }
    }

    @Test func theLastCriterionStaysOnReadyAndDoing() throws {
        let one = "- Acceptance criteria:\n  - [ ] a\n" + Self.dod
        let remove = Self.edit(.remove(ChecklistRef("a")))
        for kind in [SectionKind.ready, .doing] {
            #expect(throws: BacklogRuleError.needsDoneWhen("B-001")) { try Self.doc(one, in: kind).applying(remove, format: Self.on) }
            for value in [nil, "", " ", "(not yet defined)"] {
                let empty = BacklogOp.setField(id: "B-001", key: "Done when", value: value)
                #expect(throws: BacklogRuleError.needsDoneWhen("B-001")) { try Self.doc("- Done when: x\n" + Self.dod, in: kind).applying(empty) }
                #expect(try Self.doc("- Done when: x\n" + one, in: kind).applying(empty).item("B-001")!.hasCriteria)
            }
            #expect(try Self.doc("- Done when: x\n" + one, in: kind).applying(remove, format: Self.on).item("B-001")?.doneWhen == "x")
            #expect(try Self.after(one, Self.edit(.remove(ChecklistRef("both builds pass")), .done), in: kind) == "- Acceptance criteria:\n  - [ ] a\n")
        }
        #expect(try Self.after(one, remove) == Self.dod)
    }

    // MARK: Writing

    @Test func tickingChangesOnlyThatLine() throws {
        let text = Self.file(Self.both), line = ChecklistRef("`npm test` passes")
        var session = EditSession(base: BacklogDocument(parsing: text), sha: "a", format: Self.on)
        try session.perform(Self.edit(.tick(line, true)))
        let range = text.range(of: "  - [ ] `npm test`")!
        #expect(session.current.text == text.replacingCharacters(in: range, with: "  - [x] `npm test`"))
        #expect(session.commitMessage == "backlog: B-001 acceptance criteria")
        try session.perform(Self.edit(.tick(line, false)))
        #expect(session.current.text == text)
        session.undo()
        #expect(session.current.item("B-001")!.checklist(.acceptance).map(\.checked) == [true, true])
    }

    @Test func aTickKeepsTheLineAsWritten() throws {
        let odd = "- Acceptance criteria: \n\t- [X]   a [ ] b  \n    more\n"
        #expect(try Self.after(odd, Self.edit(.tick(ChecklistRef("a [ ] b"), true))) == odd)
        #expect(try Self.after(odd, Self.edit(.tick(ChecklistRef("a [ ] b"), false))) == odd.replacingOccurrences(of: "[X]", with: "[ ]"))
    }

    @Test func addChangeAndRemove() throws {
        #expect(try Self.after("- Notes: n\n", Self.edit(.add(ChecklistLine("a", checked: true))), Self.edit(.add(ChecklistLine("b"))), Self.edit(.add(ChecklistLine("c")), .done))
            == "- Notes: n\n- Acceptance criteria:\n  - [x] a\n  - [ ] b\n- Definition of Done:\n  - [ ] c\n")
        #expect(try Self.after(Self.both, Self.edit(.reword(ChecklistRef("`npm test` passes"), to: "`bun test` passes")))
            == Self.both.replacingOccurrences(of: "npm", with: "bun"))
        #expect(try Self.after(Self.both, Self.edit(.remove(ChecklistRef("`npm test` passes")))) == Self.both.replacingOccurrences(of: "  - [ ] `npm test` passes\n", with: ""))
        // Under a header that is there already, with the indent of the list, past the lines the app does not know.
        #expect(try Self.after("- Acceptance criteria:\n- Notes: n\n", Self.edit(.add(ChecklistLine("a")))) == "- Acceptance criteria:\n  - [ ] a\n- Notes: n\n")
        #expect(try Self.after("- Acceptance criteria:\n    - [ ] a\n      more\n- Notes: n\n", Self.edit(.add(ChecklistLine("b"))))
            == "- Acceptance criteria:\n    - [ ] a\n      more\n    - [ ] b\n- Notes: n\n")
        #expect(try Self.after("- Acceptance criteria: see the design\n", Self.edit(.add(ChecklistLine("a"))))
            == "- Acceptance criteria: see the design\n- Acceptance criteria:\n  - [ ] a\n")
        // Text the app does not show is never removed with a line.
        #expect(try Self.after("- Acceptance criteria:\n  - [ ] a\n    more\n", Self.edit(.remove(ChecklistRef("a")))) == "- Acceptance criteria:\n    more\n")
    }

    /// A list never comes between Notes and further lines of it.
    @Test func aNewListGoesBelowTheLinesOfNotes() throws {
        #expect(try Self.after("- Notes: n\n  more\n  - [ ] text\n", Self.edit(.add(ChecklistLine("a")))) == "- Notes: n\n  more\n  - [ ] text\n- Acceptance criteria:\n  - [ ] a\n")
    }

    /// Notes may run over more lines (B-131), so its lines and those of a list lie next to each other, in either order.
    @Test(arguments: [true, false]) func notesAndListsLeaveEachOtherAlone(_ notesFirst: Bool) throws {
        let notes = "- Notes: one\n  two\n  \n  - [ ] not a criterion\n  - Acceptance criteria:\n"
        func text(_ notes: String, _ lists: String) -> String { notesFirst ? notes + lists : lists + notes }
        let value = "one\ntwo\n\n- [ ] not a criterion\n- Acceptance criteria:"
        let doc = Self.doc(text(notes, Self.both), in: .open), it = doc.item("B-001")!
        #expect(doc.text == Self.file(text(notes, Self.both), in: .open))
        #expect(it.field("Notes") == value)
        #expect(it.checklist(.acceptance) == Self.item(Self.both).checklist(.acceptance) && it.checklist(.done).map(\.text) == ["both builds pass"])
        #expect(try ItemEdit(it).ops(for: it, in: .open, date: Self.day).isEmpty)

        func set(_ value: String?) -> BacklogOp { .setField(id: "B-001", key: "Notes", value: value) }
        #expect(try Self.after(text(notes, Self.both), set("new\nlines")) == text("- Notes: new\n  lines\n", Self.both))
        #expect(try Self.after(text(notes, Self.both), set(nil)) == Self.both)
        #expect(try Self.after(text(notes, Self.both), Self.edit(.tick(ChecklistRef("both builds pass"), true), .done))
            == text(notes, Self.both.replacingOccurrences(of: "[ ] both", with: "[x] both")))
        #expect(throws: BacklogRuleError.noSuchCriterion("B-001", "not a criterion")) {
            try Self.after(text(notes, Self.both), Self.edit(.tick(ChecklistRef("not a criterion"), true)))
        }
        // Down to no list at all, and back.
        #expect(try Self.after(text(notes, Self.dod), Self.edit(.remove(ChecklistRef("both builds pass")), .done)) == notes)
        #expect(try Self.after(notes, Self.edit(.add(ChecklistLine("both builds pass")), .done)) == notes + Self.dod)
    }

    @Test func aCriterionIsOneLineWithText() throws {
        let text = " a\r\n## Done\n\n- Sprint: x\u{2028}b "
        #expect(try Self.after("", Self.edit(.add(ChecklistLine(text)))) == "- Acceptance criteria:\n  - [ ] a ## Done  - Sprint: x b\n")
        #expect(try Self.after(Self.dod, Self.edit(.reword(ChecklistRef("both builds pass"), to: text), .done)) == "- Definition of Done:\n  - [ ] a ## Done  - Sprint: x b\n")
        for empty in ["", "  ", "\n"] {
            #expect(throws: BacklogRuleError.emptyCriterion("B-001")) { try Self.after("", Self.edit(.add(ChecklistLine(empty)))) }
            #expect(throws: BacklogRuleError.emptyCriterion("B-001")) { try Self.after(Self.dod, Self.edit(.reword(ChecklistRef("both builds pass"), to: empty), .done)) }
        }
    }

    @Test func linesWithTheSameTextAreToldApart() throws {
        let twice = "- Acceptance criteria:\n  - [ ] a\n  - [ ] b\n  - [ ] a\n"
        #expect(try Self.after(twice, Self.edit(.tick(ChecklistRef("a", index: 1, count: 2), true))) == "- Acceptance criteria:\n  - [ ] a\n  - [ ] b\n  - [x] a\n")
        #expect(try Self.after(twice, Self.edit(.remove(ChecklistRef("a", index: 0, count: 2)))) == "- Acceptance criteria:\n  - [ ] b\n  - [ ] a\n")
        // Not guessed at when their number is another one.
        for ref in [ChecklistRef("a"), ChecklistRef("a", index: 2, count: 3), ChecklistRef("b", index: 1, count: 2), ChecklistRef("c")] {
            #expect(throws: BacklogRuleError.noSuchCriterion("B-001", ref.text)) { try Self.after(twice, Self.edit(.tick(ref, true))) }
        }
    }

    @Test func theSwitchOffRefusesEveryWay() throws {
        let line = ChecklistRef("both builds pass")
        for lines in ["", Self.both, "- Definition of Done: text\n"] {
            for version in ["", Self.v1] {
                let text = Self.file(lines, version: version)
                var session = EditSession(base: BacklogDocument(parsing: text), sha: "a")
                var ways = [ChecklistChange.tick(line, true), .tick(line, false), .add(ChecklistLine("a")), .reword(line, to: "a"), .remove(line)]
                    .map { Self.edit($0, .done) }
                for key in ["Acceptance criteria", "Definition of Done", " Definition of Done "] {
                    ways += ["", "a", nil].map { .setField(id: "B-001", key: key, value: $0) }
                }
                for op in ways {
                    #expect(throws: BacklogRuleError.newFormatOff, "\(op)") { try session.perform(op) }
                    #expect(throws: BacklogRuleError.newFormatOff, "\(op)") { try session.perform(session.current.upgradingIfNeeded([op])) }
                }
                #expect(session.current.text == text && !session.hasChanges)
            }
        }
        #expect(throws: BacklogRuleError.useChecklist("B-001")) {
            try Self.doc(Self.both).applying(.setField(id: "B-001", key: "Acceptance criteria", value: nil), format: Self.on)
        }
    }

    @Test func closedAndLockedItemsRefuse() {
        let line = ChecklistRef("both builds pass")
        let changes = [ChecklistChange.tick(line, true), .add(ChecklistLine("a")), .reword(line, to: "a"), .remove(line)]
        let locked = Self.doc("- Sprint: x\n" + Self.both, in: .doing)
        for change in changes {
            #expect(throws: BacklogRuleError.itemClosed("B-003")) { try Self.doc(Self.both).applying(Self.edit(change, .done, of: "B-003"), format: Self.on) }
            #expect(throws: BacklogRuleError.inSprint("B-001")) { try locked.applying(Self.edit(change, .done), format: Self.on) }
            #expect(throws: BacklogRuleError.noSuchItem("B-050")) { try locked.applying(Self.edit(change, .done, of: "B-050"), format: Self.on) }
        }
    }

    @Test func aFileWithoutAVersionIsUpgradedInTheSameStep() throws {
        let old = Self.doc(Self.both, version: ""), tick = Self.edit(.tick(ChecklistRef("both builds pass"), true), .done)
        #expect(throws: BacklogRuleError.needsFormatVersion) { try old.applying(tick, format: Self.on) }
        #expect(old.upgradingIfNeeded([tick]) == [.upgradeFormat, tick])
        var session = EditSession(base: old, sha: "a", format: Self.on)
        try session.perform(old.upgradingIfNeeded([tick]))
        #expect(session.current.formatVersion == .known && session.current.item("B-001")!.checklist(.done) == [ChecklistLine("both builds pass", checked: true)])
        let remove = [Self.edit(.remove(ChecklistRef("both builds pass")), .done)]
        #expect(old.upgradingIfNeeded(remove) == remove)
    }

    // MARK: Replay

    @Test func aTickAndSomeoneElsesChangeToAnotherLineMerge() throws {
        var session = EditSession(base: Self.doc(Self.both), sha: "a", format: Self.on)
        try session.perform(Self.edit(.tick(ChecklistRef("`npm test` passes"), true)))
        let theirs = Self.both.replacingOccurrences(of: "  - [x] deleting", with: "  - [ ] new first line\n  - [ ] deleting")
        let remote = Self.doc(theirs)
        #expect(session.conflicts(with: remote) == ["B-001"])
        #expect(session.rebase(onto: remote, sha: "b", keepTheirs: []).isEmpty)
        #expect(session.current.item("B-001")!.checklist(.acceptance).map(\.checked) == [false, false, true])
        #expect(session.current.item("B-002") == remote.item("B-002"))
    }

    @Test func aTickOnALineThatIsGoneIsSkippedAndReported() throws {
        let line = "`npm test` passes"
        for theirs in [Self.both.replacingOccurrences(of: "  - [ ] \(line)\n", with: ""), Self.both.replacingOccurrences(of: line, with: "`bun test` passes"),
                       Self.both.replacingOccurrences(of: "  - [ ] \(line)\n", with: "  - [ ] \(line)\n  - [ ] \(line)\n"), Self.dod] {
            var session = EditSession(base: Self.doc(Self.both), sha: "a", format: Self.on)
            try session.perform([Self.edit(.tick(ChecklistRef(line), true)), .setPriority(id: "B-001", priority: .p1)])
            let skipped = session.rebaseReportingErrors(onto: Self.doc(theirs), sha: "b", keepTheirs: [])
            #expect(skipped.map { $0.error as? BacklogRuleError } == [.noSuchCriterion("B-001", line)])
            #expect(session.current.text == Self.file(theirs).replacingOccurrences(of: "First  `P2`", with: "First  `P1`"))
        }
    }

    // MARK: The form

    static func ops(_ lines: String, now: String? = nil, in kind: SectionKind = .ready, _ change: (inout ItemEdit) -> Void) throws -> [BacklogOp] {
        var form = ItemEdit(doc(lines, in: kind).item("B-001")!)
        change(&form)
        return try form.ops(for: doc(now ?? lines, in: kind).item("B-001")!, in: kind, date: day)
    }

    /// The lists the form's edits give, through a real session.
    static func applied(_ lines: String, in kind: SectionKind = .ready, _ change: (inout ItemEdit) -> Void) throws -> String {
        var session = EditSession(base: doc(lines, in: kind), sha: "a", format: on)
        try session.perform(ops(lines, in: kind, change))
        return session.current.item("B-001")!.body.dropFirst().dropLast().map { $0 + "\n" }.joined()
    }

    @Test func theFormSendsOnlyWhatChanged() throws {
        #expect(try Self.ops(Self.both) { _ in }.isEmpty)
        #expect(try Self.ops(Self.both) { $0.acceptance.add(); $0.acceptance.lines[0].text += " \n" }.isEmpty)
        #expect(try Self.ops(Self.both) { $0.definitionOfDone.lines[0].checked = true } == [Self.edit(.tick(ChecklistRef("both builds pass"), true), .done)])
        #expect(try Self.applied(Self.both) {
            $0.acceptance.lines[1].checked = true
            $0.acceptance.lines[1].text = "all\npasses"
            $0.acceptance.add()
            $0.acceptance.lines[2].text = "new"
            $0.acceptance.lines[2].checked = true
            $0.acceptance.lines.remove(at: 0)
            $0.definitionOfDone.lines = []
        } == "- Acceptance criteria:\n  - [x] all passes\n  - [x] new\n")
    }

    @Test func theFormTellsEqualLinesApart() throws {
        let twice = "- Acceptance criteria:\n  - [ ] a\n  - [ ] b\n  - [ ] a\n"
        #expect(try Self.applied(twice) { $0.acceptance.lines[2].checked = true } == "- Acceptance criteria:\n  - [ ] a\n  - [ ] b\n  - [x] a\n")
        #expect(try Self.applied(twice) { $0.acceptance.lines[1].text = "a"; $0.acceptance.lines[2].checked = true; $0.acceptance.lines.remove(at: 0) }
            == "- Acceptance criteria:\n  - [ ] a\n  - [x] a\n")
        #expect(try Self.applied(twice) { $0.acceptance.lines[0].text = "b"; $0.acceptance.lines[1].text = "a"; $0.acceptance.lines[1].checked = true }
            == "- Acceptance criteria:\n  - [ ] b\n  - [x] a\n  - [ ] a\n")
    }

    @Test func aChangeMadeElsewhereMeanwhileIsNotSentAgain() throws {
        let one = "- Acceptance criteria:\n  - [ ] a\n  - [ ] b\n"
        func ops(_ now: String, _ change: (inout ItemEdit) -> Void) throws -> [BacklogOp] { try Self.ops(one, now: "- Acceptance criteria:\n" + now, change) }
        #expect(try ops("  - [x] a\n  - [ ] b\n") { $0.acceptance.lines[0].checked = true }.isEmpty)
        #expect(try ops("  - [ ] c\n  - [ ] b\n") { $0.acceptance.lines[0].text = "c" }.isEmpty)
        #expect(try ops("  - [ ] b\n") { $0.acceptance.lines.remove(at: 0) }.isEmpty)
        // A line that is gone is still asked for, so that it is refused aloud.
        #expect(try ops("  - [ ] b\n") { $0.acceptance.lines[0].checked = true } == [Self.edit(.tick(ChecklistRef("a"), true))])
    }

    @Test func doneWhenAndAcceptanceCriteriaCanTakeOverFromEachOther() throws {
        let one = "- Acceptance criteria:\n  - [ ] a\n"
        for kind in [SectionKind.ready, .doing] {
            #expect(try Self.applied("- Done when: x\n", in: kind) { $0.doneWhen = ""; $0.acceptance.add(); $0.acceptance.lines[0].text = "a" } == one)
            #expect(try Self.applied(one, in: kind) { $0.doneWhen = "x"; $0.acceptance.lines = [] } == "- Done when: x\n")
            #expect(try Self.applied(one, in: kind) { $0.acceptance.add(); $0.acceptance.lines[1].text = "b"; $0.acceptance.lines.remove(at: 0) } == "- Acceptance criteria:\n  - [ ] b\n")
            #expect(throws: BacklogRuleError.needsDoneWhen("B-001")) { try Self.ops("- Done when: x\n" + one, in: kind) { $0.doneWhen = ""; $0.acceptance.lines = [] } }
            #expect(throws: BacklogRuleError.needsDoneWhen("B-001")) { try Self.applied(one, in: kind) { $0.acceptance.lines = [] } }
        }
        // Text below the line must not end up below the one above it.
        #expect(try Self.applied(one + "- Done when: x\n  - [ ] more\n") { $0.doneWhen = "" } == one + "- Done when: (not yet defined)\n  - [ ] more\n")
        #expect(try Self.applied("- Done when: x\n", in: .open) { $0.doneWhen = "" } == "- Done when: (not yet defined)\n")
    }

    /// Chosen in the sheet, an action takes the ticks along, and a criterion typed there is enough for Ready.
    @Test func aStatusActionTakesTheListsAlong() throws {
        let start = Self.doc("", in: .open, version: "")
        var form = ItemEdit(start.item("B-001")!)
        form.acceptance.add()
        form.acceptance.lines[0].text = "a"
        var session = EditSession(base: start, sha: "a", format: Self.on)
        try session.perform(start.upgradingIfNeeded(start.ops(.move(to: .ready), on: "B-001", draft: form, date: Self.day, format: Self.on)))
        #expect(session.current.sectionKind(of: "B-001") == .ready && session.current.formatVersion == .known)

        form = ItemEdit(session.current.item("B-001")!)
        form.acceptance.lines[0].checked = true
        try session.perform(session.current.ops(.done(evidence: "seen", commit: nil), on: "B-001", draft: form, date: Self.day, format: Self.on))
        #expect(session.current.sectionKind(of: "B-001") == .done && session.current.item("B-001")!.checklist(.acceptance) == [ChecklistLine("a", checked: true)])

        // An answer in the same form goes to Ready, since the item now has criteria.
        var blocked = ItemEdit(start.item("B-002")!)
        blocked.answer = "that one"
        blocked.acceptance.add()
        blocked.acceptance.lines[0].text = "a"
        let ops = try start.ops(.drop(reason: "no"), on: "B-002", draft: blocked, date: Self.day, format: Self.on)
        #expect(ops.contains(.answer(id: "B-002", text: "that one", date: Self.day, to: .ready)))
    }
}
