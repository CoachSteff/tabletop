import Foundation
import Testing
@testable import TabletopKit

@Suite struct BoardLayoutTests {
    private let demo = RepoRef(owner: "demo", name: "tabletop-demo")
    private let site = RepoRef(owner: "demo", name: "site.example")

    @Test func casesHaveStableRawValues() {
        #expect(BoardLayout.allCases.map(\.rawValue) == ["list", "kanban", "flow"])
    }

    @Test func flowIsOfferedOnlyWithItsSwitchOn() {
        #expect(BoardLayout.offered() == [.list, .kanban])
        #expect(BoardLayout.offered(flow: false) == [.list, .kanban])
        #expect(BoardLayout.offered(flow: true) == [.list, .kanban, .flow])
        #expect(BoardLayout(stored: "flow") == .list)
        #expect(BoardLayout(stored: "flow", offered: BoardLayout.offered(flow: true)) == .flow)
    }

    @Test func aStoredFlowReadsAsListWithTheSwitchOffAndStaysStored() {
        var layouts = BoardLayouts(stored: ["demo/tabletop-demo": "flow"])
        #expect(layouts[demo] == .list)
        layouts[site] = .kanban
        #expect(layouts.stored == ["demo/tabletop-demo": "flow", "demo/site.example": "kanban"])
        #expect(BoardLayouts(stored: layouts.stored, offered: BoardLayout.offered(flow: true))[demo] == .flow)
    }

    @Test func unknownStoredValueReadsAsList() {
        #expect(BoardLayout(stored: nil) == .list)
        #expect(BoardLayout(stored: "") == .list)
        #expect(BoardLayout(stored: "Kanban") == .list)
        #expect(BoardLayout(stored: "timeline") == .list)
        #expect(BoardLayout(stored: "kanban") == .kanban)
    }

    @Test func columnsAreEverySectionButDropped() {
        #expect(BoardLayout.kanbanColumns == [.doing, .ready, .open, .blocked, .done])
        #expect(Set(SectionKind.allCases).subtracting(BoardLayout.kanbanColumns) == [.dropped])
    }

    @Test func eachBoardKeepsItsOwn() {
        var layouts = BoardLayouts(stored: nil)
        #expect(layouts[demo] == .list)
        layouts[demo] = .kanban
        #expect(layouts[demo] == .kanban)
        #expect(layouts[site] == .list)
        layouts[site] = .list
        #expect(layouts.stored == ["demo/tabletop-demo": "kanban", "demo/site.example": "list"])
    }

    @Test func sameNameOnAnotherServiceIsAnotherBoard() {
        let elsewhere = RepoRef(connection: .codeberg, namespace: ["demo"], name: "tabletop-demo")
        var layouts = BoardLayouts(stored: nil)
        layouts[elsewhere] = .kanban
        #expect(layouts.stored == ["forgejo:codeberg.org/demo/tabletop-demo": "kanban"])
        #expect(layouts[demo] == .list)
    }

    @Test func aNewerVersionsLayoutReadsAsListAndStaysStored() {
        var layouts = BoardLayouts(stored: ["demo/tabletop-demo": "timeline", "demo/broken": 3])
        #expect(layouts[demo] == .list)
        layouts[site] = .kanban
        #expect(layouts.stored == ["demo/tabletop-demo": "timeline", "demo/site.example": "kanban"])
    }

    @Test func survivesUserDefaults() throws {
        let suite = "BoardLayoutTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var layouts = BoardLayouts(stored: defaults.dictionary(forKey: BoardLayouts.storageKey))
        layouts[demo] = .kanban
        layouts[site] = .list
        defaults.set(layouts.stored, forKey: BoardLayouts.storageKey)
        #expect(BoardLayouts(stored: defaults.dictionary(forKey: BoardLayouts.storageKey)) == layouts)
    }
}
