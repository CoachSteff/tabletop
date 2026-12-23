import Foundation
import Testing
@testable import TabletopKit

/// B-033: Steff takes a repo off autopilot to work by hand and puts it back, sees a pause someone
/// else made, and pauses autopilot everywhere.
@Suite struct AutopilotPauseTests {
    /// 2026-12-21 20:37:14 in Brussels.
    static let evening = ISO8601DateFormatter().date(from: "2026-12-21T19:37:14Z")!

    static func paused(_ reason: String, at: String, by: String) -> String {
        AutopilotTests.complete
            .replacingOccurrences(of: "  paused: false", with: "  paused: true")
            .replacingOccurrences(of: #"  paused_reason: """#, with: #"  paused_reason: "\#(reason)""#)
            .replacingOccurrences(of: #"  paused_at: """#, with: #"  paused_at: "\#(at)""#)
            .replacingOccurrences(of: #"  paused_by: """#, with: "  paused_by: \(by)")
    }

    // MARK: Per repo

    @Test func timestampsAreISOWithTheBrusselsOffset() {
        #expect(AutopilotPause.timestamp(Self.evening) == "2026-12-21T20:37:14+01:00")
        let summer = ISO8601DateFormatter().date(from: "2026-07-01T10:00:00Z")!
        #expect(AutopilotPause.timestamp(summer) == "2026-07-01T12:00:00+02:00")
        #expect(Autopilot.isoWithOffset(AutopilotPause.timestamp(Date())))
    }

    @Test func workByHandIsAFourLineDiffInOneCommit() async throws {
        let token = "tok-pause"
        let repo = RepoRef(owner: "CoachSteff", name: "pause-fixture")
        StubForge.seed(token: token, path: "BACKLOG.md", text: AutopilotTests.complete, revision: "rev-a")
        var github = GitHubClient(connection: .gitHub, token: token)
        github.session = StubForge.session
        let provider: any RepositoryProvider = github

        let file = try #require(try await provider.readFile(repo, path: "BACKLOG.md"))
        var session = EditSession(base: BacklogDocument(parsing: file.text), sha: file.revision)
        try session.perform(.setAutopilot(AutopilotPause.byHand(on: "Mac", by: "Steff", at: Self.evening).changes))
        _ = try await provider.writeFile(repo, path: "BACKLOG.md", text: session.current.text,
                                         revision: session.baseSHA, message: session.commitMessage)

        let written = try #require(StubForge.file(token: token, path: "BACKLOG.md"))
        let diff = AutopilotTests.changedLines(AutopilotTests.complete, written.text)
        #expect(diff.map(\.0) == ["  paused: false", #"  paused_reason: """#, #"  paused_at: """#, #"  paused_by: """#])
        #expect(diff.map(\.1) == ["  paused: true", #"  paused_reason: "working by hand on Mac""#,
                                  #"  paused_at: "2026-12-21T20:37:14+01:00""#, "  paused_by: steff"])
        #expect(StubForge.requests { $0.method == "PUT" && $0.path.hasSuffix("pause-fixture/contents/BACKLOG.md") }.count == 1)
        let s = try AutopilotTests.settings(BacklogDocument(parsing: written.text))
        #expect(s.pause == AutopilotPauseRecord(reason: "working by hand on Mac", at: "2026-12-21T20:37:14+01:00", by: "steff"))
        #expect(s.pause?.date == Self.evening)
    }

    /// B-150: `paused_by` is the user's own name. For Steff these are the bytes written before.
    @Test(arguments: [("Steff", "  paused_by: steff", "steff"), ("Hans", "  paused_by: hans", "hans"),
                      ("  Anne Marie ", #"  paused_by: "anne marie""#, "anne marie"), ("  ", #"  paused_by: """#, "")])
    func aPauseRecordsTheUsersName(name: String, line: String, by: String) throws {
        var doc = BacklogDocument(parsing: AutopilotTests.complete)
        try doc.setAutopilot(AutopilotPause.byHand(on: "Mac", by: name, at: Self.evening).changes)
        #expect(doc.text == Self.paused("working by hand on Mac", at: "2026-12-21T20:37:14+01:00", by: "X")
            .replacingOccurrences(of: "  paused_by: X", with: line))
        #expect(try AutopilotTests.settings(BacklogDocument(parsing: doc.text)).pause?.by == by)

        var settings = try SharedSettings(json: Self.settingsJSON)
        try settings.setGlobalPause(.everywhere(on: "Mac", by: name, at: Self.evening))
        guard case .valid(let g) = try SharedSettings(json: settings.json).autopilot else { Issue.record("not valid"); return }
        #expect(g.pause?.by == by)
    }

    @Test func aPauseIsOneselfWhateverTheCase() {
        func record(_ by: String) -> AutopilotPauseRecord { AutopilotPauseRecord(reason: "", at: "", by: by) }
        #expect(record("steff").isBy("Steff") && record("Hans").isBy(" hans "))
        #expect(!record("steff").isBy("Hans") && !record("studio").isBy("Steff"))
        #expect(!record("").isBy("") && !record("").isBy("  ") && !record("steff").isBy(""))
    }

    @Test func workByHandNamesTheDevice() throws {
        for device in ["Mac", "iPhone", "iPad"] {
            var doc = BacklogDocument(parsing: AutopilotTests.complete)
            try doc.setAutopilot(AutopilotPause.byHand(on: device, by: "Steff", at: Self.evening).changes)
            #expect(try AutopilotTests.settings(doc).pausedReason == "working by hand on \(device)")
        }
    }

    @Test func workByHandWithoutABlockAddsOnlyAMinimalBlock() throws {
        var doc = BacklogDocument(parsing: AutopilotTests.noBlock)
        try doc.setAutopilot(AutopilotPause.byHand(on: "iPhone", by: "Steff", at: Self.evening).changes)
        let old = AutopilotTests.noBlock.components(separatedBy: "\n")
        let new = doc.text.components(separatedBy: "\n")
        // The frontmatter's own lines (0-4) stay, five lines follow them, and the rest is as it was.
        #expect(Array(new[0..<5]) == Array(old[0..<5]))
        #expect(Array(new[5..<10]) == ["autopilot:", "  paused: true", #"  paused_reason: "working by hand on iPhone""#,
                                       #"  paused_at: "2026-12-21T20:37:14+01:00""#, "  paused_by: steff"])
        #expect(Array(new[10...]) == Array(old[5...]))
        #expect(new[10] == "---")
        // A valid block that stays manual.
        let s = try AutopilotTests.settings(BacklogDocument(parsing: doc.text))
        #expect(s.mode == .manual && s.paused && s.pausedBy == "steff")
        // Going back from there is a one-line diff too.
        var back = BacklogDocument(parsing: doc.text)
        try back.setAutopilot(AutopilotPause.resume.changes)
        #expect(AutopilotTests.changedLines(doc.text, back.text).map(\.1) == ["  paused: false"])
    }

    @Test func backToAutopilotIsAOneLineDiffThatKeepsTheRecord() throws {
        var doc = BacklogDocument(parsing: AutopilotTests.complete)
        try doc.setAutopilot(AutopilotPause.byHand(on: "iPad", by: "Steff", at: Self.evening).changes)
        let paused = doc.text
        try doc.setAutopilot(AutopilotPause.resume.changes)
        let diff = AutopilotTests.changedLines(paused, doc.text)
        #expect(diff.count == 1 && diff.first?.0 == "  paused: true" && diff.first?.1 == "  paused: false")
        let s = try AutopilotTests.settings(doc)
        #expect(!s.paused && s.pause == nil)
        #expect(s.pausedReason == "working by hand on iPad" && s.pausedAt == "2026-12-21T20:37:14+01:00" && s.pausedBy == "steff")
        // A dispatcher pause comes back the same way.
        var other = BacklogDocument(parsing: Self.paused("deploy check failed, rolled back", at: "2026-12-20T07:12:00+01:00", by: "studio"))
        let before = other.text
        try other.setAutopilot(AutopilotPause.resume.changes)
        #expect(AutopilotTests.changedLines(before, other.text).map(\.1) == ["  paused: false"])
    }

    @Test func aPauseBySomeoneElseReadsWithReasonTimeAndWho() throws {
        let cases = [("commits not made by autopilot", "2026-12-20T14:02:00+01:00"),
                     ("deploy check failed, rolled back", "2026-12-20T07:12:31Z")]
        for (reason, at) in cases {
            let s = try AutopilotTests.settings(BacklogDocument(parsing: Self.paused(reason, at: at, by: "studio")))
            let record = try #require(s.pause)
            #expect(record.reason == reason && record.at == at && record.by == "studio")
            #expect(record.date == ISO8601DateFormatter().date(from: at))
        }
        #expect(AutopilotPauseRecord(reason: "", at: "", by: "").date == nil)
    }

    // MARK: Everywhere

    static let settingsJSON = """
    {
      "autopilot": {
        "dev_runner": "studio",
        "dev_runner_uuid": "00000000-0000-0000-0000-000000000000",
        "max_parallel_sprints": 2,
        "paused": false,
        "paused_reason": "",
        "paused_at": "",
        "paused_by": ""
      },
      "otherRepos": ["gitlab:gitlab.com/steff/notes"],
      "repos": ["CoachSteff/tabletop", "CS-Workx/website"],
      "theme": {"accent": "plaid", "size": 3}
    }
    """

    static func decoded(_ text: String) throws -> [String: JSONValue] {
        guard case .object(let o) = try JSONDecoder().decode(JSONValue.self, from: Data(text.utf8)) else { throw SharedSettingsError.unreadable }
        return o
    }

    /// Everything but the four pause fields of `autopilot`.
    static func withoutPause(_ o: [String: JSONValue]) -> [String: JSONValue] {
        var o = o
        if case .object(var a)? = o["autopilot"] {
            for key in ["paused", "paused_reason", "paused_at", "paused_by"] { a[key] = nil }
            o["autopilot"] = .object(a)
        }
        return o
    }

    @Test func pausingEverywhereWritesOnlyThePauseFields() async throws {
        let token = "tok-global-pause"
        let repo = RepoRef(owner: "CoachSteff", name: "settings-fixture")
        StubForge.seed(token: token, path: SharedSettings.path, text: Self.settingsJSON, revision: "rev-s")
        var github = GitHubClient(connection: .gitHub, token: token)
        github.session = StubForge.session
        let provider: any RepositoryProvider = github

        // What AppModel does: read, set the pause, write the file back.
        let file = try #require(try await provider.readFile(repo, path: SharedSettings.path))
        var settings = try SharedSettings(json: file.text)
        try settings.setGlobalPause(.everywhere(on: "Mac", by: "Steff", at: Self.evening))
        _ = try await provider.writeFile(repo, path: SharedSettings.path, text: settings.json,
                                         revision: file.revision, message: "tabletop: pause autopilot everywhere")

        let written = try #require(StubForge.file(token: token, path: SharedSettings.path))
        let before = try Self.decoded(Self.settingsJSON), after = try Self.decoded(written.text)
        #expect(Self.withoutPause(after) == Self.withoutPause(before))
        guard case .object(let a)? = after["autopilot"] else { Issue.record("no autopilot key"); return }
        #expect(a["paused"] == .bool(true))
        #expect(a["paused_reason"] == .string("paused everywhere from Mac"))
        #expect(a["paused_at"] == .string("2026-12-21T20:37:14+01:00"))
        #expect(a["paused_by"] == .string("steff"))
        guard case .valid(let g) = try SharedSettings(json: written.text).autopilot else { Issue.record("not valid"); return }
        #expect(g.pause?.reason == "paused everywhere from Mac" && g.devRunner == "studio" && g.maxParallelSprints == 2)
        #expect(try SharedSettings(json: written.text).repos == ["CoachSteff/tabletop", "CS-Workx/website", "gitlab:gitlab.com/steff/notes"])
        #expect(StubForge.requests { $0.method == "PUT" && $0.path.hasSuffix("settings-fixture/contents/.tabletop/settings.json") }.count == 1)

        // Unpausing sets only `paused`.
        var back = try SharedSettings(json: written.text)
        try back.setGlobalPause(.resume)
        var expected = after
        if case .object(var o)? = expected["autopilot"] { o["paused"] = .bool(false); expected["autopilot"] = .object(o) }
        #expect(try Self.decoded(back.json) == expected)
    }

    @Test func withoutAnAutopilotKeyNothingIsWritten() throws {
        var settings = try SharedSettings(json: #"{"repos": ["a/b"], "theme": "plaid"}"#)
        let before = settings.json
        #expect(throws: AutopilotError.noGlobalSettings) { try settings.setGlobalPause(.everywhere(on: "iPhone", by: "Steff")) }
        #expect(settings.json == before)
        var invalid = try SharedSettings(json: #"{"autopilot": {"pasued": true}, "repos": []}"#)
        let invalidBefore = invalid.json
        #expect(throws: AutopilotError.self) { try invalid.setGlobalPause(.resume) }
        #expect(invalid.json == invalidBefore)
    }
}
