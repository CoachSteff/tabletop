import Foundation
import Testing
@testable import TabletopKit

/// Fixtures: the demo-style backlog below, with B-004 turned into a question for Steff where a test needs it.
@Suite struct NeedsYouNotifierTests {
    let site = RepoRef(owner: "demo", name: "website")
    let app = RepoRef(owner: "CoachSteff", name: "tabletop")
    let start = Date(timeIntervalSince1970: 1_798_000_000)

    static let backlog = """
    ---
    title: Backlog — website
    project: website
    next_id: 5
    ---

    ## Blocked
    ### B-003 Choose the domain  `P1`
    - Done when: the site answers on the chosen domain.
    - Waiting on: Steff, .be or .com for the main address?

    ### B-004 Add the client logos  `P3`
    - Done when: the home page shows the six client logos.
    - Waiting on: Hans, the signed approvals from the clients.

    ## Done

    """

    /// B-004 now waits on Steff.
    static var asked: String {
        backlog.replacingOccurrences(of: "Waiting on: Hans, the signed approvals from the clients.",
                                     with: "Waiting on: Steff, show the logos before the approvals?")
    }

    func needs(_ text: String, extra: [(repo: RepoRef, document: BacklogDocument)] = []) -> [WaitingQuestion] {
        AutopilotOverview([(site, BacklogDocument(parsing: text))] + extra, now: start, name: "Steff").needsYou
    }

    func at(minutes: Double) -> Date { start.addingTimeInterval(minutes * 60) }

