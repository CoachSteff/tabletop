import Testing
@testable import TabletopKit

@Suite struct WaitingStatusTests {
    let a = RepoRef(owner: "CoachSteff", name: "tabletop")
    let b = RepoRef(owner: "CS-Workx", name: "website")
    let c = RepoRef(owner: "CoachSteff", name: "notes")
    let d = RepoRef(owner: "CS-Workx", name: "handbook")

    @Test func allClearOnlyWhenEveryRepoIsChecked() {
        let status = WaitingStatus([(a, .checked), (b, .checked)])
        #expect(status.allChecked)
        #expect(status.screen(hasQuestions: false) == .allClear)
        #expect(status.screen(hasQuestions: true) == .list)
    }

    @Test func nothingFollowedIsAllClear() {
        #expect(WaitingStatus([]).screen(hasQuestions: false) == .allClear)
    }

    @Test func pendingIsNeverAllClear() {
        let status = WaitingStatus([(a, .checked), (b, .pending), (c, .pending)])
        #expect(!status.allChecked)
        #expect(status.pending == 2)
        #expect(status.failures.isEmpty)
        #expect(status.screen(hasQuestions: false) == .loading)
        #expect(status.screen(hasQuestions: true) == .list)
    }

    @Test func failedShowsTheListAlsoWithoutQuestions() {
        let status = WaitingStatus([(a, .checked), (b, .failed("Offline"))])
        #expect(!status.allChecked)
        #expect(status.failures == [.init(reason: "Offline", repos: [b])])
        #expect(status.screen(hasQuestions: false) == .list)
        #expect(status.screen(hasQuestions: true) == .list)
    }

    @Test func pendingAndFailedTogether() {
        let status = WaitingStatus([(a, .pending), (b, .failed("Offline")), (c, .checked)])
        #expect(status.pending == 1)
        #expect(status.failedRepos == [b])
        #expect(status.screen(hasQuestions: false) == .list)
    }

    @Test func oneReasonForAllIsOneGroup() {
        let status = WaitingStatus([a, b, c].map { ($0, .failed("Offline")) })
        #expect(status.failures == [.init(reason: "Offline", repos: [a, b, c])])
    }

    @Test func badgeSaysWhenThereMayBeMore() {
        let complete = WaitingStatus([(a, .checked)])
        #expect(complete.badge(questions: 0) == nil)
        #expect(complete.badge(questions: 3) == "3")
        for check in [RepoCheck.pending, .failed("Offline")] {
            let incomplete = WaitingStatus([(a, .checked), (b, check)])
            #expect(incomplete.badge(questions: 0) == "?")
            #expect(incomplete.badge(questions: 3) == "3+")
        }
    }

    @Test func differentReasonsKeepTheirOwnReposInOrder() {
        let status = WaitingStatus([(a, .failed("Offline")), (b, .failed("Not found")), (c, .failed("Offline")), (d, .failed(nil))])
        #expect(status.failures == [
            .init(reason: "Offline", repos: [a, c]),
            .init(reason: "Not found", repos: [b]),
            .init(reason: nil, repos: [d]),
        ])
        #expect(status.failedRepos == [a, c, b, d])
    }
}

/// Reading a loaded backlog again (B-104).
@Suite struct RechecksTests {
    let a = RepoRef(owner: "CoachSteff", name: "tabletop")
    let b = RepoRef(owner: "CS-Workx", name: "website")

    private func status(_ rechecks: Rechecks<String>) -> WaitingStatus {
        WaitingStatus([a, b].map { ($0, rechecks.check($0) { $0 }) })
    }

    @Test func failedThenOK() {
        var rechecks = Rechecks<String>()
        #expect(status(rechecks).screen(hasQuestions: false) == .allClear)

        rechecks.failed(a, "Offline")
        #expect(status(rechecks).failures == [.init(reason: "Offline", repos: [a])])
        #expect(status(rechecks).screen(hasQuestions: false) == .list)

        rechecks.succeeded(a)
        #expect(status(rechecks).allChecked)
        #expect(status(rechecks).screen(hasQuestions: false) == .allClear)
    }

    @Test func successOfOneRepoLeavesTheOther() {
        var rechecks = Rechecks<String>()
        rechecks.failed(a, "Offline")
        rechecks.failed(b, "Offline")
        rechecks.succeeded(b)
        #expect(status(rechecks).failedRepos == [a])
    }

    @Test func tryAgainIsPendingUntilTheAnswer() {
        var rechecks = Rechecks<String>()
        rechecks.failed(a, "Offline")
        rechecks.started(a)
        #expect(status(rechecks).pending == 1)
        #expect(status(rechecks).failures.isEmpty)
        #expect(status(rechecks).screen(hasQuestions: false) == .loading)
        rechecks.failed(a, "Not found")
        #expect(status(rechecks).failures == [.init(reason: "Not found", repos: [a])])
    }

    @Test func cancelledIsNoSuccess() {
        var rechecks = Rechecks<String>()
        rechecks.failed(a, "Offline")
        rechecks.cancelled(a)
        #expect(status(rechecks).failures == [.init(reason: "Offline", repos: [a])])
        rechecks.started(a)
        rechecks.cancelled(a)
        #expect(status(rechecks).failures == [.init(reason: nil, repos: [a])])
        // Never failed before: its last check still holds.
        rechecks.cancelled(b)
        #expect(status(rechecks).failedRepos == [a])
    }
}
