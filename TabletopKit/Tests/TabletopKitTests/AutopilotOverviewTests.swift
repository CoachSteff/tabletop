import Foundation
import Testing
@testable import TabletopKit

/// Three real BACKLOG.md files, read 2026-12-21, judged at 2026-12-21 10:00 Brussels time.
/// Each expected count is worked out from the file text with the shell command beside it, run in
/// Tests/TabletopKitTests/Fixtures with f set to the fixture's file name.
@Suite struct AutopilotOverviewTests {
    let app = RepoRef(owner: "CoachSteff", name: "tabletop")
    let creamy = RepoRef(owner: "CoachSteff", name: "creamymusic")
    let dayshade = RepoRef(owner: "CoachSteff", name: "dayshade")

    static func fixture(_ name: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/\(name)")
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// 2026-12-21 at `hour`:00 in Brussels.
    static func at(_ hour: Int, day: Int = 21) -> Date {
        var c = DateComponents(year: 2026, month: 12, day: day, hour: hour)
        c.timeZone = AutopilotOverview.runnerTimeZone
        return Calendar(identifier: .gregorian).date(from: c)!
    }

    /// The fixture with an `autopilot:` block put at the end of its frontmatter.
    static func withBlock(_ text: String, _ fields: [String]) -> String {
        var lines = text.components(separatedBy: "\n")
        let end = lines.dropFirst().firstIndex(of: "---")!
        lines.insert(contentsOf: ["autopilot:"] + fields.map { "  " + $0 }, at: end)
        return lines.joined(separator: "\n")
    }

    func backlogs(app appText: String? = nil, dayshade dayText: String? = nil) throws -> [(repo: RepoRef, document: BacklogDocument)] {
        [(app, BacklogDocument(parsing: try appText ?? Self.fixture("tabletop-BACKLOG-13322b7.md"))),
         (creamy, BacklogDocument(parsing: try Self.fixture("creamymusic-BACKLOG-a52d63b.md"))),
         (dayshade, BacklogDocument(parsing: try dayText ?? Self.fixture("dayshade-BACKLOG-bab8c29.md")))]
    }

    func count(_ o: AutopilotOverview, _ repo: RepoRef) -> (needs: Int, running: Int, sprints: Int, closed: Int) {
        (o.needsYou.filter { $0.repo == repo }.count,
         o.running.flatMap(\.items).filter { $0.repo == repo }.count,
         o.running.filter { $0.items.contains { $0.repo == repo } }.count,
         o.recentlyClosed.filter { $0.repo == repo }.count)
    }

    // needs:   awk '/^## /{s=$0} s=="## Blocked" && tolower($0) ~ /^- waiting on: *steff([^a-z0-9]|$)/' $f | wc -l
    // The sprint id is the first word of an item's last Sprint: line, after an optional "lead".
    // running: awk '/^## /{s=$0} /^### |^## /{if(sp!="")print sp; sp=""} s=="## Doing" && /^- Sprint:/{sp=$0} END{if(sp!="")print sp}' $f | wc -l
    // sprints: (the same awk) | sed 's/^- Sprint: *//; s/^lead //; s/[ ·].*//' | sort -u | wc -l
    // closed:  awk '/^## /{s=$0} s=="## Done" && /^- Done: /{print substr($3,1,10)}' $f | awk '$1>="2026-12-15" && $1<="2026-12-21"' | wc -l
    @Test func sectionCountsMatchTheFiles() throws {
        let o = AutopilotOverview(try backlogs(), now: Self.at(10), name: "Steff")
        let a = count(o, app), c = count(o, creamy), d = count(o, dayshade)
        #expect(a.needs == 3 && a.running == 5 && a.sprints == 1 && a.closed == 19)
        #expect(c.needs == 3 && c.running == 1 && c.sprints == 1 && c.closed == 0)
        #expect(d.needs == 0 && d.running == 1 && d.sprints == 1 && d.closed == 34)
        #expect(o.needsYou.count == 6)
        #expect(o.runningCount == 7)
        // Each repo's sprint id differs, so three groups across the three files.
        #expect(o.running.count == 3)
        #expect(o.recentlyClosed.count == 53)
        // "Needs you" is exactly WaitingOnMe.
        #expect(o.needsYou == WaitingOnMe.gather(try backlogs(), name: "Steff"))
    }

    @Test func orderIsNewestFirst() throws {
        let o = AutopilotOverview(try backlogs(), now: Self.at(10), name: "Steff")
        let dates = o.recentlyClosed.map(\.done)
        #expect(dates == dates.sorted(by: >))
        #expect(dates.first == "2026-12-21" && dates.last == "2026-12-15")
        #expect(o.running.map(\.id) == ["261221-strong-cherry", "261221-awake-wave", "261213-light-coast"])
    }

    @Test func theWindowMovesWithToday() throws {
        // A week later nothing of these files closed in the last seven days.
        #expect(AutopilotOverview(try backlogs(), now: Self.at(10, day: 28), name: "Steff").recentlyClosed.isEmpty)
        // 2026-12-21 is still "today" at 00:30 Brussels, which is 23:30 UTC the day before.
        var c = DateComponents(year: 2026, month: 12, day: 20, hour: 23, minute: 30)
        c.timeZone = TimeZone(identifier: "UTC")
        let late = AutopilotOverview(try backlogs(), now: Calendar(identifier: .gregorian).date(from: c)!, name: "Steff")
        #expect(late.recentlyClosed.count == 53)
    }

    @Test func sprintIDTakesTheLastLineAndItsFirstWord() {
        func id(_ lines: [String]) -> String? {
            AutopilotOverview.sprintID(BacklogItem(id: "B-1", title: "t", priority: nil, body: lines))
        }
        #expect(id(["- Sprint: 261126-demo · worker: w · attempt: 1"]) == "261126-demo")
        #expect(id(["- Sprint: lead 261221-lead · sprint session 261221-lane (lane B) · worker: w"]) == "261221-lead")
        #expect(id(["- Sprint: 261212-round (round 11) · worker: w"]) == "261212-round")
        #expect(id(["- Sprint: 261221-first · attempt: 1", "- Sprint: 261221-second · attempt: 2"]) == "261221-second")
        #expect(id(["- Started: 2026-12-21"]) == nil)
    }

    // sprints started today:
    //   awk '/^### |^## /{if(st&&sp!="")print sp; st=0; sp=""} /^- Started: 2026-12-21/{st=1} /^- Sprint:/{sp=$0} END{if(st&&sp!="")print sp}' $f \
    //     | sed 's/^- Sprint: *//; s/^lead //; s/[ ·].*//' | sort -u | wc -l
    // gives 3 for tabletop, 0 for creamymusic, 1 for dayshade.
    @Test func repoStates() throws {
        let appText = try Self.fixture("tabletop-BACKLOG-13322b7.md")
        let dayText = try Self.fixture("dayshade-BACKLOG-bab8c29.md")
        func states(_ appFields: [String], _ dayFields: [String], hour: Int = 10) throws -> [AutopilotOverview.RepoState] {
            AutopilotOverview(try backlogs(app: Self.withBlock(appText, appFields), dayshade: Self.withBlock(dayText, dayFields)),
                              now: Self.at(hour), name: "Steff").repos.map(\.state)
        }
        let o = AutopilotOverview(try backlogs(), now: Self.at(10), name: "Steff")
        #expect(o.repos.map(\.sprintsToday) == [3, 0, 1])
        #expect(o.repos.map(\.state) == [.manual, .manual, .manual])

        #expect(try states(["mode: auto", "budget_sprints_per_day: 3"], ["mode: auto", "budget_sprints_per_day: 2"])
                == [.budgetReached, .manual, .ready])
        #expect(try states(["mode: auto", "budget_sprints_per_day: 4"], ["mode: auto", "budget_sprints_per_day: 1"])
                == [.ready, .manual, .budgetReached])
        #expect(try states(["mode: auto", "budget_hours: \"08:00-20:00\""], ["mode: auto", "budget_sprints_per_day: 0"], hour: 21)
                == [.outsideHours(resumesAt: "08:00"), .manual, .budgetZero])
        #expect(try states(["mode: auto", "budget_hours: \"22:00-06:00\"", "budget_sprints_per_day: 5"], ["mode: manual"], hour: 23)
                == [.ready, .manual, .manual])
        #expect(try states(["mode: auto", "paused: true", "paused_reason: \"commits not made by autopilot\""], ["mode: auto", "budget_sprints_per_day: 2"], hour: 6)
                == [.paused(reason: "commits not made by autopilot"), .manual, .outsideHours(resumesAt: "08:00")])
        if case .invalid = try states(["mode: auto", "pasued: true"], [])[0] {} else { Issue.record("a typo is reported, not ignored") }
    }
}
