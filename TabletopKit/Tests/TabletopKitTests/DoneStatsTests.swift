import Foundation
import Testing
@testable import TabletopKit

private func doc(_ items: [[String]], section: String = "Done") -> BacklogDocument {
    var text = "# Backlog\n\n## \(section)\n"
    for (i, body) in items.enumerated() {
        text += "### B-\(100 + i) Item \(i)  `P2`\n" + body.map { $0 + "\n" }.joined()
    }
    return BacklogDocument(parsing: text + "\n## Dropped\n")
}

@Test func medianLeadTimeOverItemsDoneInTheLast30Days() {
    let stats = doc([
        ["- Added: 2026-11-20 · source: Steff", "- Done: 2026-12-01 · evidence: x"],   // 11
        ["- Added: 2026-12-01 · source: Steff", "- Done: 2026-12-03 · evidence: x"],   // 2
        ["- Added: 2026-11-01 · source: Steff", "- Done: 2026-11-06 · evidence: x"],   // 5, day 30
        ["- Added: 2026-10-01 · source: Steff", "- Done: 2026-11-05 · evidence: x"],   // day 31: out
    ]).doneStats(today: "2026-12-06")
    #expect(stats.count == 3)
    #expect(stats.medianLeadDays == 5)
    #expect(stats.skipped == 0)
}

@Test func evenCountTakesTheMeanOfTheMiddleTwo() {
    let stats = doc([
        ["- Added: 2026-12-01", "- Done: 2026-12-01"],
        ["- Added: 2026-11-30", "- Done: 2026-12-03"],
    ]).doneStats(today: "2026-12-06")
    #expect(stats.medianLeadDays == 1.5)
}

@Test func missingOrUnreadableDatesAreSkippedNotGuessed() {
    let stats = doc([
        ["- Done: 2026-12-04 · evidence: no Added line"],
        ["- Added: sometime · source: Steff", "- Done: 2026-12-04 · evidence: x"],
        ["- Added: 2026-12-05 · source: Steff", "- Done: 2026-12-04 · evidence: Added after Done"],
        ["- Added: 2026-12-01 · source: Steff", "- Started: 2026-12-02", "- Notes: extra", "", "- Done: 2026-12-04 · evidence: x"],
        ["- Added: 2026-12-01 · source: Steff", "- Closed: 2026-12-04 · evidence: not a Done line"],
    ]).doneStats(today: "2026-12-06")
    #expect(stats.count == 4)
    #expect(stats.skipped == 3)
    #expect(stats.medianLeadDays == 3)
    #expect(stats.undated == 1)
}

@Test func nothingDoneRecentlyHasNoMedian() {
    let stats = doc([["- Added: 2025-01-01", "- Done: 2025-02-01"]]).doneStats(today: "2026-12-06")
    #expect(stats == DoneStats(count: 0, medianLeadDays: nil, skipped: 0, firstAttempt: .notTracked, fromReview: 0, undated: 0))
}

@Test func doneDatesInTheFutureAreOutsideTheWindow() {
    #expect(doc([["- Added: 2026-12-01", "- Done: 2026-12-07"]]).doneStats(today: "2026-12-06").count == 0)
}

@Test func onlyTheDoneSectionCounts() {
    let stats = doc([["- Added: 2026-12-01", "- Done: 2026-12-04"]], section: "Doing").doneStats(today: "2026-12-06")
    #expect(stats.count == 0)
}

@Test func firstAttemptIsNotTrackedWithoutAttempts() {
    let stats = doc([["- Added: 2026-12-01", "- Done: 2026-12-04 · evidence: x"]]).doneStats(today: "2026-12-06")
    #expect(stats.firstAttempt == .notTracked)
}

@Test func firstAttemptShareCountsOnlyItemsThatCarryAttempts() {
    let stats = doc([
        ["- Added: 2026-12-01", "- Done: 2026-12-04 · attempts: 1 · evidence: x"],
        ["- Added: 2026-12-01", "- Done: 2026-12-04 · evidence: x · attempts: 2"],
        ["- Added: 2026-12-01", "- Done: 2026-12-04 · evidence: x", "- Attempts: 1"],
        ["- Added: 2026-12-01", "- Done: 2026-12-04 · evidence: x"],
        ["- Added: 2026-10-01", "- Done: 2026-10-04 · attempts: 3"],   // out of window
    ]).doneStats(today: "2026-12-06")
    #expect(stats.firstAttempt == .share(first: 2, tracked: 3))
}

@Test func reviewCountReadsTheSourceOnly() {
    let stats = doc([
        ["- Added: 2026-12-01 · source: session 261130 (model review)", "- Done: 2026-12-04"],
        ["- Added: 2026-12-01 · source: Review of B-010", "- Done: 2026-12-04"],
        ["- Added: 2026-12-01 · source: Steff", "- Done: 2026-12-04 · evidence: reviewed by the lead"],
        ["- Added: 2026-12-01 · source: Steff · reviewed: no", "- Done: 2026-12-04"],
        ["- Done: 2026-12-04 · source: review"],
    ]).doneStats(today: "2026-12-06")
    #expect(stats.fromReview == 2)
}

// Tabletop's own BACKLOG.md as of bd08f5e. Hand count: 16 Done items (B-013, B-015, B-019,
// B-016, B-011, B-021, B-010, B-020, B-009, B-008, B-012, B-005, B-001, B-002, B-003, B-004),
// every one Added 2026-12-06 and Done 2026-12-06, so 16 in the window, lead time 0 days for all,
// none skipped. Sources are Claude, Steff, "sprint 261206-strong-quasar (workers B-020, B-010)",
// "first build" and "SPEC.md, UI section": none mention review. No item carries attempts.
@Test func tabletopsOwnBacklogMatchesTheHandCount() throws {
    let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appendingPathComponent("Fixtures/tabletop-BACKLOG-bd08f5e.md")
    let stats = BacklogDocument(parsing: try String(contentsOf: url, encoding: .utf8)).doneStats(today: "2026-12-06")
    #expect(stats == DoneStats(count: 16, medianLeadDays: 0, skipped: 0, firstAttempt: .notTracked, fromReview: 0, undated: 0))
}

// Set TABLETOP_STATS_BACKLOG to a BACKLOG.md path to print its stats as of TABLETOP_STATS_TODAY.
@Test func printStatsForAnyBacklog() throws {
    let env = ProcessInfo.processInfo.environment
    guard let path = env["TABLETOP_STATS_BACKLOG"], let today = env["TABLETOP_STATS_TODAY"] else { return }
    let stats = BacklogDocument(parsing: try String(contentsOfFile: path, encoding: .utf8)).doneStats(today: today)
    print("DONESTATS \(stats)")
}
