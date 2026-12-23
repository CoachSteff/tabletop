import Foundation
import Testing
@testable import TabletopKit

/// Task files in the Backlog.md format by MrLesk, read as upstream reads them (B-099).
/// The fixtures and where their expected values come from: Fixtures/backlog-md/README.md.
@Suite struct UpstreamTaskTests {
    static let fixtures = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "Fixtures/backlog-md")
    static let repo = fixtures.appending(path: "repo")

    /// The fields of upstream's JSON that Tabletop shows.
    struct Expected: Decodable {
        struct Task: Decodable, Equatable {
            struct Item: Decodable, Equatable { var index: Int; var text: String; var checked: Bool }
            var id, title, status: String
            var dependencies: [String]
            var acceptanceCriteria, definitionOfDone: [Item]
        }
        var task: Task?
        var unreadable: Bool?
    }

    static func json(_ task: UpstreamTask) -> Expected.Task {
        func items(_ list: [UpstreamChecklistItem]) -> [Expected.Task.Item] { list.map { .init(index: $0.index, text: $0.text, checked: $0.checked) } }
        return .init(id: task.id, title: task.title, status: task.status, dependencies: task.dependencies,
                     acceptanceCriteria: items(task.acceptanceCriteria), definitionOfDone: items(task.definitionOfDone))
    }

    @Test func everyFixtureMatchesUpstreamsJSON() throws {
        let tasks = Self.repo.appending(path: "backlog/tasks")
        let names = try FileManager.default.contentsOfDirectory(atPath: tasks.path).filter { $0.hasPrefix("back-") }
        #expect(names.count == 7)
        for name in names {
            let expected = try JSONDecoder().decode(Expected.self, from: Data(contentsOf: Self.fixtures.appending(path: "expected/\(name.dropLast(3)).json")))
            let task = UpstreamTask(file: try String(contentsOf: tasks.appending(path: name), encoding: .utf8))
            #expect((expected.unreadable == true) == (expected.task == nil), "\(name)")
            #expect(task.map(Self.json) == expected.task, "\(name)")
        }
    }

    func task(_ header: String, _ body: String = "") -> UpstreamTask? { UpstreamTask(file: "---\nid: TASK-1\n\(header)\n---\n\(body)") }

    // MARK: Frontmatter

    @Test(arguments: [
        ("Plain: no".replacingOccurrences(of: ":", with: " -"), "Plain - no"), ("C# and a:b", "C# and a:b"), ("one\n  two\n\n  three", "one two\nthree"),
        ("'a''b'", "a'b"), (#""tab\there \x41 \ud83d\ude00""#, "tab\there A 😀"), ("\"two\n  lines\"", "two lines"), (#""joined\"# + "\n  up\"", "joinedup"),
        (">-\n  folded\n  text\n\n  next\n    deeper\n  back", "folded text\nnext\n  deeper\nback"), (">\n  folded\n  text", "folded text\n"),
        ("|-\n  kept\n  apart", "kept\napart"), ("|+\n  kept\n\n", "kept\n\n"), ("|2-\n   one space", " one space"),
        // What js-yaml makes of plain values, and JavaScript's String() of that.
        ("404", "404"), ("1.50", "1.5"), ("007", "7"), ("true", "true"), ("false", ""), ("null", ""), ("~", ""), ("0", ""), ("", ""),
        ("'0'", "0"), ("2026-12-15", "2026-12-15"), ("1.2.3", "1.2.3"), ("[a, b]", "a,b"),
        ("-dash", "-dash"), ("\u{1F1E7}\u{1F1EA} flag", "\u{1F1E7}\u{1F1EA} flag"),
    ])
    func titles(_ yaml: String, _ title: String) { #expect(task("title: \(yaml)")?.title == title) }

    @Test(arguments: ["title: a: b", "title: [unclosed", "title: \"unclosed", "title: 'a' b", "title: @name", "title: `code`", "title: *alias", "title: &a b",
                      "title: !!str 1", "title: %x", "title: - a", "title: x\ntitle: y", "title: x\n\tstatus: y", "title: x\n status: y", "just text",
                      "title: \"\\q\"", "labels: [a, , b]", "labels: {a: 1", "labels:\n  - @name", "labels:\n  - a\n b: c", "- a"])
    func whatTheParserRefusesIsUnreadable(_ header: String) { #expect(task(header) == nil) }

    @Test(arguments: ["[]", "", "null", "TASK-2"])
    func noListOfDependencies(_ yaml: String) { #expect(task("dependencies: \(yaml)")?.dependencies == []) }

    @Test(arguments: ["[TASK-2, 5.1, 'a, b', null]", "\n- TASK-2\n- 5.1\n- \"a, b\"\n-", "\n  - TASK-2 # c\n\n  - 5.1\n  - 'a, b'\n  - ~", "[\n  TASK-2,\n  5.1, # c\n  'a, b',\n  null,\n]"])
    func dependenciesAsWritten(_ yaml: String) {
        #expect(task("dependencies: \(yaml)\nstatus: Done").map { $0.dependencies + [$0.status] } == ["TASK-2", "5.1", "a, b", "null", "Done"])
    }

    @Test(arguments: ["{a: b}", "\n  a: b", "[[TASK-1]]", "[a: b]", "\n  - - TASK-1", "\n  - a: b\n    c: d"])
    func nestedDependenciesAreRefused(_ yaml: String) { #expect(task("dependencies: \(yaml)") == nil) }

    @Test func otherFieldsMayHoldAnything() {
        let header = """
        assignee: @a: b
        reporter: [@x, "y"] # c
        "quoted key": 1
        labels: {a: [1, {b: c}], 'd': "e", f}
        history:
        - at: 1
          checked: {ac: [1]}

          deeper:
              - x
              -
                y: z
        - - nested
          - list
        # a comment
        status: Done
        """
        #expect(task(header)?.status == "Done")
    }

    @Test(arguments: [("TASK-1", "TASK-1"), ("task-007", "TASK-007"), ("Jira-5.01", "JIRA-5.01"), ("12", "TASK-12"), ("'012'", "TASK-012"), ("task-1a", "TASK-1A"), ("5.10", "TASK-5.1")])
    func ids(_ written: String, _ shown: String) { #expect(UpstreamTask(file: "---\nid: \(written)\n---\n")?.id == shown) }

    @Test func theHeaderAsUpstreamFindsIt() {
        // A byte-order mark, Windows line ends, a label and a header that never ends (src/markdown/frontmatter.ts:1-15).
        #expect(UpstreamTask(file: "\u{FEFF}---\r\nid: TASK-1\r\ntitle: >-\r\n  a\r\n  b\r\n---\r\n## Acceptance Criteria\r\n- [x] One\r\n").map(Self.json)
            == .init(id: "TASK-1", title: "a b", status: "", dependencies: [], acceptanceCriteria: [.init(index: 1, text: "One", checked: true)], definitionOfDone: []))
        #expect(UpstreamTask(file: "--- YAML\nid: TASK-1\n---\n")?.id == "TASK-1")
        #expect(UpstreamTask(file: "---\nid: TASK-1")?.id == "TASK-1")
        for none in ["", "id: TASK-1\n", "---- \nid: TASK-1\n---\n", "--- json\nid: TASK-1\n---\n", "---\n---\nid: TASK-1\n", "---\ntitle: no ID\n---\n", "\n---\nid: TASK-1\n---\n"] {
            #expect(UpstreamTask(file: none) == nil, "\(none)")
        }
    }

    // MARK: Checklists

    func criteria(_ body: String) -> [String]? {
        task("status: x", body)?.acceptanceCriteria.map { "\($0.index)\($0.checked ? "x" : "-")\($0.text)" }
    }

    @Test func markersDecideWhichItemsCount() {
        let marked = "## Acceptance Criteria\n<!-- AC:BEGIN -->\n- [ ] #1 A\n<!-- AC:END -->\n"
        #expect(criteria(marked) == ["1-A"])
        // Items outside the markers do not count when there are any inside; two marked lists are one.
        #expect(criteria(marked + "- [ ] outside\n\n## Acceptance Criteria\n- [ ] older\n") == ["1-A"])
        #expect(criteria(marked + "\n" + marked.replacingOccurrences(of: "[ ] #1 A", with: "[x] #1 B")) == ["1-A", "2xB"])
        // Repeated or unpaired markers.
        #expect(criteria(marked + "<!-- AC:END -->\n") == [])
        #expect(criteria("## Acceptance Criteria\n<!-- AC:BEGIN -->\n<!-- AC:BEGIN -->\n- [ ] A\n<!-- AC:END -->\n") == [])
        // A mention in a line of text is no marker, and a pair without the heading hides nothing.
        #expect(criteria("Write <!-- AC:BEGIN --> first.\n\n" + marked) == ["1-A"])
        #expect(criteria("<!-- AC:BEGIN -->\n- [ ] stray\n<!-- AC:END -->\n\n## Acceptance Criteria\n- [ ] older\n") == ["1-older"])
        // Trailing spaces stay, an item inside another section's markers does not count.
        #expect(criteria("## ACCEPTANCE CRITERIA  \n\n- [x] A  \n-  [ ] no\n - [ ] no\n<!-- COMMENTS:BEGIN -->\n- [ ] no\n<!-- COMMENTS:END -->\n- [ ] B\n") == ["1xA  ", "2-B"])
        #expect(criteria("## Acceptance Criteria (Optional)\n- [ ] no\n") == [])
    }

    @Test func bothListsStayApart() {
        let task = task("status: x", "## Definition of Done\n- [x] D\n\n## Acceptance Criteria\n- [ ] A\n")
        #expect(task?.definitionOfDone.map(\.text) == ["D"] && task?.acceptanceCriteria.map(\.text) == ["A"])
    }

    // MARK: Description

    @Test func theDescription() {
        func description(_ body: String) -> String? { task("status: x", body)?.description }
        #expect(description("## Description\n\n<!-- SECTION:DESCRIPTION:BEGIN -->\nA\n\n## Notes\nB\n<!-- SECTION:DESCRIPTION:END -->\n\nC") == "A\n\n## Notes\nB")
        #expect(description("## description\nA\n\n## Own heading\nB\n\n## Notes\nC") == "A\n\n## Own heading\nB")
        #expect(description("## Description\n\n## Acceptance Criteria\n- [ ] A\n") == nil)
        #expect(description("No heading") == nil)
        // Markers inside the same markers belong to the text; a heading inside another section does not count.
        #expect(description("## Description\n<!-- SECTION:DESCRIPTION:BEGIN -->\nA\n<!-- SECTION:DESCRIPTION:BEGIN -->\nB\n<!-- SECTION:DESCRIPTION:END -->\nC\n<!-- SECTION:DESCRIPTION:END -->\n")?.hasSuffix("C") == true)
        #expect(description("## Implementation Plan\n<!-- SECTION:PLAN:BEGIN -->\n## Description\nplan\n<!-- SECTION:PLAN:END -->\n\n## Description\n<!-- SECTION:DESCRIPTION:BEGIN -->\nreal\n<!-- SECTION:DESCRIPTION:END -->\n") == "real")
        #expect(description("## Description\nA\n\n## Questions & answers\n\n<!-- SECTION:QUESTIONS:BEGIN -->\n### Q1\n<!-- SECTION:QUESTIONS:END -->\n") == "A")
    }

    @Test func noCommentsInTheDescriptionShown() throws {
        let file = try String(contentsOf: Self.repo.appending(path: "backlog/tasks/back-001 - Zero-padded.md"), encoding: .utf8)
        #expect(UpstreamTask(file: file)?.plainDescription == "First paragraph.\n\nSecond paragraph, with `<!-- AC:BEGIN -->` quoted.")
        #expect(task("status: x", "## Description\n<!-- only\na note -->\n")?.plainDescription == nil)
    }

    // MARK: Sections of the board

    @Test func statusesInTheConfigsOrderThenTheOthers() {
        let board = UpstreamBoard(directory: "backlog", statuses: ["To Do", "Needs review", "Done"])
        let rows = ["done ", "Parked", "", "TO DO", "review", "Parked", "Done"].enumerated().map { i, status in
            UpstreamSection.Row(file: UpstreamTaskFile(path: "\(i)"), task: UpstreamTask(file: "---\nid: \(i + 1)\nstatus: '\(status)'\n---\n")!)
        }
        let sections = board.sections(rows)
        #expect(sections.map(\.status) == ["To Do", "Needs review", "Done", "Parked", "review", ""])
        #expect(sections.map { $0.rows.map(\.id) } == [["3"], [], ["0", "6"], ["1", "5"], ["4"], ["2"]])
        #expect(sections.map(\.isFinished) == [false, false, true, false, false, false])
        // The status itself stays as written.
        #expect(sections[2].rows[0].task.status == "done ")
        // Two spellings of one status in the config: upstream takes the last.
        #expect(UpstreamBoard(directory: "b", statuses: ["Done", "done"]).sections([rows[6]]).map(\.rows.count) == [0, 1])
    }
}