    /// A throwaway defaults suite. Its plist goes to the temporary folder, not ~/Library/Preferences, and the test deletes it with defer.
    func tempSuite() throws -> (UserDefaults, URL) {
        let plist = FileManager.default.temporaryDirectory.appendingPathComponent("NeedsYouNotifierTests-\(UUID().uuidString).plist")
        return (try #require(UserDefaults(suiteName: String(plist.path.dropLast(".plist".count)))), plist)
    }

    @Test func switchingOnCountsWhatWaitsAsSeen() {
        var n = NeedsYouNotifier.baseline(needs(Self.backlog), checked: [site], at: start)
        #expect(n.seen == ["demo/website#B-003"])
        #expect(n.update(needs(Self.backlog), checked: [site], at: at(minutes: 5)).isEmpty)
    }

    @Test func aNewQuestionNotifiesOnceWithItsContent() throws {
        var n = NeedsYouNotifier.baseline(needs(Self.backlog), checked: [site], at: start)
        let fresh = n.update(needs(Self.asked), checked: [site], at: at(minutes: 5))
        #expect(fresh.map(\.id) == ["demo/website#B-004"])
        let q = try #require(fresh.first)
        #expect(NeedsYouNotifier.title(q) == "website: B-004 Add the client logos")
        #expect(q.question == "show the logos before the approvals?")
        #expect(NeedsYouNotifier.identifier(q) == "needs-you:demo/website#B-004")
        #expect(n.update(needs(Self.asked), checked: [site], at: at(minutes: 10)).isEmpty)
        #expect(n.update(needs(Self.asked), checked: [site], at: at(minutes: 15)).isEmpty)
    }

    @Test func seenSurvivesARelaunch() throws {
        let (defaults, plist) = try tempSuite()
        defer { try? FileManager.default.removeItem(at: plist) }
        var n = NeedsYouNotifier.baseline(needs(Self.backlog), checked: [site], at: start)
        #expect(n.update(needs(Self.asked), checked: [site], at: at(minutes: 5)).count == 1)
        n.save(to: defaults)

        #expect(defaults.stringArray(forKey: NeedsYouNotifier.seenKey) == ["demo/website", "demo/website#B-003", "demo/website#B-004"])
        var relaunched = try #require(NeedsYouNotifier.load(from: defaults))
        #expect(relaunched.seen == ["demo/website#B-003", "demo/website#B-004"])
        #expect(relaunched.known == ["demo/website"])
        #expect(relaunched.isDue(at: at(minutes: 6)))
        #expect(relaunched.update(needs(Self.asked), checked: [site], at: at(minutes: 6)).isEmpty)
    }

    @Test func aQuestionThatLeavesAndComesBackNotifiesAgain() {
        var n = NeedsYouNotifier.baseline(needs(Self.asked), checked: [site], at: start)
        #expect(n.update(needs(Self.backlog), checked: [site], at: at(minutes: 5)).isEmpty)
        #expect(n.update(needs(Self.asked), checked: [site], at: at(minutes: 10)).map(\.itemID) == ["B-004"])
    }

    @Test func aRepoThatFailedToLoadKeepsItsSeenQuestions() {
        var n = NeedsYouNotifier.baseline(needs(Self.asked), checked: [site], at: start)
        // The site's backlog did not load this time: nothing of it is forgotten.
        #expect(n.update([], checked: [], at: at(minutes: 5)).isEmpty)
        #expect(n.seen.count == 2)
        #expect(n.update(needs(Self.asked), checked: [site], at: at(minutes: 10)).isEmpty)
    }

    @Test func questionsAreKeyedByRepoAndItem() {
        let before = (repo: app, document: BacklogDocument(parsing: Self.backlog))
        let after = (repo: app, document: BacklogDocument(parsing: Self.asked))
        var n = NeedsYouNotifier.baseline(needs(Self.asked, extra: [before]), checked: [site, app], at: start)
        // B-004 is seen in the site; the same id in another repo is a new question.
        let fresh = n.update(needs(Self.asked, extra: [after]), checked: [site, app], at: at(minutes: 5))
        #expect(fresh.map(\.id) == ["CoachSteff/tabletop#B-004"])
    }

    @Test func aRepoCheckedForTheFirstTimeDoesNotFlood() {
        let late = (repo: app, document: BacklogDocument(parsing: Self.asked))
        // Switched on while the app's backlog had not loaded yet, or followed later.
        var n = NeedsYouNotifier.baseline(needs(Self.backlog), checked: [site], at: start)
        #expect(n.update(needs(Self.backlog, extra: [late]), checked: [site, app], at: at(minutes: 5)).isEmpty)
        #expect(n.known == ["demo/website", "CoachSteff/tabletop"])
        // From then on it notifies like any other repo.
        #expect(n.update(needs(Self.asked, extra: [late]), checked: [site, app], at: at(minutes: 10)).map(\.id) == ["demo/website#B-004"])
    }

    @Test func checksEveryFiveMinutes() {
        #expect(NeedsYouNotifier.interval == 300)
        var n = NeedsYouNotifier()
        #expect(n.isDue(at: start))
        #expect(NeedsYouNotifier.baseline([], checked: [], at: start).nextCheck(after: start) == at(minutes: 5))
        #expect(n.nextCheck(after: start) == start)
        _ = n.update([], checked: [site], at: start)
        #expect(!n.isDue(at: at(minutes: 4.99)))
        #expect(n.isDue(at: at(minutes: 5)))
        #expect(n.nextCheck(after: at(minutes: 1)) == at(minutes: 5))
        #expect(n.nextCheck(after: at(minutes: 7)) == at(minutes: 7))
        #expect(!n.isDue(at: at(minutes: 1), interval: 120) && n.isDue(at: at(minutes: 2), interval: 120))
    }

    @Test func switchingOffLeavesNothingBehind() throws {
        let (defaults, plist) = try tempSuite()
        defer { try? FileManager.default.removeItem(at: plist) }
        NeedsYouNotifier.baseline(needs(Self.asked), checked: [site], at: start).save(to: defaults)
        #expect(defaults.object(forKey: NeedsYouNotifier.seenKey) != nil)
        NeedsYouNotifier.forget(in: defaults)
        #expect(defaults.object(forKey: NeedsYouNotifier.seenKey) == nil)
        #expect(NeedsYouNotifier.load(from: defaults) == nil)
    }

    @Test func aClickFindsItsItem() throws {
        let q = WaitingQuestion(repo: RepoRef(id: "gitlab:gitlab.com/team/sub/app")!, itemID: "B-7", title: "T", question: "Q")
        let info: [AnyHashable: Any] = NeedsYouNotifier.userInfo(q)
        let target = try #require(NeedsYouNotifier.target(info))
        #expect(target.repo == q.repo && target.itemID == "B-7")
        #expect(NeedsYouNotifier.target(["repo": "demo/website"]) == nil)
        #expect(NeedsYouNotifier.target([:]) == nil)
    }

    // MARK: A change of name (B-151)

    /// B-003 and B-004 wait on Hans, B-009 of another repo on Steff.
    static var hans: String {
        asked.replacingOccurrences(of: "Waiting on: Steff,", with: "Waiting on: Hans,")
    }

    /// And then B-005 starts waiting on Hans.
    static var hansAskedAgain: String {
        hans.replacingOccurrences(of: "## Done", with: """
        ### B-005 Pick a font  `P2`
        - Done when: the font is set.
        - Waiting on: Hans, serif or sans?

        ## Done
        """)
    }

    func needs(_ text: String, name: String) -> [WaitingQuestion] {
        AutopilotOverview([(site, BacklogDocument(parsing: text))], now: start, name: name).needsYou
    }

    @MainActor @Test func aChangedNameDoesNotNotifyWhatAlreadyWaited() throws {
        let (defaults, plist) = try tempSuite()
        defer { try? FileManager.default.removeItem(at: plist) }
        let poster = Recorder()
        let s = NeedsYouSwitch(defaults: defaults, poster: poster)
        s.switchOn([], checked: [site], at: start)

        // Typed letter by letter, with a check landing halfway.
        s.nameChanged(from: "Steff", to: "Han")
        s.check(needs(Self.hans, name: "Han"), checked: [site], at: at(minutes: 1))
        s.nameChanged(from: "Han", to: "Hans")
        #expect(needs(Self.hans, name: "Hans").count == 2)
        #expect(s.check(needs(Self.hans, name: "Hans"), checked: [site], at: at(minutes: 5)).isEmpty)
        #expect(s.check(needs(Self.hansAskedAgain, name: "Hans"), checked: [site], at: at(minutes: 10)).map(\.itemID) == ["B-005"])
        #expect(poster.posted == ["needs-you:demo/website#B-005"])
    }

    @MainActor @Test func aChangedNameSurvivesARelaunch() throws {
        let (defaults, plist) = try tempSuite()
        defer { try? FileManager.default.removeItem(at: plist) }
        let poster = Recorder()
        let s = NeedsYouSwitch(defaults: defaults, poster: poster)
        s.switchOn(needs(Self.hans, name: "Steff"), checked: [site], at: start)
        s.nameChanged(from: "Steff", to: "Hans")

        let relaunched = NeedsYouSwitch(defaults: defaults, poster: poster)
        #expect(relaunched.check(needs(Self.hans, name: "Hans"), checked: [site], at: at(minutes: 5)).isEmpty)
        #expect(poster.posted.isEmpty)
    }

    @MainActor @Test func aNameBlankedAndFilledInAgainDoesNotFlood() throws {
        let (defaults, plist) = try tempSuite()
        defer { try? FileManager.default.removeItem(at: plist) }
        let poster = Recorder()
        let s = NeedsYouSwitch(defaults: defaults, poster: poster)
        s.switchOn(needs(Self.asked), checked: [site], at: start)
        s.nameChanged(from: "Steff", to: "")
        #expect(s.check(needs(Self.asked, name: ""), checked: [site], at: at(minutes: 5)).isEmpty)
        s.nameChanged(from: "", to: "Steff")
        #expect(s.check(needs(Self.asked), checked: [site], at: at(minutes: 10)).isEmpty)
        #expect(poster.posted.isEmpty)
    }

    @MainActor @Test func aNameThatMatchesTheSameChangesNothing() throws {
        let (defaults, plist) = try tempSuite()
        defer { try? FileManager.default.removeItem(at: plist) }
        let s = NeedsYouSwitch(defaults: defaults, poster: Recorder())
        s.switchOn(needs(Self.backlog), checked: [site], at: start)
        s.nameChanged(from: "Steff", to: " steff ")
        #expect(s.check(needs(Self.asked), checked: [site], at: at(minutes: 5)).map(\.itemID) == ["B-004"])
    }

    @MainActor @Test func aChangedNameWhileOffKeepsNothing() throws {
        let (defaults, plist) = try tempSuite()
        defer { try? FileManager.default.removeItem(at: plist) }
        let s = NeedsYouSwitch(defaults: defaults, poster: Recorder())
        s.nameChanged(from: "Steff", to: "Hans")
        #expect(!s.isOn)
        #expect(defaults.object(forKey: NeedsYouNotifier.seenKey) == nil)
    }

    // MARK: The setting

    @MainActor final class Recorder: NeedsYouPoster {
        var posted: [String] = []
        var removed = 0
        func post(_ question: WaitingQuestion) { posted.append(NeedsYouNotifier.identifier(question)) }
        func removeAll() { removed += 1; posted = [] }
    }

    @MainActor @Test func theSettingFromOnToOff() throws {
        let (defaults, plist) = try tempSuite()
        defer { try? FileManager.default.removeItem(at: plist) }
        let poster = Recorder()
        let off = NeedsYouSwitch(defaults: defaults, poster: poster)
        #expect(!off.isOn && off.nextCheck(after: start) == nil)
        #expect(off.check(needs(Self.asked), checked: [site], at: start).isEmpty)

        off.switchOn(needs(Self.backlog), checked: [site], at: start)
        #expect(defaults.bool(forKey: NeedsYouSwitch.settingKey))
        #expect(off.nextCheck(after: at(minutes: 1)) == at(minutes: 5))
        off.check(needs(Self.asked), checked: [site], at: at(minutes: 5))
        #expect(poster.posted == ["needs-you:demo/website#B-004"])

        // A relaunch reads the setting and the seen set back: B-004 does not come again.
        let relaunched = NeedsYouSwitch(defaults: defaults, poster: poster)
        #expect(relaunched.isOn)
        #expect(relaunched.check(needs(Self.asked), checked: [site], at: at(minutes: 6)).isEmpty)
        #expect(poster.posted.count == 1)

        relaunched.switchOff()
        #expect(poster.removed == 1 && poster.posted.isEmpty)
        #expect(relaunched.nextCheck(after: at(minutes: 7)) == nil)
        #expect(defaults.object(forKey: NeedsYouSwitch.settingKey) == nil)
        #expect(defaults.object(forKey: NeedsYouNotifier.seenKey) == nil)
        #expect(relaunched.check(needs(Self.backlog), checked: [site], at: at(minutes: 8)).isEmpty)
        #expect(relaunched.check(needs(Self.asked), checked: [site], at: at(minutes: 9)).isEmpty)
        #expect(!NeedsYouSwitch(defaults: defaults, poster: poster).isOn)
    }

    @MainActor @Test func anInjectedIntervalPacesTheChecks() throws {
        let (defaults, plist) = try tempSuite()
        defer { try? FileManager.default.removeItem(at: plist) }
        let s = NeedsYouSwitch(defaults: defaults, poster: Recorder(), interval: 60)
        s.switchOn([], checked: [site], at: start)
        #expect(s.nextCheck(after: start) == at(minutes: 1))
    }
}
