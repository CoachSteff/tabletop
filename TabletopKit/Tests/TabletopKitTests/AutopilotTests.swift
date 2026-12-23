import Foundation
import Testing
@testable import TabletopKit

@Suite struct AutopilotTests {
    /// The spec's complete example (backlog SKILL.md, "Autopilot"), with a body below it.
    static let complete = """
    ---
    title: Backlog — cs-workx-be
    project: cs-workx-be
    next_id: 14
    last_groomed: 2026-12-11
    autopilot:
      mode: auto
      runner: dev-runner
      trigger: daily 06:30
      checks: ["npm ci", "npm test", "npm run build"]
      merge: checks-pass
      deploy: "npm run deploy"
      live_version: "curl -fsS https://cs-workx.be/version.txt"
      deploy_check: "curl -fsS https://cs-workx.be/ | grep -q 'CS Workx'"
      rollback: "npm run deploy -- --version $AUTOPILOT_PREVIOUS_VERSION"
      budget_sprints_per_day: 2
      budget_hours: "06:00-20:00"
      model: default
      promote: steff
      paused: false
      paused_reason: ""
      paused_at: ""
      paused_by: ""
    ---

    ## Doing

    ## Ready
    ### B-001 Ship it  `P1`
    - Added: 2026-12-01 · source: Steff
    - Done when: it ships.

    ## Open

    """

    static let noBlock = """
    ---
    title: Backlog — plain
    project: plain
    next_id: 2
    last_groomed: 2026-12-11
    ---

    ## Ready
    ### B-001 Something  `P2`
    - Done when: done.

    """

    /// A block in the middle of the frontmatter, with comments, odd spacing and a short form.
    static let quirky = """
    ---
    title: Backlog — quirky
    autopilot:
      # set by Steff
      mode: auto   # on since December
      trigger: 'min-ready 2'
      checks: [swift test, "make lint"]
      paused:

    next_id: 5
    ---
    body

    """

    static func doc(_ frontmatter: [String]) -> BacklogDocument {
        BacklogDocument(parsing: (["---"] + frontmatter + ["---", "## Open", ""]).joined(separator: "\n"))
    }

    static func block(_ fields: String...) -> BacklogDocument {
        doc(["title: t", "autopilot:"] + fields.map { "  " + $0 })
    }

    static func problems(_ doc: BacklogDocument, global: GlobalAutopilotStatus = .missing) -> [AutopilotProblem] {
        if case .invalid(let p) = doc.autopilot(global: global) { return p }
        return []
    }

    static func settings(_ doc: BacklogDocument) throws -> AutopilotSettings {
        guard case .valid(let s, _) = doc.autopilot() else { throw AutopilotError.invalidBlock(problems(doc)) }
        return s
    }

