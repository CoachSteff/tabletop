import Foundation
import Testing
@testable import TabletopKit

/// A settings repo that answers the first writes with a conflict, and each read with the next of `reads`.
private actor BusySettings: RepositoryProvider {
    nonisolated let connection = Connection.gitHub
    private var conflicts: Int
    private var reads: [Result<RemoteFile?, RepoError>]
    private(set) var writes: [(text: String, revision: String?)] = []
    private(set) var readCount = 0

    /// The last of `reads` keeps answering.
    init(conflicts: Int, reads: [Result<RemoteFile?, RepoError>]) {
        self.conflicts = conflicts
        self.reads = reads
    }

    func listRepos() async throws -> [RepoRef] { [] }
    func isPrivate(_ repo: RepoRef) async throws -> Bool { true }
    func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? {
        readCount += 1
        return try (reads.count > 1 ? reads.removeFirst() : reads[0]).get()
    }
    func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? { nil }
    func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
        writes.append((text, revision))
        if conflicts > 0 { conflicts -= 1; throw RepoError.conflict }
        return "saved"
    }
}

@Suite struct SettingsWriteTests {
    static let repo = RepoRef(owner: "stub", name: "shared")
    /// Another device followed d and unfollowed b.
    static let newer = RemoteFile(text: #"{"autopilot": {"dev_runner": "studio"}, "repos": ["o/a", "o/d"], "theme": "plaid"}"#, revision: "rev-2")

    /// Followed o/c and unfollowed o/a here since the last sync, when the list was o/a and o/b.
    private func save(to hub: BusySettings) async throws -> (settings: SharedSettings, revision: String) {
        let base = ["o/a", "o/b"], mine = ["o/b", "o/c"]
        return try await SharedSettings(repos: mine).write(to: Self.repo, with: hub, revision: "rev-1", message: "m") {
            SharedSettings.following(mine, since: base, on: $0)
        }
    }

    @Test func aFileThatKeepsConflictingIsWrittenThreeTimes() async throws {
        let hub = BusySettings(conflicts: .max, reads: [.success(Self.newer)])
        let stopped = await #expect(throws: SettingsWriteStopped.self) { try await save(to: hub) }
        #expect(stopped?.reason as? RepoError == .conflict)
        #expect(await hub.writes.count == 3)
        #expect(await hub.readCount == 2)
    }

    @Test func aFailedReadAfterAConflictStopsAtOnce() async throws {
        let hub = BusySettings(conflicts: .max, reads: [.failure(.http(500, "down"))])
        let stopped = await #expect(throws: SettingsWriteStopped.self) { try await save(to: hub) }
        #expect(stopped?.reason as? RepoError == .http(500, "down"))
        #expect(await hub.writes.count == 1)
    }

    @Test func aFileThatNoLongerParsesIsNotWrittenOver() async throws {
        // Only the first write conflicts, so a second one would go through.
        let hub = BusySettings(conflicts: 1, reads: [.success(RemoteFile(text: "{ broken", revision: "rev-2"))])
        let stopped = await #expect(throws: SettingsWriteStopped.self) { try await save(to: hub) }
        #expect(stopped?.reason as? SharedSettingsError == .unreadable)
        #expect(await hub.writes.count == 1)
    }

    @Test func oneConflictMergesBothSidesAndKeepsTheOtherKeys() async throws {
        let hub = BusySettings(conflicts: 1, reads: [.success(Self.newer)])
        let saved = try await save(to: hub)
        #expect(saved.settings.repos == ["o/c", "o/d"] && saved.revision == "saved")
        let writes = await hub.writes
        #expect(writes.map(\.revision) == ["rev-1", "rev-2"])
        let written = try JSONDecoder().decode(JSONValue.self, from: Data(writes[1].text.utf8))
        #expect(written == .object(["autopilot": .object(["dev_runner": .string("studio")]), "theme": .string("plaid"),
                                    "repos": .array([.string("o/c"), .string("o/d")])]))
    }

    @Test func aFileDeletedMeanwhileIsCreatedWithThisDevicesList() async throws {
        let hub = BusySettings(conflicts: 1, reads: [.success(nil)])
        #expect(try await save(to: hub).settings.repos == ["o/b", "o/c"])
        #expect(await hub.writes.last?.revision == nil)
    }

    @Test func anyOtherFailureOfAWriteIsPassedOn() async throws {
        let token = "tok-settings-write"
        var github = GitHubClient(connection: .gitHub, token: token)
        github.session = StubForge.session
        // The stub answers 404 to a write with a revision when it has no such file.
        await #expect(throws: RepoError.notFound) {
            try await SharedSettings().write(to: Self.repo, with: github, revision: "gone", message: "m") { $0 ?? SharedSettings() }
        }
    }

    // MARK: Unsaved follows and unfollows (B-102)

    @Test func withNothingUnsavedTheirListIsTakenOver() {
        // Another device followed o/d and unfollowed o/b.
        let theirs = ["o/d", "o/a"]
        #expect(SharedSettings.refreshed(["o/a", "o/b"], since: ["o/a", "o/b"], on: theirs) == theirs)
    }

    @Test func anUnsavedFollowAndUnfollowSurviveARead() {
        // Followed o/c and unfollowed o/a here; another device followed o/d.
        let list = SharedSettings.refreshed(["o/b", "o/c"], since: ["o/a", "o/b"], on: ["o/a", "o/b", "o/d"])
        #expect(list == ["o/b", "o/c", "o/d"])
        #expect(SharedSettings.isUnsaved(list, since: ["o/a", "o/b", "o/d"]))
    }

    @Test func nothingIsUnsavedOnceTheFileHasTheSameChoices() {
        let list = SharedSettings.refreshed(["o/a", "o/c"], since: ["o/a"], on: ["o/c", "o/a"])
        #expect(!SharedSettings.isUnsaved(list, since: ["o/c", "o/a"]))
    }

    @Test func anIdThatCannotBeReadIsNeitherAnUnfollowNorUnsaved() {
        let synced = ["o/a", "not a repo"]
        #expect(!SharedSettings.isUnsaved(["o/a"], since: synced))
        #expect(SharedSettings.refreshed(["o/a"], since: synced, on: synced + ["o/b"]) == synced + ["o/b"])
        let list = SharedSettings.refreshed(["o/a", "o/c"], since: synced, on: synced)
        #expect(list == ["o/a", "o/c"])
    }

    @Test func orderAndDuplicatesAreNotUnsavedChanges() {
        #expect(!SharedSettings.isUnsaved(["o/b", "o/a"], since: ["o/a", "o/b", "o/a"]))
    }

    @Test func theNextSaveWritesUnsavedChoicesWithTheOtherDevicesChanges() async throws {
        // Unsaved: followed o/c, unfollowed o/a. Read: another device followed o/d. Then o/e is followed here.
        let theirs = ["o/a", "o/b", "o/d"]
        let mine = SharedSettings.refreshed(["o/b", "o/c"], since: ["o/a", "o/b"], on: theirs) + ["o/e"]
        let hub = BusySettings(conflicts: 0, reads: [.success(nil)])
        _ = try await SharedSettings(repos: mine).write(to: Self.repo, with: hub, revision: "rev-2", message: "m") {
            SharedSettings.following(mine, since: theirs, on: $0)
        }
        #expect(try SharedSettings(json: #require(await hub.writes.last).text).repos == ["o/b", "o/c", "o/d", "o/e"])
    }

    // MARK: Saving again after a read (B-107)

    @Test func anUnsavedChangeIsSavedAfterAReadOfTheFile() {
        let file = SharedSettings(repos: ["o/a", "o/b"])
        // A follow and an unfollow that are not in the file, whether or not a save failed for them.
        #expect(SharedSettings.savesAgain(["o/a", "o/b", "o/c"], on: file, saveFailed: true))
        #expect(SharedSettings.savesAgain(["o/a"], on: file, saveFailed: false))
    }

    @Test func nothingPendingWritesNothing() {
        let file = SharedSettings(repos: ["o/b", "o/a"])
        #expect(!SharedSettings.savesAgain(["o/a", "o/b"], on: file, saveFailed: true))
        #expect(!SharedSettings.savesAgain([], on: nil, saveFailed: true))
    }

    @Test func aMissingFileIsOnlyCreatedForASaveThatFailed() {
        #expect(!SharedSettings.savesAgain(["o/a"], on: nil, saveFailed: false))
        #expect(SharedSettings.savesAgain(["o/a"], on: nil, saveFailed: true))
    }

    // MARK: Entries this version cannot read (B-108)

    /// A newer app's entries under both keys, next to one repo of each kind.
    static let unread = #"{"repos": ["o/a", "a/b/c"], "otherRepos": ["gitlab:gitlab.com/o/n", "future:thing"], "theme": "plaid"}"#

    private static func lists(_ json: String) throws -> (repos: [String], others: [String]) {
        struct File: Decodable { var repos: [String]; var otherRepos: [String]? }
        let file = try JSONDecoder().decode(File.self, from: Data(json.utf8))
        return (file.repos, file.otherRepos ?? [])
    }

    @Test func anUnreadableEntryIsNeverARepo() throws {
        #expect(try SharedSettings(json: Self.unread).repos == ["o/a", "gitlab:gitlab.com/o/n"])
    }

    @Test func anUnreadableEntrySurvivesAFollowAndAnUnfollowUnderItsKey() throws {
        var settings = try SharedSettings(json: Self.unread)
        settings.repos = ["o/b"]
        let written = try Self.lists(settings.json)
        #expect(written.repos == ["o/b", "a/b/c"] && written.others == ["future:thing"])
        // Read again, as after a relaunch, and unfollow everything.
        var again = try SharedSettings(json: settings.json)
        again.repos = []
        let last = try Self.lists(again.json)
        #expect(last.repos == ["a/b/c"] && last.others == ["future:thing"])
    }

    @Test func anUnreadableEntrySurvivesAConflict() async throws {
        // The base as an older version of this app stored it, unreadable entry and all.
        let base = ["o/a", "future:thing"], mine = ["o/a", "o/c"]
        let newer = #"{"repos": ["o/a", "o/d", "new/er/one"], "otherRepos": ["future:thing"]}"#
        let hub = BusySettings(conflicts: 1, reads: [.success(RemoteFile(text: newer, revision: "rev-2"))])
        _ = try await SharedSettings(json: Self.unread).write(to: Self.repo, with: hub, revision: "rev-1", message: "m") {
            SharedSettings.following(mine, since: base, on: $0)
        }
        let written = try Self.lists(try #require(await hub.writes.last).text)
        #expect(written.repos == ["o/a", "o/c", "o/d", "new/er/one"] && written.others == ["future:thing"])
    }

    @Test func theRetrySavesOnTheFileJustReadWithItsUnreadableEntries() throws {
        var file = try SharedSettings(json: Self.unread)
        #expect(SharedSettings.savesAgain(["o/a", "gitlab:gitlab.com/o/n", "o/z"], on: file, saveFailed: true))
        #expect(!SharedSettings.savesAgain(["o/a", "gitlab:gitlab.com/o/n"], on: file, saveFailed: true))
        file.repos = ["o/a", "o/z"]
        #expect(try Self.lists(file.json).others == ["future:thing"])
    }

    // MARK: Pause everywhere (B-101)

    static let pause = AutopilotPause.pause(reason: "paused everywhere from Mac", at: "2026-12-22T17:00:00+01:00", by: "steff")

    private func savePause(to hub: BusySettings) async throws -> (settings: SharedSettings, revision: String) {
        try await SharedSettings.pausing(Self.pause, on: SharedSettings(json: AutopilotPauseTests.settingsJSON))
            .write(to: Self.repo, with: hub, revision: "rev-1", message: "m") { try SharedSettings.pausing(Self.pause, on: $0) }
    }

    @Test func aPauseThatKeepsConflictingIsWrittenThreeTimes() async throws {
        let hub = BusySettings(conflicts: .max, reads: [.success(RemoteFile(text: AutopilotPauseTests.settingsJSON, revision: "rev-2"))])
        let stopped = await #expect(throws: SettingsWriteStopped.self) { try await savePause(to: hub) }
        #expect(stopped?.reason as? RepoError == .conflict)
        #expect(await hub.writes.count == 3)
    }

    @Test func aPauseIsNotWrittenOverAFileThatCannotBeUsed() async throws {
        let unread = BusySettings(conflicts: 1, reads: [.failure(.rateLimited)])
        #expect(await #expect(throws: SettingsWriteStopped.self) { try await savePause(to: unread) }?.reason as? RepoError == .rateLimited)
        #expect(await unread.writes.count == 1)
        let broken = BusySettings(conflicts: 1, reads: [.success(RemoteFile(text: #"{"repos": 3}"#, revision: "rev-2"))])
        #expect(await #expect(throws: SettingsWriteStopped.self) { try await savePause(to: broken) }?.reason as? SharedSettingsError == .badRepos)
        #expect(await broken.writes.count == 1)
    }

    @Test func aPauseAfterOneConflictKeepsTheNewerFile() async throws {
        let newer = AutopilotPauseTests.settingsJSON
            .replacingOccurrences(of: "CS-Workx/website", with: "CS-Workx/newer")
            .replacingOccurrences(of: #""size": 3"#, with: #""size": 4"#)
        let hub = BusySettings(conflicts: 1, reads: [.success(RemoteFile(text: newer, revision: "rev-2"))])
        let saved = try await savePause(to: hub)
        #expect(saved.settings.repos == ["CoachSteff/tabletop", "CS-Workx/newer", "gitlab:gitlab.com/steff/notes"])
        guard case .valid(let g) = saved.settings.autopilot else { Issue.record("not valid"); return }
        #expect(g.paused && g.pausedReason == "paused everywhere from Mac")
        let written = try #require(await hub.writes.last)
        #expect(written.revision == "rev-2")
        #expect(try AutopilotPauseTests.withoutPause(AutopilotPauseTests.decoded(written.text))
            == AutopilotPauseTests.withoutPause(AutopilotPauseTests.decoded(newer)))
    }
}

/// Which repo the settings file goes to (B-158): the default pick, and nothing written where others can read it.
@Suite struct SettingsRepoVisibilityTests {
    @Test func theDefaultSettingsRepoIsTabletopSettingsAndNeverTabletop() {
        let tabletop = RepoRef(owner: "o", name: "tabletop"), settings = RepoRef(owner: "o", name: "tabletop-settings")
        #expect(SharedSettings.defaultRepo(among: [tabletop, settings]) == settings)
        #expect(SharedSettings.defaultRepo(among: [tabletop]) == nil)
    }

    private func save(to name: String, token: String) async throws {
        var github = GitHubClient(connection: .gitHub, token: token)
        github.session = StubForge.session
        _ = try await SharedSettings(repos: ["o/a"]).write(to: RepoRef(owner: "stub", name: name), with: github, revision: nil, message: "m") {
            $0 ?? SharedSettings()
        }
    }

    @Test func aPublicRepoIsRefusedWithNothingWritten() async throws {
        await #expect(throws: SettingsRepoError.notPrivate(repo: "stub/public")) { try await save(to: "public", token: "tok-public") }
        #expect(StubForge.requests { $0.authorization == "Bearer tok-public" }.map(\.method) == ["GET"])
        #expect(StubForge.file(token: "tok-public", path: SharedSettings.path) == nil)
    }

    @Test func aPrivateRepoIsWritten() async throws {
        try await save(to: "shared", token: "tok-private")
        #expect(StubForge.file(token: "tok-private", path: SharedSettings.path) != nil)
    }

    @Test func aRepoOfUnknownVisibilityIsNotWritten() async throws {
        await #expect(throws: SettingsRepoError.visibilityUnknown(repo: "stub/silent")) { try await save(to: "silent", token: "tok-silent") }
        #expect(StubForge.file(token: "tok-silent", path: SharedSettings.path) == nil)
    }

    /// Offline, a rate limit or a lost repo: the request's own error comes through and nothing is written.
    @Test func aFailedVisibilityRequestWritesNothing() async throws {
        let hub = Unreachable()
        await #expect(throws: RepoError.rateLimited) {
            try await SharedSettings().write(to: SettingsWriteTests.repo, with: hub, revision: nil, message: "m") { $0 ?? SharedSettings() }
        }
        #expect(await hub.writes == 0)
    }

    @Test(arguments: [("private", true), ("internal", false), ("public", false)])
    func gitLabCountsOnlyPrivate(visibility: String, expected: Bool) async throws {
        var lab = GitLabClient(token: "tok-visibility-\(visibility)")
        lab.session = StubLab.session
        #expect(try await lab.isPrivate(RepoRef(id: "gitlab:gitlab.com/stub/shared")!) == expected)
    }

    @Test(arguments: [true, false])
    func forgejoReadsItsPrivateFlag(flag: Bool) async throws {
        var forge = ForgejoClient(token: "tok-visibility-\(flag)")
        forge.session = StubForgejo.session
        #expect(try await forge.isPrivate(RepoRef(id: "forgejo:codeberg.org/stub/shared")!) == flag)
    }
}

private actor Unreachable: RepositoryProvider {
    nonisolated let connection = Connection.gitHub
    private(set) var writes = 0
    func isPrivate(_ repo: RepoRef) async throws -> Bool { throw RepoError.rateLimited }
    func listRepos() async throws -> [RepoRef] { [] }
    func readFile(_ repo: RepoRef, path: String) async throws -> RemoteFile? { nil }
    func listDirectory(_ repo: RepoRef, path: String) async throws -> [DirectoryEntry]? { nil }
    func writeFile(_ repo: RepoRef, path: String, text: String, revision: String?, message: String) async throws -> String {
        writes += 1
        return "saved"
    }
}
