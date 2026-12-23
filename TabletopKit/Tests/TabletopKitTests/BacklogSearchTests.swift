import Testing
@testable import TabletopKit

@Suite struct BacklogSearchTests {
    let doc = BacklogDocument(parsing: sample)

    private func ids(_ query: String) -> [String] {
        BacklogSearch.results(in: doc, query: query).flatMap { $0.items.map(\.id) }
    }

    @Test func idMatchesIgnoringCase() {
        #expect(ids("B-005") == ["B-005"])
        #expect(ids("b-005") == ["B-005"])
    }

    @Test func titleMatchesIgnoringCase() {
        #expect(ids("OFFLINE") == ["B-007"])
        #expect(ids("  csv ") == ["B-003"])
    }

    @Test func matchesKeepTheirSection() {
        let results = BacklogSearch.results(in: doc, query: "localstorage")
        #expect(results == [SectionMatches(kind: .done, items: doc.items(in: .done).filter { $0.id == "B-004" })])
    }

    @Test func resultsFollowSectionOrder() {
        #expect(BacklogSearch.results(in: doc, query: "b-00").map(\.kind) == [.doing, .ready, .open, .blocked, .done, .dropped])
    }

    @Test func noMatchGivesEmpty() {
        #expect(BacklogSearch.results(in: doc, query: "zzz").isEmpty)
    }

    @Test func emptyQueryMatchesEverything() {
        #expect(BacklogSearch.isEmpty("   "))
        #expect(!BacklogSearch.isEmpty("B"))
        #expect(BacklogSearch.matches(doc.items(in: .doing)[0], query: ""))
    }
}