    static let studio = try! SharedSettings(json: #"{"autopilot": {"dev_runner": "studio"}, "repos": []}"#).autopilot

    // MARK: Reading

    @Test func readsEveryFieldOfTheCompleteExample() throws {
        let s = try Self.settings(BacklogDocument(parsing: Self.complete))
        #expect(s.mode == .auto)
        #expect(s.runner == "dev-runner")
        #expect(s.trigger == "daily 06:30")
        #expect(s.parsedTrigger == .daily(hour: 6, minute: 30))
        #expect(s.checks == ["npm ci", "npm test", "npm run build"])
        #expect(s.merge == .checksPass)
        #expect(s.deploy == "npm run deploy")
        #expect(s.liveVersion == "curl -fsS https://cs-workx.be/version.txt")
        #expect(s.deployCheck == "curl -fsS https://cs-workx.be/ | grep -q 'CS Workx'")
        #expect(s.rollback == "npm run deploy -- --version $AUTOPILOT_PREVIOUS_VERSION")
        #expect(s.budgetSprintsPerDay == 2)
        #expect(s.budgetHours == "06:00-20:00")
        #expect(s.model == "default")
        #expect(s.promote == .steff)
        #expect(s.paused == false)
        #expect(s.pausedReason == "" && s.pausedAt == "" && s.pausedBy == "")
        #expect(AutopilotField.allCases.count == 17)
    }

    @Test func everyFieldLeftOutTakesItsDefault() throws {
        let s = try Self.settings(Self.block("mode: manual"))
        #expect(s == AutopilotSettings.defaults)
        let d = AutopilotSettings.defaults
        #expect(d.mode == .manual && d.runner == "dev-runner" && d.trigger == "on-ready" && d.checks.isEmpty)
        #expect(d.merge == .branchOnly && d.deploy.isEmpty && d.liveVersion.isEmpty && d.deployCheck.isEmpty && d.rollback.isEmpty)
        #expect(d.budgetSprintsPerDay == 1 && d.budgetHours == "08:00-20:00" && d.model == "default" && d.promote == .steff)
        #expect(!d.paused && d.pausedReason.isEmpty && d.pausedAt.isEmpty && d.pausedBy.isEmpty)
        // An empty string means "not set", for fields with a default as well.
        #expect(try Self.settings(Self.block(#"mode: """#, #"trigger: """#, "model: ''")) == d)
    }

    @Test func noBlockMeansManual() {
        let doc = BacklogDocument(parsing: Self.noBlock)
        #expect(doc.autopilot() == .none)
        #expect(!doc.autopilot().isAuto)
        #expect(BacklogDocument(parsing: "## Open\n").autopilot() == .none)
    }

    @Test func readsTheOtherFormsOfEachField() throws {
        let s = try Self.settings(BacklogDocument(parsing: Self.quirky))
        #expect(s.mode == .auto)
        #expect(s.parsedTrigger == .minReady(2))
        #expect(s.checks == ["swift test", "make lint"])
        #expect(s.paused == false)
        let all = try Self.settings(Self.block(
            "mode: auto", "runner: dev-runner", "trigger: on-ready", "checks: []", "merge: branch-only",
            "deploy: ./deploy.sh", "live_version: cat VERSION", "deploy_check: ''", "rollback: ./rollback.sh",
            "budget_sprints_per_day: 0", "budget_hours: 22:00-23:59", "model: claude-opus-5-5", "promote: groom",
            "paused: true", #"paused_reason: "commits not made by autopilot""#, #"paused_at: "2026-12-21T10:00:00+01:00""#,
            "paused_by: studio"))
        #expect(all.checks.isEmpty && all.deploy == "./deploy.sh" && all.liveVersion == "cat VERSION" && all.rollback == "./rollback.sh")
        #expect(all.budgetSprintsPerDay == 0 && all.budgetHours == "22:00-23:59" && all.model == "claude-opus-5-5")
        #expect(all.promote == .groom && all.paused && all.pausedReason == "commits not made by autopilot")
        #expect(all.pausedAt == "2026-12-21T10:00:00+01:00" && all.pausedBy == "studio")
        #expect(try Self.settings(Self.block("paused_at: '2026-12-21T09:00:00Z'")).pausedAt == "2026-12-21T09:00:00Z")
        #expect(try Self.settings(Self.block(#"deploy: "say \"hi\" \\ bye""#, "live_version: v", "rollback: r")).deploy == #"say "hi" \ bye"#)
    }

    // MARK: Invalid blocks

    @Test func unknownFieldIsInvalidNotSilentlyIgnored() {
        let doc = Self.block("mode: auto", "pasued: true")
        #expect(Self.problems(doc) == [AutopilotProblem(field: "pasued", kind: .unknownField)])
        #expect(!doc.autopilot().isAuto)
    }

    @Test func valuesOutsideTheirAllowedValuesAreInvalid() {
        let cases: [(String, String, String)] = [
            ("mode: always", "mode", "always"),
            ("merge: yolo", "merge", "yolo"),
            ("promote: anyone", "promote", "anyone"),
            ("trigger: hourly", "trigger", "hourly"),
            ("trigger: daily 6:30", "trigger", "daily 6:30"),
            ("trigger: daily 24:00", "trigger", "daily 24:00"),
            ("trigger: min-ready 0", "trigger", "min-ready 0"),
            ("budget_sprints_per_day: 25", "budget_sprints_per_day", "25"),
            ("budget_sprints_per_day: -1", "budget_sprints_per_day", "-1"),
            ("budget_hours: 8-20", "budget_hours", "8-20"),
            ("paused_at: yesterday", "paused_at", "yesterday"),
            ("paused_at: '2026-12-21T10:00:00'", "paused_at", "2026-12-21T10:00:00"),
        ]
        for (line, field, value) in cases {
            #expect(Self.problems(Self.block(line)) == [AutopilotProblem(field: field, kind: .notAllowed(value))], "\(line)")
        }
    }

    @Test func valuesOfTheWrongTypeAreInvalid() {
        let cases: [(String, String, AutopilotValueType)] = [
            (#"paused: "true""#, "paused", .boolean),
            ("paused: yes", "paused", .boolean),
            ("paused: 1", "paused", .boolean),
            (#"budget_sprints_per_day: "2""#, "budget_sprints_per_day", .integer),
            ("budget_sprints_per_day: 1.5", "budget_sprints_per_day", .integer),
            ("budget_sprints_per_day: two", "budget_sprints_per_day", .integer),
            ("checks: npm test", "checks", .list),
            ("checks: [npm test, 3]", "checks", .list),
            ("checks: [unclosed", "checks", .list),
            ("mode: true", "mode", .string),
            ("deploy: 42", "deploy", .string),
            ("model: [a]", "model", .string),
            ("runner: {role: dev}", "runner", .string),
            (#"rollback: "unclosed"#, "rollback", .string),
        ]
        for (line, field, type) in cases {
            #expect(Self.problems(Self.block(line)) == [AutopilotProblem(field: field, kind: .wrongType(expected: type))], "\(line)")
        }
    }

    @Test func deployNeedsLiveVersionAndRollback() {
        #expect(Self.problems(Self.block("deploy: ./deploy.sh")) == [
            AutopilotProblem(field: "live_version", kind: .neededForDeploy),
            AutopilotProblem(field: "rollback", kind: .neededForDeploy),
        ])
        #expect(Self.problems(Self.block("deploy: ./deploy.sh", "live_version: cat V")) == [
            AutopilotProblem(field: "rollback", kind: .neededForDeploy),
        ])
        #expect(Self.problems(Self.block("deploy: ./deploy.sh", "live_version: cat V", "rollback: ./back.sh")).isEmpty)
    }

