import Foundation
import Testing
@testable import TabletopKit

/// A BACKLOG.md that is no backlog is never parsed as an empty one (B-068).
@Suite struct UnreadableBacklogTests {
    static let backlog = """
    ---
    title: Backlog — demo
    next_id: 3
    ---

    ## Doing

    ## Ready

    ### B-001 First  `P2`
    - Done when: it works

    ### B-002 Second  `P3`
    - Done when: it works too

    ## Done

    """

    /// What tabletop@546ea72 did: the whole file saved as one JSON string, with literal \n in it.
    static var asJSONString: String {
        String(decoding: try! JSONEncoder().encode(backlog), as: UTF8.self)
    }

    static let foreignSections = "# Plan\n\n## Ideas\n\n### B-001 Not one of ours\n- a\n\n## Later\n- b, see B-002\n"

    func isReadable(_ text: String) -> Bool {
        if case .readable = NativeBacklog(RemoteFile(text: text, revision: "r")) { true } else { false }
    }

    @Test func aFileSavedAsOneJSONStringIsUnreadable() {
        #expect(Self.asJSONString.contains(#"\n## Ready\n"#) && !Self.asJSONString.contains("\n"))
        #expect(NativeBacklog(RemoteFile(text: Self.asJSONString, revision: "r1"))
            == .unreadable(UnreadableBacklog(text: Self.asJSONString, revision: "r1")))
    }

    @Test(arguments: ["Just some notes.\n\nAnd more.\n", "# Backlog\n- a\n- b\n", foreignSections, "## doing\n", "---\ntitle: never closed\n"])
    func proseAndForeignSectionsAreUnreadable(_ text: String) {
        #expect(!isReadable(text))
    }

    @Test(arguments: ["", "\n", "  \n\t\n\n", "---\ntitle: x\n---\n", "## Ready\n", "Intro\n\n## Ideas\n\n## Done\n", "---\r\ntitle: x\r\n---\r\n", backlog])
    func blankFrontmatterOrOneKnownSectionStaysReadable(_ text: String) {
        #expect(isReadable(text))
    }

    @Test func everyFixtureStaysReadable() throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures")
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).filter { $0.pathExtension == "md" }
        #expect(files.count >= 4)
        for file in files { #expect(isReadable(try String(contentsOf: file, encoding: .utf8)), "\(file.lastPathComponent)") }
    }

    @Test(arguments: [asJSONString, "Just some notes.\n\n\nAnd more, no line end", foreignSections, "a\r\nb\r\n", "---\ntitle: never closed\n"])
    func keepingTheTextKeepsEveryLine(_ text: String) throws {
        let doc = try UnreadableBacklog(text: text, revision: "r").keepingText(project: "demo", date: "2026-12-22")
        let written = doc.text
        var original = text.replacingOccurrences(of: "\r\n", with: "\n")
        if !original.hasSuffix("\n") { original += "\n" }
        #expect(written.contains("\n" + original))
        // It opens again as a backlog with the six sections in order, written back as it is.
        let back = BacklogDocument(parsing: written)
        #expect(back.isRecognisable && back.text == written)
        #expect(back.sections.compactMap(\.kind) == SectionKind.allCases)
        #expect(back.meta("project") == "demo" && back.meta("last_groomed") == "2026-12-22")
    }

    @Test func numberingAfterKeepingTheTextSkipsWhatTheTextUses() throws {
        let doc = try UnreadableBacklog(text: Self.asJSONString, revision: "r").keepingText(project: "demo", date: "2026-12-22")
        #expect(doc.nextID == 3 && doc.meta("next_id") == "3")
        #expect(try UnreadableBacklog(text: Self.foreignSections, revision: "r").keepingText(project: "d", date: "2026-12-22").nextID == 3)
    }

    // MARK: IDs

    @Test(arguments: [
        ("See B-001 above.\n\n## Ready\n", 2),
        ("## Ready\n\n### B-001 One\n- Notes: like B-2 and B-0003\n", 4),
        ("## Ideas\n\n#### B-001: other shape\n\n## Ready\n", 2),
        ("## Ready\n\n### B-004 One\n- Notes: started as B-20261222\n", 5),
        ("---\nnext_id: 7\n---\n\nB-007, B-008 and B-010 live elsewhere.\n\n## Ready\n", 9),
        ("a\\n### B-001 in a string\n\n## Ready\n", 2),
    ])
    func theNextIDIsFreeEverywhereInTheFile(_ text: String, _ expected: Int) {
        #expect(BacklogDocument(parsing: text).nextID == expected)
    }

    @Test func anIDGivenWhileMergingIsFreeInTheNewerFile() throws {
        var session = EditSession(base: BacklogDocument(parsing: "## Ready\n\n## Open\n"), sha: "1")
        #expect(session.nextID == "B-001")
        for title in ["Mine", "Mine too"] {
            try session.perform(.add(id: session.nextID, title: title, priority: .p2, doneWhen: "ok", notes: nil, source: "app", date: "2026-12-22"))
        }
        try session.perform(.setPriority(id: "B-002", priority: .p1))
        let remote = BacklogDocument(parsing: "## Ready\n\n### B-001 Theirs\n- Notes: replaces B-002, unlike B-900\n\n## Open\n")
        #expect(session.rebase(onto: remote, sha: "2", keepTheirs: []).isEmpty)
        #expect(session.current.items(in: .ready).map(\.id) == ["B-001", "B-003", "B-004"])
        #expect(session.current.item("B-004")?.priority == .p1 && session.nextID == "B-005")
        #expect(session.current.meta("next_id") == "5")
    }

    // MARK: Loading

    @Test func loadingTellsThemApartWithoutWriting() async throws {
        let repo = RepoRef(owner: "steff", name: "demo")
        func load(_ text: String?) async throws -> (LoadedBacklog, [String]) {
            let provider = MemoryProvider(files: text.map { ["BACKLOG.md": $0] } ?? [:])
            return (try await BacklogLoader(provider).load(repo), provider.log.writes)
        }
        let good = try await load(Self.backlog), bad = try await load(Self.asJSONString), none = try await load(nil)
        #expect(good.0 == .native(BacklogDocument(parsing: Self.backlog), revision: "r-BACKLOG.md", upstream: nil))
        #expect(bad.0 == .unreadable(UnreadableBacklog(text: Self.asJSONString, revision: "r-BACKLOG.md"), upstream: nil))
        #expect(none.0 == .missing)
        #expect(good.1 + bad.1 + none.1 == [])
    }
}

