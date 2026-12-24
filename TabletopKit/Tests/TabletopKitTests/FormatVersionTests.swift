import Foundation
import Testing
@testable import TabletopKit

/// `format_version` in the frontmatter: read, respected, and written only with the switch on (B-120).
@Suite struct FormatVersionTests {
    static let on = BacklogFormat(writesNewFormat: true)
    static let day = "2026-12-22"
    static let repo = RepoRef(owner: "steff", name: "demo")

    static func file(_ versionLines: [String]) -> String {
        (["---", "title: Backlog — demo", "next_id: 4"] + versionLines + ["last_groomed: 2026-12-01", "---", ""]).joined(separator: "\n") + """

        ## Doing

        ## Ready

        ### B-001 First  `P2`
        - Done when: it works

        ## Open

        ### B-002 Second  `P3`
        - Checked: 2026-12-01

        ## Blocked

        ### B-003 Third  `P3`
        - Done when: it is answered
        - Waiting on: Steff, which one?

        ## Done

        ## Dropped

        """
    }

    static let known = [["format_version: 1"], ["format_version: \"1\""], ["format_version: '1'  # quoted"], ["\"format_version\": 1"],
                        ["format_version: 1", "format_version: 1"]]
    static let unknown = [["format_version: 2"], ["format_version: 10"], ["format_version: 0"], ["format_version:"], ["format_version: \"\""],
                          ["format_version: next"], ["format_version: 1.1"], ["format_version: -1"], ["format_version: 1", "format_version: 2"],
                          ["format_version: 2", "format_version: 1"], ["format_version : 2"], ["\"format_version\": 2"],
                          ["format_version:", "  - 1"], ["format_version: 2 # 1"]]

    /// One of every edit, all of them fine on a file with version 1.
    static let everyOp: [BacklogOp] = [
        .add(id: "B-004", title: "New", priority: .p2, doneWhen: nil, notes: nil, source: "app", date: day),
        .editTitle(id: "B-001", title: "Renamed"), .setPriority(id: "B-001", priority: .p1),
        .setField(id: "B-001", key: "Notes", value: "x"), .setField(id: "B-001", key: "Sprint", value: "x"),
        .move(id: "B-001", to: .doing, index: nil, date: day), .reorder(id: "B-001", index: 0),
        .markDone(id: "B-001", evidence: "seen", commit: nil, date: day), .drop(id: "B-001", reason: "no", date: day),
        .stampChecked(id: "B-002", date: day), .setDependencies(id: "B-001", ids: ["B-002"]),
        .editChecklist(id: "B-001", list: .acceptance, change: .add(ChecklistLine("New"))), .answer(id: "B-003", text: "that one", date: day),
        .createFile(project: "demo", date: day), .setAutopilot([AutopilotChange(field: .mode, value: .string("auto"))]), .upgradeFormat,
    ]

    // MARK: Reading and ordinary edits

    @Test(arguments: [[]] + known)
    func aKnownOrMissingVersionReadsAndKeepsItsLines(_ lines: [String]) throws {
        let text = Self.file(lines)
        guard case .readable(let doc) = NativeBacklog(RemoteFile(text: text, revision: "r")) else { Issue.record("not readable"); return }
        #expect(doc.formatVersion == (lines.isEmpty ? .none : .known) && doc.text == text)
        for format in [BacklogFormat(), Self.on] {
            for op in Self.everyOp where op != .createFile(project: "demo", date: Self.day) && op != .upgradeFormat && !op.needsFormatVersion {
                let after = try doc.applying(op, format: format)
                #expect(after.frontmatter?.filter { $0.contains("format_version") } == lines, "\(op)")
            }
            let edited = try doc.applying(.setPriority(id: "B-001", priority: .p1), format: format)
            #expect(edited.text == text.replacingOccurrences(of: "First  `P2`", with: "First  `P1`"))
        }
    }

    @Test func theKeyCountsOnlyAtTheTopOfTheFrontmatter() {
        #expect(BacklogDocument(parsing: "---\nautopilot:\n  format_version: 2\nmy_format_version: 2\n# format_version: 2\n---\nformat_version: 2\n").formatVersion == .none)
        #expect(BacklogDocument(parsing: "").formatVersion == .none)
        #expect(BacklogDocument(parsing: "---\r\nformat_version: 2\r\n---\r\n").formatVersion == .unknown)
    }

    // MARK: Writing

    @Test func theSwitchIsOffUnlessAsked() {
        #expect(!BacklogFormat().writesNewFormat)
        #expect(!EditSession(base: BacklogDocument(parsing: ""), sha: nil).format.writesNewFormat)
    }