    @Test func checksPassNeedsChecks() {
        #expect(Self.problems(Self.block("merge: checks-pass")) == [AutopilotProblem(field: "checks", kind: .neededForChecksPass)])
        #expect(Self.problems(Self.block("merge: checks-pass", "checks: []")) == [AutopilotProblem(field: "checks", kind: .neededForChecksPass)])
        #expect(Self.problems(Self.block("merge: checks-pass", "checks: [make]")).isEmpty)
    }

    @Test func runnerIsCheckedAgainstTheGlobalRolesOnlyWhenThereAreSome() {
        let laptop = Self.block("runner: laptop-runner")
        // No global key: the runner cannot be checked, which is not the same as wrong.
        #expect(laptop.autopilot(global: .missing) == .valid({ var s = AutopilotSettings(); s.runner = "laptop-runner"; return s }(), runnerChecked: false))
        #expect(Self.problems(laptop, global: Self.studio) == [AutopilotProblem(field: "runner", kind: .unknownRunner("laptop-runner"))])
        #expect(Self.block("mode: auto").autopilot(global: Self.studio) == .valid({ var s = AutopilotSettings(); s.mode = .auto; return s }(), runnerChecked: true))
        // A global key without a dev_runner defines no role, so even dev-runner is unknown.
        let none = try! SharedSettings(json: #"{"autopilot": {"paused": false}}"#).autopilot
        #expect(Self.problems(Self.block("mode: auto"), global: none) == [AutopilotProblem(field: "runner", kind: .unknownRunner("dev-runner"))])
    }

    @Test func autopilotThatIsNotAMappingIsInvalid() {
        let notMapping = [AutopilotProblem(field: "autopilot", kind: .notAMapping)]
        #expect(Self.problems(Self.doc(["autopilot: auto"])) == notMapping)
        #expect(Self.problems(Self.doc(["autopilot: {mode: auto}"])) == notMapping)
        #expect(Self.problems(Self.doc(["autopilot: [auto]"])) == notMapping)
        #expect(Self.problems(Self.doc(["autopilot:", "next_id: 3"])) == notMapping)
        #expect(Self.problems(Self.doc(["autopilot:"])) == notMapping)
        #expect(Self.problems(Self.doc(["autopilot:", "  - auto"])) == [AutopilotProblem(field: "autopilot", kind: .notFlat)])
    }

    @Test func nestedOrRepeatedFieldsAreInvalid() {
        #expect(Self.problems(Self.block("checks:", "  - npm test")) == [AutopilotProblem(field: "checks", kind: .notFlat)])
        #expect(Self.problems(Self.block("mode: auto", "mode: manual")) == [AutopilotProblem(field: "mode", kind: .duplicateField)])
        #expect(Self.problems(Self.doc(["autopilot:", "  mode: auto", "autopilot:", "  mode: manual"]))
            .contains(AutopilotProblem(field: "autopilot", kind: .duplicateField)))
    }

