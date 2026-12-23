import Foundation
import Testing
@testable import TabletopKit

@Suite struct AutoSaveTests {
    let t0 = Date(timeIntervalSinceReferenceDate: 0)

    @Test func nothingDueWithoutEdits() {
        #expect(AutoSave().dueAt == nil)
        #expect(!AutoSave().isDue(at: t0.addingTimeInterval(3600)))
    }

    @Test func noSaveBeforeTenQuietSeconds() {
        var auto = AutoSave()
        auto.edited(at: t0)
        #expect(!auto.isDue(at: t0))
        #expect(!auto.isDue(at: t0.addingTimeInterval(9.9)))
        #expect(auto.isDue(at: t0.addingTimeInterval(10)))
    }

    @Test func threeQuickEditsMakeOneSaveWithAllThree() throws {
        var session = EditSession(base: BacklogDocument(parsing: sample), sha: "abc")
        var auto = AutoSave()
        let edits: [BacklogOp] = [
            .setPriority(id: "B-006", priority: .p1),
            .move(id: "B-006", to: .doing, index: nil, date: "2026-12-06"),
            .stampChecked(id: "B-007", date: "2026-12-06"),
        ]
        var saves = 0
        for (i, op) in edits.enumerated() {
            let at = t0.addingTimeInterval(Double(i) * 3)
            // Before each next edit, the previous one has not become due yet.
            if auto.isDue(at: at) { saves += 1; auto.saving() }
            try session.perform(op)
            auto.edited(at: at)
        }
        #expect(saves == 0)
        #expect(auto.dueAt == t0.addingTimeInterval(6 + 10))
        #expect(!auto.isDue(at: t0.addingTimeInterval(15.9)))
        #expect(auto.isDue(at: t0.addingTimeInterval(16)))
        saves += 1
        auto.saving()
        #expect(saves == 1)
        #expect(auto.dueAt == nil)

        let message = session.commitMessage
        for op in edits { #expect(message.contains(op.summary), "\(message) lacks \(op.summary)") }
    }

    @Test func savedKeepsEditsMadeWhileTheWriteWasOnItsWay() throws {
        var session = EditSession(base: BacklogDocument(parsing: sample), sha: "abc")
        try session.perform(.setPriority(id: "B-006", priority: .p1))
        let written = session.current
        let count = session.ops.count
        try session.perform(.stampChecked(id: "B-007", date: "2026-12-06"))
        session.saved(sha: "def", document: written, count: count)
        #expect(session.base.text == written.text)
        #expect(session.ops.count == 1)
        #expect(session.commitMessage.contains("B-007"))
        #expect(!session.commitMessage.contains("B-006"))
    }
}