@Test(arguments: [
    ("steff/tabletop", "BACKLOG.md", false, "https://github.com/steff/tabletop/blob/HEAD/BACKLOG.md"),
    ("steff/tabletop", "my plans/back#log", true, "https://github.com/steff/tabletop/tree/HEAD/my%20plans/back%23log"),
    ("forgejo:example.org:8443%2Fgit/steff/tabletop", ".backlog", true, "https://example.org:8443/git/steff/tabletop/src/HEAD/.backlog"),
    ("gitlab:gitlab.com/a/b/c", "BACKLOG.md", false, "https://gitlab.com/a/b/c/-/blob/HEAD/BACKLOG.md"),
    ("gitlab:gitlab.com/a/b/c", "backlog", true, "https://gitlab.com/a/b/c/-/tree/HEAD/backlog"),
])
func filesAndFoldersHaveAnAddressOnTheirService(_ id: String, _ path: String, _ folder: Bool, _ url: String) throws {
    #expect(try #require(RepoRef(id: id)).webURL(path: path, isDirectory: folder)?.absoluteString == url)
}

/// A repo in memory that logs every call.
struct MemoryProvider: RepositoryProvider {
    final class Log: @unchecked Sendable {
        private let lock = NSLock()
        private var entries: [String] = []
        func add(_ entry: String) { lock.withLock { entries.append(entry) } }
        var all: [String] { lock.withLock { entries } }
        var writes: [String] { all.filter { $0.hasPrefix("write ") } }
    }
    var connection = Connection.gitHub
    var files: [String: String]
    var listingError: RepoError?
    let log = Log()

    func listRepos() async throws -> [RepoRef] { [] }
    func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? {
        log.add("read \(path)")
        return files[path].map { RemoteFile(text: $0, revision: "r-\(path)") }
    }
    func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? {
        log.add("list \(path)")
        if let listingError { throw listingError }
        let prefix = path.isEmpty ? "" : path + "/"
        let below = files.keys.filter { $0.hasPrefix(prefix) }.map { $0.dropFirst(prefix.count).split(separator: "/") }
        guard !below.isEmpty else { return nil }
        let kinds = Dictionary(below.map { (String($0[0]), $0.count > 1 ? DirectoryEntry.Kind.directory : .file) }, uniquingKeysWith: { a, _ in a })
        return kinds.map { DirectoryEntry(name: $0.key, kind: $0.value) }.sorted { $0.name < $1.name }
    }
    func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
        log.add("write \(path)")
        return "w"
    }
}