    // MARK: Global settings

    @Test func readsTheSevenGlobalFields() throws {
        let json = """
        {"autopilot": {"dev_runner": "studio", "dev_runner_uuid": "00000000-0000-0000-0000-000000000000",
          "max_parallel_sprints": 2, "paused": true, "paused_reason": "holiday",
          "paused_at": "2026-12-21T10:00:00+01:00", "paused_by": "steff"}, "repos": ["a/b"]}
        """
        guard case .valid(let g) = try SharedSettings(json: json).autopilot else { Issue.record("not valid"); return }
        #expect(g.devRunner == "studio" && g.devRunnerUUID == "00000000-0000-0000-0000-000000000000")
        #expect(g.maxParallelSprints == 2 && g.paused && g.pausedReason == "holiday")
        #expect(g.pausedAt == "2026-12-21T10:00:00+01:00" && g.pausedBy == "steff")
        #expect(g.roles == ["dev-runner"])
        #expect(GlobalAutopilot.fields.count == 7)
        guard case .valid(let d) = try SharedSettings(json: #"{"autopilot": {}}"#).autopilot else { Issue.record("not valid"); return }
        #expect(d == GlobalAutopilot() && d.maxParallelSprints == 3 && !d.paused && d.devRunner == nil && d.roles.isEmpty)
    }

    @Test func globalKeyMissingOrInvalid() throws {
        #expect(try SharedSettings(json: #"{"repos": []}"#).autopilot == .missing)
        #expect(SharedSettings().autopilot == .missing)
        #expect(GlobalAutopilotStatus.missing.roles == nil)
        let cases: [(String, AutopilotProblem)] = [
            (#""autopilot": true"#, AutopilotProblem(field: "autopilot", kind: .notAMapping)),
            (#""autopilot": {"pasued": true}"#, AutopilotProblem(field: "pasued", kind: .unknownField)),
            (#""autopilot": {"max_parallel_sprints": 4}"#, AutopilotProblem(field: "max_parallel_sprints", kind: .notAllowed("4"))),
            (#""autopilot": {"max_parallel_sprints": "3"}"#, AutopilotProblem(field: "max_parallel_sprints", kind: .wrongType(expected: .integer))),
            (#""autopilot": {"paused": "no"}"#, AutopilotProblem(field: "paused", kind: .wrongType(expected: .boolean))),
            (#""autopilot": {"dev_runner": 7}"#, AutopilotProblem(field: "dev_runner", kind: .wrongType(expected: .string))),
            (#""autopilot": {"dev_runner_uuid": "studio"}"#, AutopilotProblem(field: "dev_runner_uuid", kind: .notAllowed("studio"))),
            (#""autopilot": {"paused_at": "today"}"#, AutopilotProblem(field: "paused_at", kind: .notAllowed("today"))),
        ]
        for (body, problem) in cases {
            let status = try SharedSettings(json: "{\(body)}").autopilot
            #expect(status == .invalid([problem]), "\(body)")
            #expect(status.roles == nil)
        }
    }

    // MARK: Writing

    @Test func untouchedFilesRoundTripByteForByte() throws {
        for text in [Self.complete, Self.noBlock, Self.quirky, Self.block("pasued: true").text] {
            let doc = BacklogDocument(parsing: text)
            #expect(doc.text == text)
            // Setting every field to the value it already has changes nothing either.
            guard case .valid(let s, _) = doc.autopilot() else { continue }
            var same = doc
            try same.setAutopilot(AutopilotField.allCases.map { AutopilotChange(field: $0, value: s[$0]) })
            #expect(same.text == text)
        }
    }

    /// Lines of `after` that are not at the same place in `before`, assuming same length.
    static func changedLines(_ before: String, _ after: String) -> [(String, String)] {
        let a = before.components(separatedBy: "\n"), b = after.components(separatedBy: "\n")
        guard a.count == b.count else { return [("count \(a.count)", "count \(b.count)")] }
        return zip(a, b).filter { $0 != $1 }
    }

    @Test func aOneFieldEditIsAOneLineDiff() throws {
        let cases: [(AutopilotField, AutopilotValue, String, String)] = [
            (.mode, .string("manual"), "  mode: auto", "  mode: manual"),
            (.trigger, .string("on-ready"), "  trigger: daily 06:30", "  trigger: on-ready"),
            (.trigger, .string("daily 07:00"), "  trigger: daily 06:30", #"  trigger: "daily 07:00""#),
            (.checks, .list(["make", "make test"]), #"  checks: ["npm ci", "npm test", "npm run build"]"#, #"  checks: ["make", "make test"]"#),
            (.budgetSprintsPerDay, .int(3), "  budget_sprints_per_day: 2", "  budget_sprints_per_day: 3"),
            (.budgetHours, .string("07:00-19:00"), #"  budget_hours: "06:00-20:00""#, #"  budget_hours: "07:00-19:00""#),
            (.paused, .bool(true), "  paused: false", "  paused: true"),
            (.pausedReason, .string("going on holiday"), #"  paused_reason: """#, #"  paused_reason: "going on holiday""#),
            (.model, .string("claude-opus-5-5"), "  model: default", "  model: claude-opus-5-5"),
            (.deployCheck, .string(#"grep -q "ok""#), #"  deploy_check: "curl -fsS https://cs-workx.be/ | grep -q 'CS Workx'""#, #"  deploy_check: "grep -q \"ok\"""#),
        ]
        for (field, value, old, new) in cases {
            var doc = BacklogDocument(parsing: Self.complete)
            try doc.setAutopilot([AutopilotChange(field: field, value: value)])
            let diff = Self.changedLines(Self.complete, doc.text)
            #expect(diff.count == 1 && diff.first?.0 == old && diff.first?.1 == new, "\(field): \(diff)")
            // And it reads back as written.
            #expect(try Self.settings(BacklogDocument(parsing: doc.text))[field] == value)
        }
    }

    @Test func anEditKeepsCommentsAndAddsMissingFieldsInsideTheBlock() throws {
        var doc = BacklogDocument(parsing: Self.quirky)
        try doc.setAutopilot([AutopilotChange(field: .mode, value: .string("manual")),
                              AutopilotChange(field: .paused, value: .bool(true)),
                              AutopilotChange(field: .pausedBy, value: .string("steff"))])
        #expect(doc.text == """
        ---
        title: Backlog — quirky
        autopilot:
          # set by Steff
          mode: manual   # on since December
          trigger: 'min-ready 2'
          checks: [swift test, "make lint"]
          paused: true
          paused_by: steff

        next_id: 5
        ---
        body

        """)
        #expect(try Self.settings(doc).pausedBy == "steff")
    }

    @Test func aFileWithoutABlockGetsOneAtTheEndOfTheFrontmatter() throws {
        var doc = BacklogDocument(parsing: Self.noBlock)
        try doc.setAutopilot([AutopilotChange(field: .mode, value: .string("auto"))])
        let lines = doc.text.components(separatedBy: "\n")
        let old = Self.noBlock.components(separatedBy: "\n")
        // The four frontmatter lines stay, the block follows them, and the rest stays as it was.
        #expect(Array(lines[0..<5]) == Array(old[0..<5]))
        #expect(lines[5] == "autopilot:")
        #expect(Array(lines[6..<23]) == AutopilotField.allCases.map { f in
            "  \(f.rawValue): " + (f == .mode ? "auto" : YAMLScalar.format(AutopilotSettings.defaults[f]))
        })
        #expect(Array(lines[23...]) == Array(old[5...]))
        #expect(lines.contains(#"  budget_hours: "08:00-20:00""#) && lines.contains("  checks: []") && lines.contains(#"  paused_reason: """#))
        var expected = AutopilotSettings()
        expected.mode = .auto
        #expect(try Self.settings(BacklogDocument(parsing: doc.text)) == expected)
    }

    @Test func anInvalidBlockIsNeverRewritten() {
        let text = Self.block("mode: auto", "pasued: true").text
        var doc = BacklogDocument(parsing: text)
        #expect(throws: AutopilotError.invalidBlock([AutopilotProblem(field: "pasued", kind: .unknownField)])) {
            try doc.setAutopilot([AutopilotChange(field: .mode, value: .string("manual"))])
        }
        #expect(doc.text == text)
    }

    @Test func anEditThatWouldMakeTheBlockInvalidIsRefused() {
        var doc = BacklogDocument(parsing: Self.complete)
        #expect(throws: AutopilotError.invalidBlock([AutopilotProblem(field: "rollback", kind: .neededForDeploy)])) {
            try doc.setAutopilot([AutopilotChange(field: .rollback, value: .string(""))])
        }
        #expect(throws: AutopilotError.invalidBlock([AutopilotProblem(field: "mode", kind: .notAllowed("always"))])) {
            try doc.setAutopilot([AutopilotChange(field: .mode, value: .string("always"))])
        }
        #expect(throws: AutopilotError.invalidBlock([AutopilotProblem(field: "paused", kind: .wrongType(expected: .boolean))])) {
            try doc.setAutopilot([AutopilotChange(field: .paused, value: .string("yes"))])
        }
        #expect(doc.text == Self.complete)
    }

    @Test func newValuesAreQuotedWhenTheyNeedIt() {
        #expect(YAMLScalar.format(.string("auto")) == "auto")
        #expect(YAMLScalar.format(.string("claude-opus-5-5")) == "claude-opus-5-5")
        #expect(YAMLScalar.format(.string("")) == #""""#)
        #expect(YAMLScalar.format(.string("npm run deploy")) == #""npm run deploy""#)
        #expect(YAMLScalar.format(.string("06:00-20:00")) == #""06:00-20:00""#)
        #expect(YAMLScalar.format(.string("true")) == #""true""#)
        #expect(YAMLScalar.format(.string("12")) == #""12""#)
        #expect(YAMLScalar.format(.string("a#b")) == #""a#b""#)
        #expect(YAMLScalar.format(.list([])) == "[]")
        #expect(YAMLScalar.format(.list(["a", #"b "c""#])) == #"["a", "b \"c\""]"#)
    }

    // MARK: Through an edit and a save

    @Test func anEditReplaysOnANewerFileWithOnlyItsOwnFields() throws {
        var session = EditSession(base: BacklogDocument(parsing: Self.complete), sha: "rev-a")
        try session.perform(.setAutopilot([AutopilotChange(field: .trigger, value: .string("on-ready"))]))
        #expect(session.commitMessage == "backlog: autopilot trigger")
        // Meanwhile the dispatcher paused the repo on GitHub.
        let paused = Self.complete.replacingOccurrences(of: "  paused: false", with: "  paused: true")
        let remote = BacklogDocument(parsing: paused)
        #expect(session.conflicts(with: remote).isEmpty)
        #expect(session.rebase(onto: remote, sha: "rev-b", keepTheirs: []).isEmpty)
        let s = try Self.settings(session.current)
        #expect(s.paused && s.parsedTrigger == .onReady)
    }

    @Test func aSaveWritesOnlyAutopilotLinesThroughTheProvider() async throws {
        let token = "tok-autopilot"
        let repo = RepoRef(owner: "CoachSteff", name: "autopilot-fixture")
        StubForge.seed(token: token, path: "BACKLOG.md", text: Self.complete, revision: "rev-a")
        var github = GitHubClient(connection: .gitHub, token: token)
        github.session = StubForge.session
        let provider: any RepositoryProvider = github

        // What AppModel does: load, apply the panel's change as an edit, write the current text.
        let file = try #require(try await provider.readFile(repo, path: "BACKLOG.md"))
        var session = EditSession(base: BacklogDocument(parsing: file.text), sha: file.revision)
        var draft = try Self.settings(session.current)
        draft.budgetSprintsPerDay = 4
        draft.promote = .groom
        let changes = draft.changes(from: try Self.settings(session.current))
        #expect(changes.map(\.field) == [.budgetSprintsPerDay, .promote])
        try session.perform(.setAutopilot(changes))
        let sha = try await provider.writeFile(repo, path: "BACKLOG.md", text: session.current.text,
                                               revision: session.baseSHA, message: session.commitMessage)
        session.saved(sha: sha)

        // The PUT body, as the stub decoded it from base64, against the original file.
        let written = try #require(StubForge.file(token: token, path: "BACKLOG.md"))
        #expect(written.revision == sha)
        let diff = Self.changedLines(Self.complete, written.text)
        #expect(diff.map(\.0) == ["  budget_sprints_per_day: 2", "  promote: steff"])
        #expect(diff.map(\.1) == ["  budget_sprints_per_day: 4", "  promote: groom"])
        #expect(StubForge.requests { $0.method == "PUT" && $0.path.hasSuffix("autopilot-fixture/contents/BACKLOG.md") }.count == 1)
        #expect(StubForge.requests { $0.path.contains("autopilot-fixture") }.allSatisfy { $0.host == "api.github.com" })
    }
}