    static func newFile(_ version: String) -> String {
        "---\ntitle: Backlog — demo\nproject: demo\nnext_id: 1\nlast_groomed: 2026-12-22\n\(version)---\n\n"
            + "## Doing\n\n## Ready\n\n## Open\n\n## Blocked\n\n## Done\n\n## Dropped\n"
    }

    static func keptText(_ version: String) -> String {
        "---\ntitle: Backlog — demo\nproject: demo\nnext_id: 1\nlast_groomed: 2026-12-22\n\(version)---\n\n"
            + "Notes about B-002.\n\n## Doing\n\n## Ready\n\n## Open\n\n## Blocked\n\n## Done\n\n## Dropped\n"
    }

    @Test func aNewFileGetsTheVersionOnlyWithTheSwitchOn() throws {
        for (format, version) in [(BacklogFormat(), ""), (Self.on, "format_version: 1\n")] {
            var session = EditSession(base: BacklogDocument(parsing: ""), sha: nil, format: format)
            try session.perform(.createFile(project: "demo", date: Self.day))
            #expect(session.current.text == Self.newFile(version))
            let kept = try UnreadableBacklog(text: "Notes about B-002.\n", revision: "r").keepingText(project: "demo", date: Self.day, format: format)
            #expect(kept.text == Self.keptText(version))
        }
        // Without naming a format at all, as every caller did before.
        #expect(try BacklogDocument(parsing: "").applying(.createFile(project: "demo", date: Self.day)).text == Self.newFile(""))
        #expect(try UnreadableBacklog(text: "Notes about B-002.\n", revision: "r").keepingText(project: "demo", date: Self.day).text == Self.keptText(""))
    }

    @Test func upgradingAddsTheKeyOnlyWithTheSwitchOn() throws {
        let text = Self.file([]), doc = BacklogDocument(parsing: text)
        #expect(throws: BacklogRuleError.newFormatOff) { try doc.applying(.upgradeFormat) }
        #expect(throws: BacklogRuleError.newFormatOff) { try BacklogDocument(parsing: Self.file(["format_version: 1"])).applying(.upgradeFormat) }
        var off = EditSession(base: doc, sha: "a")
        #expect(throws: BacklogRuleError.newFormatOff) { try off.perform([.setPriority(id: "B-001", priority: .p1), .upgradeFormat]) }
        #expect(off.current.text == text && !off.hasChanges)

        let upgraded = text.replacingOccurrences(of: "last_groomed: 2026-12-01\n", with: "last_groomed: 2026-12-01\nformat_version: 1\n")
        #expect(try doc.applying(.upgradeFormat, format: Self.on).text == upgraded)
        #expect(try BacklogDocument(parsing: upgraded).applying(.upgradeFormat, format: Self.on).text == upgraded)
        #expect(try BacklogDocument(parsing: "## Ready\n").applying(.upgradeFormat, format: Self.on).text == "---\nformat_version: 1\n---\n## Ready\n")
    }

    @Test func undoSaveAndRebaseKeepTheSwitch() throws {
        var session = EditSession(base: BacklogDocument(parsing: Self.file([])), sha: "a", format: Self.on)
        try session.perform([.upgradeFormat, .setPriority(id: "B-001", priority: .p1)])
        #expect(session.commitMessage == "backlog: B-001 P1")
        session.undo()
        #expect(session.current.formatVersion == .none && !session.hasChanges)
        try session.perform([.upgradeFormat, .setDependencies(id: "B-001", ids: ["B-002"])])
        // Upgraded elsewhere meanwhile: the file keeps the one line it has.
        #expect(session.rebase(onto: BacklogDocument(parsing: Self.file(["format_version: 1"])), sha: "b", keepTheirs: []).isEmpty)
        let merged = Self.file(["format_version: 1"]).replacingOccurrences(of: "it works\n", with: "it works\n- Depends on: B-002\n")
        #expect(session.current.text == merged)
        session.startSave()
        try session.perform(.setDependencies(id: "B-002", ids: ["B-001"]))
        session.saved(sha: "c")
        #expect(session.current.formatVersion == .known && session.hasChanges)
    }

    // MARK: An upgrade nothing needs any more (B-125)

    static let needing = BacklogOp.setDependencies(id: "B-001", ids: ["B-002"])
    static let alsoNeeding = BacklogOp.editChecklist(id: "B-002", list: .acceptance, change: .add(ChecklistLine("New")))
    static let other = BacklogOp.setPriority(id: "B-002", priority: .p1)

