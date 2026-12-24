import Foundation
import TabletopKit

#if DEBUG
/// The service behind `-demoFormat`: one repo's files in memory. It prints every call, so a run shows what was
/// asked for and that nothing was written; nothing leaves the device.
actor DemoProvider: RepositoryProvider {
    nonisolated let connection = Connection.gitHub
    private var files: [String: String] = [:]
    /// What BACKLOG.md turns into each time it has been read, as if it was saved elsewhere; nil is deleted.
    private var next: [String?] = []
    private var version = 1
    private var writes = 0
    private var listingFails = false
    /// After this many reads the service cannot be reached any more.
    private var readsLeft = Int.max
    /// The repo goes out of sight together with its BACKLOG.md.
    private var hides = false
    private var hidden = false

    private static let board = [
        "backlog/config.yml": "project_name: \"Demo\"\nstatuses: [\"Ideas\", \"Being built\", \"In review\", \"Shipped\"]\n",
        "backlog/tasks/task-14 - Offer-the-manual-as-a-download.md": """
        ---
        id: TASK-14
        title: >-
          Offer the manual as a download in every language the site speaks, with the
          size of the file next to the link and the date it was last changed
        status: Being built
        dependencies:
          - TASK-9
          - task-12.1
        ---

        ## Description

        <!-- SECTION:DESCRIPTION:BEGIN -->
        Readers ask for a version they can keep. The page offers one file per language.

        The files are made when the site is built, so nobody has to remember them.
        <!-- SECTION:DESCRIPTION:END -->

        ## Acceptance Criteria
        <!-- AC:BEGIN -->
        - [x] #1 The page has a download link for English, Dutch and French
        - [x] #2 The size of the file is next to its link
        - [ ] #3 A language without a translation shows no link
        <!-- AC:END -->

        ## Definition of Done
        <!-- DOD:BEGIN -->
        - [x] #1 `npm test` passes
        - [ ] #2 Checked on a phone
        <!-- DOD:END -->
        """,
        "backlog/tasks/task-13 - Search-in-the-manual.md": "---\nid: TASK-13\ntitle: Manual: search as you type\nstatus: Ideas\n---\n",
        "backlog/tasks/task-12.1 - Translate-the-first-chapter.md": "---\nid: TASK-12.1\ntitle: 'Translate the first chapter: Dutch'\nstatus: in review\n---\n\n## Acceptance Criteria\n- [x] Read by a native speaker\n",
        "backlog/tasks/task-12 - Translate-the-manual.md": "---\nid: TASK-12\ntitle: Translate the manual\nstatus: Ideas\ndependencies: [TASK-9]\n---\n",
        "backlog/tasks/task-11 - Ask-for-photos.md": "---\nid: TASK-11\ntitle: Ask the authors for photos\nstatus: Parked\n---\n",
        "backlog/tasks/task-10 - Pick-a-typeface.md": "---\nid: TASK-10\ntitle: Pick a typeface\n---\n",
        "backlog/tasks/task-9 - Write-the-manual.md": "---\nid: TASK-9\ntitle: Write the manual\nstatus: Shipped\n---\n\n## Acceptance Criteria\n<!-- AC:BEGIN -->\n- [x] #1 Ten chapters\n- [x] #2 An index\n<!-- AC:END -->\n",
    ]

    private static var workspace: [String: String] {
        board.merging(["backlog/config.yml": board["backlog/config.yml"]! + "projects:\n  - ./site\n  - ./app\n"]) { $1 }
    }

    /// 294 task files, newest first a page or three.
    private static var large: [String: String] {
        let statuses = ["Ideas", "Being built", "In review", "Shipped", "Shipped", "Shipped"]
        return (15...301).reduce(into: board) { files, n in
            files["backlog/tasks/task-\(n) - Page-\(n).md"] = "---\nid: TASK-\(n)\ntitle: Check page \(n) of the manual\nstatus: \(statuses[n % 6])\n---\n"
        }
    }

    /// The whole file saved as one JSON string, with literal \n in it (B-068).
    @MainActor private static var jsonString: String { String(decoding: try! JSONEncoder().encode(AppModel.demoSiteBacklog), as: UTF8.self) }

    /// A backlog a later version of Tabletop saved (B-120).
    @MainActor private static var newer: String {
        AppModel.demoBacklog.replacingOccurrences(of: "last_groomed: 2026-11-26\n", with: "last_groomed: 2026-11-26\nformat_version: 2\n")
    }

    @MainActor init(_ kind: String) {
        switch kind {
        case "unreadable": files = ["BACKLOG.md": Self.jsonString]
        case "newer": files = ["BACKLOG.md": Self.newer]
        case "upstream": files = Self.board
        case "workspace": files = Self.workspace
        case "large": files = Self.large
        case "both": files = Self.board.merging(["BACKLOG.md": AppModel.demoBacklog]) { a, _ in a }
        case "inconclusive": listingFails = true
        // A folder that is only called backlog, as our own archive is.
        case "neither": files = ["README.md": "# Demo\n", "backlog/archive-2026.md": "## Done\n"]
        case "changed":
            files = ["BACKLOG.md": AppModel.demoBacklog]
            next = [Self.jsonString]
        case "outgrown":
            files = ["BACKLOG.md": AppModel.demoBacklog]
            next = [Self.newer]
        case "gone", "deleted":
            files = ["BACKLOG.md": AppModel.demoBacklog]
            next = [nil]
        case "returned":
            files = ["BACKLOG.md": AppModel.demoBacklog]
            next = [nil, AppModel.demoBacklog.replacingOccurrences(of: "Look into offline mode", with: "Look into offline mode, changed elsewhere")]
        case "hidden":
            files = ["BACKLOG.md": AppModel.demoBacklog]
            next = [nil]
            hides = true
        case "cutoff":
            files = ["BACKLOG.md": AppModel.demoBacklog]
            next = [nil]
            readsLeft = 2
        default: break
        }
    }

    private func log(_ call: String) {
        FileHandle.standardOutput.write(Data("demo provider: \(call), writes: \(writes)\n".utf8))
    }

    func listRepos() async throws -> [RepoRef] { [] }

    func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? {
        log("read \(path)")
        guard readsLeft > 0 else { throw URLError(.notConnectedToInternet) }
        readsLeft -= 1
        let file = files[path].map { RemoteFile(text: $0, revision: "demo-\(version)") }
        if path == BacklogLoader.path, !next.isEmpty {
            files[path] = next.removeFirst()
            version += 1
            if hides { hidden = true }
        }
        return file
    }

    func isPrivate(_ repo: RepoRef) async throws -> Bool {
        log("ask for the repo")
        if hidden { throw RepoError.notFound }
        return true
    }

    func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? {
        log("list \(path.isEmpty ? "the root" : path)")
        if listingFails { throw RepoError.rateLimited }
        let prefix = path.isEmpty ? "" : path + "/"
        let below = files.keys.filter { $0.hasPrefix(prefix) }.map { $0.dropFirst(prefix.count).split(separator: "/") }
        guard !below.isEmpty else { return nil }
        let kinds = Dictionary(below.map { (String($0[0]), $0.count > 1 ? DirectoryEntry.Kind.directory : .file) }, uniquingKeysWith: { a, _ in a })
        return kinds.map { DirectoryEntry(name: $0.key, kind: $0.value) }
    }

    func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
        guard readsLeft > 0 else {
            log("no connection for a write to \(path)")
            throw URLError(.notConnectedToInternet)
        }
        if files[path] == nil, revision != nil {
            log("refused a write to \(path), it is not there")
            throw RepoError.notFound
        }
        guard revision == (files[path] == nil ? nil : "demo-\(version)") else {
            log("refused a \(revision == nil ? "create of" : "write to") \(path), it changed meanwhile")
            throw RepoError.conflict
        }
        files[path] = text
        version += 1
        writes += 1
        log("\(revision == nil ? "create" : "write") \(path), \u{201C}\(message)\u{201D}")
        return "demo-\(version)"
    }
}

