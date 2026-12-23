import Testing
@testable import TabletopKit

@Suite struct RepoFilterTests {
    let a = RepoRef(owner: "CoachSteff", name: "tabletop")
    let b = RepoRef(owner: "CS-Workx", name: "website")
    let c = RepoRef(owner: "CoachSteff", name: "notes")
    var all: [RepoRef] { [a, b, c] }

    @Test func emptyQuerySwitchOffReturnsEverythingInOrder() {
        #expect(RepoFilter.visible(all, query: "", onlyWithBacklog: false, missing: [b]) == [a, b, c])
        #expect(RepoFilter.visible(all, query: "  ", onlyWithBacklog: false, missing: []) == [a, b, c])
    }

    @Test func queryMatchesNameIgnoringCase() {
        #expect(RepoFilter.visible(all, query: "TABLE", onlyWithBacklog: false, missing: []) == [a])
    }

    @Test func queryMatchesOwnerIgnoringCase() {
        #expect(RepoFilter.visible(all, query: "coachsteff", onlyWithBacklog: false, missing: []) == [a, c])
        #expect(RepoFilter.visible(all, query: "cs-work", onlyWithBacklog: false, missing: []) == [b])
    }

    @Test func switchOnHidesOnlyKnownMissing() {
        // c is still loading or failed: it is not in `missing`, so it stays.
        #expect(RepoFilter.visible(all, query: "", onlyWithBacklog: true, missing: [b]) == [a, c])
    }

    @Test func searchFindsHiddenReposToo() {
        #expect(RepoFilter.visible(all, query: "coach", onlyWithBacklog: true, missing: [c]) == [a, c])
        #expect(RepoFilter.visible(all, query: " ", onlyWithBacklog: true, missing: [c]) == [a, b])
    }

    @Test func noMatchGivesEmpty() {
        #expect(RepoFilter.visible(all, query: "zzz", onlyWithBacklog: false, missing: []).isEmpty)
    }

    // MARK: Not followed yet

    @Test func searchOffersMatchesThatAreNotFollowed() {
        #expect(RepoFilter.notFollowed(all, followed: [a], query: "COACH") == [c])
        #expect(RepoFilter.notFollowed(all, followed: all, query: "coach").isEmpty)
    }

    @Test func withoutAQueryNothingIsOffered() {
        #expect(RepoFilter.notFollowed(all, followed: [], query: "").isEmpty)
        #expect(RepoFilter.notFollowed(all, followed: [], query: "  ").isEmpty)
    }

    @Test func sameNameOnAnotherServiceIsAnotherRepo() {
        let onCodeberg = RepoRef(connection: .codeberg, namespace: ["CoachSteff"], name: "tabletop")
        #expect(RepoFilter.notFollowed([a, onCodeberg], followed: [a], query: "tabletop") == [onCodeberg])
    }

    // MARK: Add repos

    let gitLab = Connection(provider: .gitlab, host: "gitlab.com")
    let forgejo = Connection(provider: .forgejo, host: "git.example.org")
    var onCodeberg: RepoRef { RepoRef(connection: .codeberg, namespace: ["steff"], name: "site") }
    var onGitLab: RepoRef { RepoRef(connection: gitLab, namespace: ["group", "sub"], name: "tools") }

    @Test func groupsPerServiceInConnectionOrder() {
        let groups = RepoFilter.groups(available: [onGitLab, a, b, onCodeberg], followed: [a],
                                       connections: [.gitHub, gitLab, .codeberg])
        #expect(groups.map(\.connection) == [.gitHub, gitLab, .codeberg])
        #expect(groups.map(\.repos) == [[a, b].sorted(), [onGitLab], [onCodeberg]])
    }

    @Test func theNewConnectionComesFirst() {
        let groups = RepoFilter.groups(available: [a, onCodeberg, onGitLab], followed: [],
                                       connections: [.gitHub, gitLab, .codeberg], first: .codeberg)
        #expect(groups.map(\.connection) == [.codeberg, .gitHub, gitLab])
    }

    @Test func aConnectedServiceWithoutReposKeepsItsGroupUntilSearched() {
        let connections = [Connection.gitHub, forgejo]
        #expect(RepoFilter.groups(available: [a], followed: [], connections: connections).map(\.repos) == [[a], []])
        #expect(RepoFilter.groups(available: [a], followed: [], connections: connections, query: "table").map(\.repos) == [[a]])
    }

    @Test func aFollowedRepoNoServiceListsCanStillBeUnfollowed() {
        let groups = RepoFilter.groups(available: [onCodeberg], followed: [a, onCodeberg], connections: [.codeberg])
        #expect(groups == [RepoGroup(connection: .gitHub, repos: [a]), RepoGroup(connection: .codeberg, repos: [onCodeberg])])
    }

    @Test func searchRunsAcrossServicesAndDropsTheRest() {
        let groups = RepoFilter.groups(available: [a, b, onCodeberg, onGitLab], followed: [],
                                       connections: [.gitHub, gitLab, .codeberg], query: "SITE")
        #expect(groups == [RepoGroup(connection: .gitHub, repos: [b]), RepoGroup(connection: .codeberg, repos: [onCodeberg])])
        #expect(RepoFilter.groups(available: [a], followed: [], connections: [.gitHub], query: "zzz").isEmpty)
    }

    @Test func onlyAServiceOnItsOwnHostNamesIt() {
        #expect([.gitHub, .codeberg, gitLab, forgejo].map(\.title) == ["GitHub", "Codeberg", "GitLab", "Forgejo · git.example.org"])
        #expect([.gitHub, .codeberg, gitLab, forgejo].map(\.shortTitle) == ["GitHub", "Codeberg", "GitLab", "git.example.org"])
    }

    // MARK: Follow all and Unfollow all

    @Test func followAllCountsOnlyReposNotFollowedYet() {
        let group = RepoGroup(connection: .gitHub, repos: all)
        #expect(group.followAll(true, followed: [b, onCodeberg])?.repos == [a, c])
        #expect(group.followAll(false, followed: [b, onCodeberg])?.repos == [b])
    }

    @Test func nothingToDoGivesNothing() {
        let group = RepoGroup(connection: .gitHub, repos: all)
        #expect(group.followAll(true, followed: all) == nil)
        #expect(group.followAll(false, followed: [onCodeberg]) == nil)
        #expect(RepoGroup(connection: forgejo, repos: []).followAll(true, followed: []) == nil)
    }

    @Test func followingAsksAboveFiveAndUnfollowingAlways() {
        let many = (1...6).map { RepoRef(owner: "demo", name: "repo\($0)") }
        let six = RepoGroup(connection: .gitHub, repos: many)
        #expect(six.followAll(true, followed: [])?.needsConfirmation == true)
        #expect(six.followAll(true, followed: [many[0]])?.needsConfirmation == false)
        #expect(six.followAll(false, followed: [many[0]])?.needsConfirmation == true)
    }

    /// A repo followed while the settings file is being read stays followed: the read merges it in.
    @Test func aFollowDuringAReadSurvives() {
        let before = ["demo/a", "demo/b"], now = ["demo/a", "demo/c"]
        #expect(SharedSettings.merge(base: before, mine: now, theirs: ["demo/a", "demo/b", "demo/d"]) == ["demo/a", "demo/c", "demo/d"])
        #expect(SharedSettings.merge(base: before, mine: before, theirs: ["demo/x"]) == ["demo/x"])
    }
}