    /// A session on `text`, with each edit made the way the app makes it.
    static func session(_ text: String, _ edits: [BacklogOp]) throws -> EditSession {
        var session = EditSession(base: BacklogDocument(parsing: text), sha: "a", format: on)
        for edit in edits { try session.perform(session.current.upgradingIfNeeded([edit])) }
        return session
    }

    @Test(arguments: [needing, alsoNeeding])
    func undoingTheOnlyEditThatNeededTheUpgradeLeavesNothing(_ edit: BacklogOp) throws {
        let text = Self.file([])
        var session = try Self.session(text, [edit])
        #expect(session.ops == [.upgradeFormat, edit])
        session.undo()
        #expect(session.ops.isEmpty && !session.hasChanges && session.current.text == text)
    }

    @Test func losingThatEditToAConflictDropsTheUpgrade() throws {
        let text = Self.file([])
        let theirs = text.replacingOccurrences(of: "First", with: "Theirs")
        let locked = text.replacingOccurrences(of: "## Doing\n", with: "## Doing\n\n### B-001 First  `P2`\n- Done when: it works\n- Sprint: lead\n")
            .replacingOccurrences(of: "## Ready\n\n### B-001 First  `P2`\n- Done when: it works\n", with: "## Ready\n")
        for (remote, keepTheirs, skipped) in [(theirs, Set(["B-001"]), [BacklogOp]()), (locked, [], [Self.needing])] {
            var session = try Self.session(text, [Self.needing])
            let report = session.rebaseReportingErrors(onto: BacklogDocument(parsing: remote), sha: "b", keepTheirs: keepTheirs)
            #expect(report.map(\.op) == skipped)
            #expect(!session.hasChanges && session.current.text == remote)
        }
        // An edit that does not need it stays, alone.
        var session = try Self.session(text, [Self.needing, Self.other])
        #expect(session.rebase(onto: BacklogDocument(parsing: theirs), sha: "b", keepTheirs: ["B-001"]).isEmpty)
        #expect(session.ops == [Self.other])
        #expect(session.current.text == theirs.replacingOccurrences(of: "Second  `P3`", with: "Second  `P1`"))
    }

    @Test func theUpgradeStaysUntilNothingNeedsIt() throws {
        let text = Self.file([])
        var session = try Self.session(text, [Self.other, Self.needing, Self.alsoNeeding])
        #expect(session.ops == [Self.other, .upgradeFormat, Self.needing, Self.alsoNeeding])
        session.undo()
        #expect(session.ops == [Self.other, .upgradeFormat, Self.needing] && session.current.formatVersion == .known)
        session.undo()
        #expect(session.ops == [Self.other])
        #expect(session.current.text == text.replacingOccurrences(of: "Second  `P3`", with: "Second  `P1`"))

        // Of two that need it, losing one to a conflict keeps the upgrade.
        var two = try Self.session(text, [Self.needing, Self.alsoNeeding])
        _ = two.rebase(onto: BacklogDocument(parsing: text), sha: "b", keepTheirs: ["B-001"])
        #expect(two.ops == [.upgradeFormat, Self.alsoNeeding] && two.current.formatVersion == .known)
    }

    @Test func aKeyTheFileAlreadyHasStays() throws {
        let text = Self.file(["format_version: 1"])
        var has = try Self.session(text, [Self.needing])
        has.undo()
        #expect(!has.hasChanges && has.current.text == text)

        var saved = try Self.session(Self.file([]), [Self.needing])
        saved.saved(sha: "b")
        let written = saved.current.text
        try saved.perform(saved.current.upgradingIfNeeded([Self.alsoNeeding]))
        saved.undo()
        #expect(!saved.hasChanges && saved.current.text == written && saved.current.formatVersion == .known)
    }

    /// An undo during a save may take two of the edits being written out: the one undone and its upgrade.
    @Test func anUndoWhileSavingDoesNotCostALaterEdit() throws {
        var session = try Self.session(Self.file([]), [Self.needing])
        session.startSave()
        session.undo()
        for edit in [Self.other, .setPriority(id: "B-001", priority: .p1), Self.alsoNeeding] {
            try session.perform(session.current.upgradingIfNeeded([edit]))
        }
        let shown = session.current.text
        session.saved(sha: "b")
        #expect(session.ops == [Self.other, .setPriority(id: "B-001", priority: .p1), .upgradeFormat, Self.alsoNeeding])
        #expect(session.current.text == shown)

        // Without a later edit that needs it, the version line goes out of the file with the edit it came for.
        var alone = try Self.session(Self.file([]), [Self.needing])
        alone.startSave()
        alone.undo()
        alone.saved(sha: "b")
        #expect(alone.base.formatVersion == .known && alone.current.text == Self.file([]) && alone.canSave)
        #expect(alone.commitMessage == "backlog: undo B-001 depends on")
    }