/// A real service as a demo run sees it: every read goes through, no write leaves the app.
struct ReadOnlyProvider: RepositoryProvider {
    let base: any RepositoryProvider
    var connection: Connection { base.connection }
    func listRepos() async throws -> [RepoRef] { try await base.listRepos() }
    func isPrivate(_ repo: RepoRef) async throws -> Bool { try await base.isPrivate(repo) }
    func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? { try await base.readFile(repo, path: path) }
    func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? { try await base.listDirectory(repo, path: path) }
    func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
        throw RepoError.noToken
    }
}
#endif

extension AppModel {
    /// A date `days` before today, so the demo's Checked and Done dates keep the same age.
    private static func demoDate(daysAgo days: Int) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Calendar(identifier: .gregorian).date(byAdding: .day, value: -days, to: Date())!)
    }

    static var demoBacklog: String { """
    ---
    title: Backlog — tabletop-demo
    project: tabletop-demo
    next_id: 13
    last_groomed: 2026-11-26
    autopilot:
      mode: auto
      runner: dev-runner
      trigger: daily 06:30
      checks: ["npm ci", "npm test"]
      merge: checks-pass
      budget_sprints_per_day: 1
      budget_hours: "06:00-20:00"
      promote: steff
      paused: false
    ---

    ## Doing
    ### B-005 Fix the delete crash on an empty list  `P1`
    - Added: 2026-11-20 · source: handover 2026-11-20
    - Done when: deleting from an empty list shows the empty state; `npm test` passes.
    - Started: 2026-11-26
    - Sprint: 261126-demo · worker: 261126-demo · attempt: 1

    ### B-011 Tidy the settings screen  `P2`
    - Added: 2026-11-24 · source: sprint 261126-demo (B-005 review)
    - Done when: settings fit on one iPhone screen without scrolling.
    - Started: 2026-11-28

    ## Ready
    ### B-006 Add an empty-state message  `P2`
    - Added: 2026-11-21 · source: Steff
    - Done when: the list view shows "Nothing here yet" with zero items, verified in the browser.

    ### B-012 Keep the search field visible while scrolling  `P2`
    - Added: 2026-11-27 · source: Steff (Tabletop)
    - Done when: the search field stays at the top of a long list, checked on the iPhone.
    - Promoted: 2026-11-28 · by: groom
    - Depends on: B-006, B-004, B-099

    ## Open
    ### B-007 Look into offline mode  `P3`
    - Added: 2026-11-22 · source: Steff
    - Done when: (not yet defined)
    - Checked: \(demoDate(daysAgo: 3))

    ### B-008 Write a short user guide  `P3`
    - Added: 2026-11-01 · source: Steff
    - Done when: (not yet defined)
    - Checked: \(demoDate(daysAgo: 20))
    - Acceptance criteria:
      - [x] the guide covers adding, ticking and removing an item
      - [ ] someone new to the app adds an item with only the guide
    - Definition of Done:
      - [ ] spelling checked
      - [ ] linked from the README

    ## Blocked
    ### B-003 Switch the export to CSV  `P2`
    - Added: 2026-11-10
    - Done when: export downloads a CSV that the importer reads back without loss.
    - Waiting on: Steff, which delimiter the accountant's tool expects.
    - Checked: \(demoDate(daysAgo: 5))

    ## Done
    ### B-010 Show the item count in the title  `P3`
    - Done: \(demoDate(daysAgo: 2)) · evidence: title reads "Items (3)" in the browser

    ### B-009 Trim the long button labels  `P3`
    - Added: \(demoDate(daysAgo: 9)) · source: review of B-004
    - Done: \(demoDate(daysAgo: 4)) · evidence: labels fit at 320 px, checked in the browser
    - Depends on: B-004

    ### B-004 Persist items to localStorage  `P1`
    - Added: \(demoDate(daysAgo: 12)) · source: Steff
    - Done: \(demoDate(daysAgo: 10)) · evidence: `npm test` 14/14 · commit a1b2c3d

    ### B-001 Set up the project  `P2`
    - Added: \(demoDate(daysAgo: 45)) · source: first build
    - Done: \(demoDate(daysAgo: 40)) · evidence: `npm run dev` serves the page

    ## Dropped
    ### B-002 Dark theme  `P3`
    - Dropped: 2026-11-26 · why: out of scope for v1.

    """ }

    static let demoSiteBacklog = """
    ---
    title: Backlog — website
    project: website
    next_id: 5
    last_groomed: 2026-11-26
    ---

    ## Doing

    ## Ready
    ### B-002 Add the contact form  `P2`
    - Added: 2026-11-24 · source: Steff
    - Done when: the form sends a test message that arrives in the inbox.

    ## Open

    ## Blocked
    ### B-003 Choose the domain  `P1`
    - Added: 2026-11-25 · source: Steff
    - Done when: the site answers on the chosen domain with a valid certificate.
    - Waiting on: Steff, .be or .com for the main address?
    - Checked: 2026-12-01

    ### B-004 Add the client logos  `P3`
    - Added: 2026-11-25 · source: Steff
    - Done when: the home page shows the six client logos, approved by each client.
    - Waiting on: Ines, the signed approvals from the clients.
    - Checked: 2026-12-01

    ## Done
    ### B-001 Publish the landing page  `P1`
    - Done: 2026-11-23 · evidence: page live, checked in the browser

    ## Dropped

    """

    /// Shared settings for -demo: a runner, nothing paused, the demo repos.
    static let demoSettings = """
    {"autopilot": {"dev_runner": "studio", "dev_runner_uuid": "00000000-0000-0000-0000-000000000000",
      "max_parallel_sprints": 3, "paused": false, "paused_reason": "", "paused_at": "", "paused_by": ""},
     "repos": ["demo/tabletop-demo", "demo/website", "demo-org/notes", "demo-org/handbook"]}
    """

    #if DEBUG
    /// The backlogs behind `-demoFlow`, for the states of the Flow view the demo backlog does not have.
    static func demoFlow(_ kind: String) -> String {
        func item(_ n: Int, _ title: String, _ priority: Int, on: [Int] = [], _ field: String = "") -> String {
            func id(_ n: Int) -> String { String(format: "B-%03d", n) }
            return "### \(id(n)) \(title)  `P\(priority)`\n- Done when: it works, seen on a phone.\n- Checked: \(today)\n\(field)"
                + (on.isEmpty ? "" : "- Depends on: \(on.map(id).joined(separator: ", "))\n") + "\n"
        }
        func file(_ sections: [(SectionKind, [String])]) -> String {
            "---\ntitle: Backlog — tabletop-demo\nproject: tabletop-demo\nnext_id: 200\n---\n\n"
                + SectionKind.allCases.map { kind in "## \(kind.rawValue)\n\n" + sections.filter { $0.0 == kind }.flatMap(\.1).joined() }.joined()
        }
        switch kind {
        case "cycle":
            return file([
                (.doing, [item(1, "Pick the colours of the site", 1)]),
                (.ready, [item(2, "Draw the menu", 2, on: [1, 4]), item(3, "Write the page names", 2, on: [2])]),
                (.open, [item(4, "Sort the pages into groups", 2, on: [3]), item(5, "Test the menu with five readers", 3, on: [4]),
                         item(6, "Move the old pages over", 3, on: [5]), item(9, "Collect the open questions", 3, on: [9])]),
                (.blocked, [item(7, "Choose the photo style", 2, on: [8], "- Waiting on: Alex, warm or cool?\n"),
                            item(8, "Ask the photographer for a price", 3, on: [7], "- Waiting on: Alex, how many photos?\n")]),
            ])
        case "none":
            return demoBacklog.replacingOccurrences(of: "- Depends on: B-006, B-004, B-099\n", with: "")
        default:
            // Twenty parts of six steps. A part starts when the one before it has pictures, except every fifth.
            let steps: [(String, [Int])] = [("write the outline", []), ("write the first draft", [1]), ("check the facts", [2]),
                                            ("draw the pictures", [1]), ("read it aloud", [3, 4]), ("fix what readers stumble over", [2, 5])]
            let items = (0..<120).map { i in
                let part = i / 6, step = i % 6
                let on = step == 0 && part % 5 != 0 ? [i - 2] : steps[step].1.map { part * 6 + $0 }
                return item(i + 1, "Part \(part + 1): \(steps[step].0)", step == 0 ? 2 : 3, on: on, i % 4 == 3 ? "- Waiting on: Alex, who reads this part?\n" : "")
            }
            return file([SectionKind.doing, .ready, .open, .blocked].enumerated().map { i, kind in (kind, items.enumerated().filter { $0.offset % 4 == [0, 1, 3, 2][i] }.map(\.element)) })
        }
    }

    /// The demo backlog paused the way `-demoPause <kind>` names: `commits` and `deploy` as the
    /// dispatcher on the studio writes them, `hand` as Steff's Work by hand.
    static func demoPaused(_ kind: String) -> String {
        let (reason, at, by) = switch kind {
        case "deploy": ("deploy check failed, rolled back", "2026-12-21T07:12:31+01:00", "studio")
        case "hand": ("working by hand on Mac", "2026-12-21T09:40:00+01:00", "steff")
        default: ("commits not made by autopilot", "2026-12-20T16:02:10+01:00", "studio")
        }
        return demoBacklog.replacingOccurrences(of: "  paused: false\n", with: """
          paused: true
          paused_reason: "\(reason)"
          paused_at: "\(at)"
          paused_by: \(by)

        """)
    }
    #endif
}

extension AppModel {
    /// A demo repo whose autopilot is paused while a lane sprint finishes, for the Autopilot view (B-034).
    static var demoHandbookBacklog: String { """
    ---
    title: Backlog — handbook
    project: handbook
    next_id: 4
    last_groomed: 2026-12-01
    autopilot:
      mode: auto
      budget_sprints_per_day: 2
      paused: true
      paused_reason: "commits not made by autopilot"
      paused_at: "2026-12-01T09:12:00+01:00"
      paused_by: studio
    ---

    ## Doing
    ### B-002 Write the onboarding chapter  `P2`
    - Added: 2026-11-30 · source: Steff
    - Done when: the chapter reads start to finish without a gap, reviewed by Steff.
    - Started: \(today)
    - Sprint: lead 261221-demo-lead · sprint session 261221-demo-lane (lane A) · worker: 261221-demo-worker · attempt: 1

    ## Ready

    ## Open
    ### B-003 Add a glossary  `P3`
    - Added: 2026-12-01 · source: Steff
    - Done when: (not yet defined)

    ## Blocked

    ## Done
    ### B-001 Set up the chapter outline  `P2`
    - Done: \(today) · evidence: outline committed, eight chapters

    ## Dropped

    """ }
}
