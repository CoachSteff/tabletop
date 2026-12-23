import Testing
@testable import TabletopKit

@Suite struct SharedSettingsMergeTests {
    @Test func unfollowHereSurvivesFollowThere() {
        // B-009: b unfollowed here, c followed on the other device.
        #expect(SharedSettings.merge(base: ["a", "b"], mine: ["a"], theirs: ["a", "b", "c"]) == ["a", "c"])
    }

    @Test func bothSidesUnfollowTheSameRepo() {
        #expect(SharedSettings.merge(base: ["a", "b"], mine: ["a"], theirs: ["a"]) == ["a"])
    }

    @Test func bothSidesFollowTheSameNewRepo() {
        #expect(SharedSettings.merge(base: ["a"], mine: ["a", "c"], theirs: ["a", "c"]) == ["a", "c"])
    }

    @Test func mineUnchangedGivesTheirs() {
        #expect(SharedSettings.merge(base: ["a", "b"], mine: ["b", "a"], theirs: ["d", "a"]) == ["a", "d"])
    }

    @Test func theirsUnchangedGivesMine() {
        #expect(SharedSettings.merge(base: ["a", "b"], mine: ["a", "e"], theirs: ["a", "b"]) == ["a", "e"])
    }
}