    // MARK: Counting and naming (B-168)

    @Test(arguments: [needing, alsoNeeding])
    func theUpgradeIsNotAnEditOfItsOwn(_ edit: BacklogOp) throws {
        var session = try Self.session(Self.file([]), [edit])
        #expect(session.ops == [.upgradeFormat, edit] && session.unsavedCount == 1)
        let message = "backlog: " + edit.summary
        #expect(session.commitMessage == message)
        session.startSave()
        #expect(session.unsavedCount == 1)
        session.undo()
        #expect(session.unsavedCount == 1)
        session.saved(sha: "b")
        #expect(session.unsavedCount == 1 && session.commitMessage == "backlog: undo " + edit.summary)
    }

    @Test func aMergeOntoAnUpgradedFileNamesNoUpgrade() throws {
        var session = try Self.session(Self.file([]), [Self.needing])
        #expect(session.rebase(onto: BacklogDocument(parsing: Self.file(["format_version: 1"])), sha: "b", keepTheirs: []).isEmpty)
        #expect(session.unsavedCount == 1 && session.commitMessage == "backlog: B-001 depends on")
    }

    /// The app never does this, but a save with nothing else in it still says what it writes.
    @Test func anUpgradeOnItsOwnIsStillNamed() throws {
        var session = EditSession(base: BacklogDocument(parsing: Self.file([])), sha: "a", format: Self.on)
        try session.perform(.upgradeFormat)
        #expect(session.unsavedCount == 1 && session.commitMessage == "backlog: format version 1")
    }

    // MARK: A version this app does not know

    @Test(arguments: unknown)
    func anUnknownVersionIsReadOnly(_ lines: [String]) async throws {
        let text = Self.file(lines), doc = BacklogDocument(parsing: text)
        #expect(doc.formatVersion == .unknown && doc.text == text)
        for format in [BacklogFormat(), Self.on] {
            for op in Self.everyOp { #expect(throws: BacklogRuleError.newerFormat, "\(op)") { try doc.applying(op, format: format) } }
        }

        let provider = MemoryProvider(files: ["BACKLOG.md": text])
        let opened = MemoryProvider.Log()
        let loaded = try await BacklogLoader(provider).load(Self.repo) { _, _ in opened.add("opened") }
        guard case .unreadable(let backlog, nil) = loaded else { Issue.record("\(loaded)"); return }
        #expect(backlog.reason == .newerFormat && backlog.text == text && opened.all.isEmpty)
        #expect(throws: BacklogRuleError.newerFormat) { try backlog.keepingText(project: "demo", date: Self.day, format: Self.on) }
        #expect(provider.log.writes.isEmpty)
    }

    @Test func aFileWithoutStructureKeepsItsOwnReason() {
        #expect(UnreadableBacklog(text: "Just notes.\nformat_version: 2\n", revision: "r").reason == .noStructure)
    }

    @Test func everyOpIsListed() throws {
        let doc = BacklogDocument(parsing: Self.file(["format_version: 1"]))
        for op in Self.everyOp where op != .createFile(project: "demo", date: Self.day) {
            #expect(throws: Never.self, "\(op)") { try doc.applying(op, format: Self.on) }
        }
        // A new case does not compile here until it is counted, and then has to join `everyOp`.
        let names = Set(Self.everyOp.map { op in
            switch op {
            case .add: 0
            case .editTitle: 1
            case .setPriority: 2
            case .setField: 3
            case .move: 4
            case .reorder: 5
            case .markDone: 6
            case .drop: 7
            case .stampChecked: 8
            case .answer: 9
            case .createFile: 10
            case .setAutopilot: 11
            case .upgradeFormat: 12
            case .setDependencies: 13
            case .editChecklist: 14
            }
        })
        #expect(names.count == 15)
    }

    // MARK: Real files

    @Test func everyFixtureAndOurOwnBacklogRoundTrip() throws {
        let tests = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let fixtures = try FileManager.default.contentsOfDirectory(at: tests.appendingPathComponent("Fixtures"), includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "md" }
        let own = tests.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("BACKLOG.md")
        #expect(fixtures.count >= 4)
        for url in fixtures + [own] {
            let data = try Data(contentsOf: url)
            guard case .readable(let doc) = NativeBacklog(RemoteFile(text: String(decoding: data, as: UTF8.self), revision: "r")) else {
                Issue.record("\(url.lastPathComponent) is not readable"); continue
            }
            #expect(doc.formatVersion == .none && Data(doc.text.utf8) == data, "\(url.lastPathComponent)")
        }
    }
}
