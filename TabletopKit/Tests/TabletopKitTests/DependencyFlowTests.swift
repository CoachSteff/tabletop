import Foundation
import Testing
@testable import TabletopKit

/// The not-done items from left to right by what they depend on (B-164).
@Suite struct DependencyFlowTests {
    /// Items as "1", "2<1" (2 depends on 1) or "3<1,2", per section.
    static func doc(ready: [String] = [], doing: [String] = [], open: [String] = [], blocked: [String] = [], done: [String] = [], dropped: [String] = []) -> BacklogDocument {
        func id(_ n: Substring) -> String { "B-" + String(repeating: "0", count: max(0, 3 - n.count)) + n }
        let sections = [("Doing", doing), ("Ready", ready), ("Open", open), ("Blocked", blocked), ("Done", done), ("Dropped", dropped)]
        return BacklogDocument(parsing: sections.map { name, items in
            "## \(name)\n\n" + items.map { spec in
                let parts = spec.split(separator: "<")
                let line = parts.count > 1 ? "- Depends on: " + parts[1].split(separator: ",").map(id).joined(separator: ", ") + "\n" : ""
                return "### \(id(parts[0])) Item \(parts[0])  `P2`\n- Done when: it works\n\(line)\n"
            }.joined()
        }.joined())
    }

    static func columns(_ flow: DependencyFlow) -> [String] {
        flow.columns.map { $0.compactMap { if case .node(let id) = $0 { String(Int(id.dropFirst(2))!) } else { nil } }.joined(separator: " ") }
    }

    /// Every item is there once, and every connector outside a cycle runs to a later column.
    static func check(_ doc: BacklogDocument, sourceLocation: SourceLocation = #_sourceLocation) -> DependencyFlow {
        let flow = DependencyFlow(doc)
        var column: [String: Int] = [:]
        for (c, slots) in flow.columns.enumerated() {
            #expect(Set(slots).count == slots.count, sourceLocation: sourceLocation)
            for case .node(let id) in slots {
                #expect(column[id] == nil, sourceLocation: sourceLocation)
                column[id] = c
            }
        }
        let items = [SectionKind.doing, .ready, .open, .blocked].flatMap(doc.items(in:)).map(\.id)
        #expect(Set(items).isSubset(of: column.keys), sourceLocation: sourceLocation)
        #expect(Set(column.keys) == Set(flow.nodes.keys), sourceLocation: sourceLocation)
        for c in flow.connectors where !c.inCycle {
            #expect(column[c.to]! > column[c.from]!, "\(c.from) to \(c.to)", sourceLocation: sourceLocation)
        }
        // The drawn lines lead from every dependency to its dependant, one column at a time.
        var place: [DependencyFlow.Slot: Int] = [:]
        for (c, slots) in flow.columns.enumerated() { for s in slots { place[s] = c } }
        let next = Dictionary(grouping: flow.segments, by: \.from).mapValues { $0.map(\.to) }
        for s in flow.segments { #expect(abs(place[s.from]! - place[s.to]!) <= 1, sourceLocation: sourceLocation) }
        #expect(Set(flow.segments).count == flow.segments.count, sourceLocation: sourceLocation)
        for c in flow.connectors {
            var open = next[.node(c.from)] ?? [], reached = false
            while let s = open.popLast() {
                if s == .node(c.to) { reached = true; break }
                if case .pass = s { open += next[s] ?? [] }
            }
            #expect(reached, "no line from \(c.from) to \(c.to)", sourceLocation: sourceLocation)
        }
        return flow
    }

    @Test func aChainRunsLeftToRight() {
        let flow = Self.check(Self.doc(ready: ["3<2", "2<1"], open: ["1"]))
        #expect(Self.columns(flow) == ["1", "2", "3"])
        #expect(flow.connectors == [.init(from: "B-002", to: "B-003", inCycle: false), .init(from: "B-001", to: "B-002", inCycle: false)])
        #expect(flow.cycles.isEmpty)
        #expect(flow.hasDependencies)
    }

    @Test func aDiamondHasItsSidesInOneColumn() {
        let flow = Self.check(Self.doc(open: ["1", "2<1", "3<1", "4<2,3"]))
        #expect(Self.columns(flow) == ["1", "2 3", "4"])
        #expect(flow.connectors.count == 4)
    }

    @Test func aLongConnectorGetsItsOwnPlaceInTheColumnsItPasses() {
        let flow = Self.check(Self.doc(open: ["1", "2<1", "3<2", "4<1,3", "5<1,3"]))
        #expect(Self.columns(flow) == ["1", "2", "3", "4 5"])
        // Both long connectors from B-001 share one line.
        #expect(flow.columns[1].filter { $0 != .node("B-002") } == [.pass(from: "B-001", .ahead, column: 1)])
        #expect(flow.columns[2].filter { $0 != .node("B-003") } == [.pass(from: "B-001", .ahead, column: 2)])
    }

    @Test func aMissingIDStandsLeftOfWhatDependsOnIt() {
        let flow = Self.check(Self.doc(ready: ["1", "2<1", "3<2,99"]))
        #expect(Self.columns(flow) == ["1", "2 99", "3"])
        #expect(flow.nodes["B-099"]?.item == nil)
        #expect(flow.nodes["B-099"]?.kind == nil)
        #expect(flow.nodes["B-003"]?.kind == .ready)
        #expect(flow.connectors.contains(.init(from: "B-099", to: "B-003", inCycle: false)))
    }

    @Test func aMissingIDNamedTwiceIsOneNode() {
        let flow = Self.check(Self.doc(ready: ["1<99", "2<1,99"]))
        #expect(Self.columns(flow) == ["99", "1", "2"])
    }

    @Test func anItemNamingItselfIsACycle() {
        let flow = Self.check(Self.doc(open: ["1<1", "2<1"]))
        #expect(Self.columns(flow) == ["1", "2"])
        #expect(flow.cycles == [["B-001"]])
        #expect(flow.connectors == [.init(from: "B-001", to: "B-001", inCycle: true), .init(from: "B-001", to: "B-002", inCycle: false)])
    }

    @Test func twoItemsInACycle() {
        let flow = Self.check(Self.doc(open: ["1<2", "2<1"]))
        #expect(flow.cycles == [["B-001", "B-002"]])
        #expect(flow.connectors.count == 2)
        #expect(flow.connectors.filter(\.inCycle).count == 2)
    }

    @Test func aLongerCycleWithATailOnBothSides() {
        // 1 before the cycle 2, 3, 4; 5 after it; 6 after that.
        let flow = Self.check(Self.doc(open: ["1", "2<1,4", "3<2", "4<3", "5<4", "6<5"]))
        #expect(flow.cycles == [["B-002", "B-003", "B-004"]])
        #expect(Set(flow.connectors.filter { !$0.inCycle }.map { $0.from + $0.to }) == ["B-001B-002", "B-004B-005", "B-005B-006"])
        #expect(flow.connectors.filter(\.inCycle).count == 3)
    }

    @Test func twoSeparateCyclesAreBothNamed() {
        let flow = Self.check(Self.doc(ready: ["7<8", "8<7"], open: ["1<3", "2<1", "3<2", "4<3"]))
        #expect(flow.cycles == [["B-007", "B-008"], ["B-001", "B-002", "B-003"]])
    }

    @Test func aConnectorBetweenTwoCyclesIsInNeither() {
        let flow = Self.check(Self.doc(open: ["1<2", "2<1", "3<4,2", "4<3"]))
        #expect(flow.cycles == [["B-001", "B-002"], ["B-003", "B-004"]])
        #expect(flow.connectors.filter { !$0.inCycle } == [.init(from: "B-002", to: "B-003", inCycle: false)])
    }

    @Test func closedDependenciesHaveNoNodeAndNoConnector() {
        let flow = Self.check(Self.doc(ready: ["1<4,2,5"], open: ["2<4"], done: ["4<2"], dropped: ["5"]))
        #expect(Self.columns(flow) == ["2", "1"])
        #expect(flow.connectors == [.init(from: "B-002", to: "B-001", inCycle: false)])
        #expect(flow.nodes["B-001"]?.closed.map(\.id) == ["B-004", "B-005"])
        #expect(flow.nodes["B-001"]?.closed == [.item(id: "B-004", title: "Item 4", kind: .done), .item(id: "B-005", title: "Item 5", kind: .dropped)])
        #expect(flow.nodes["B-001"]?.dependencies.map(\.id) == ["B-004", "B-002", "B-005"])
    }

    @Test func onlyClosedDependenciesStillShowTheItems() {
        let flow = Self.check(Self.doc(ready: ["1<4", "2"], done: ["4"]))
        #expect(flow.hasDependencies)
        #expect(Self.columns(flow) == ["1 2"])
        #expect(flow.connectors.isEmpty)
    }

    @Test func aBoardWithoutDependenciesSaysSo() {
        // A line on a closed item does not count.
        let flow = Self.check(Self.doc(ready: ["1"], open: ["2"], done: ["3", "4<3"]))
        #expect(!flow.hasDependencies)
        #expect(flow.connectors.isEmpty)
        #expect(!DependencyFlow(Self.doc()).hasDependencies)
        #expect(DependencyFlow(Self.doc()).columns.isEmpty)
    }

    @Test func theOrderFollowsTheFile() {
        let doc = Self.doc(ready: ["5", "9<5", "8<5"], doing: ["2"], open: ["7<5", "1", "6<2"], blocked: ["3"])
        let flow = Self.check(doc)
        // Items with a connector first, then the loose ones, each in the order of the file.
        #expect(Self.columns(flow) == ["2 5 1 3", "6 9 8 7"])
        for _ in 0..<20 { #expect(DependencyFlow(doc) == flow) }
    }

    @Test func theOrderChangesOnlyForFewerCrossings() {
        // In the order of the file these two connectors would cross.
        #expect(Self.columns(Self.check(Self.doc(open: ["1", "2", "3<2", "4<1"]))) == ["1 2", "4 3"])
        // Both orders cross once here, so the file's stays.
        #expect(Self.columns(Self.check(Self.doc(open: ["1", "2", "3<1,2", "4<1,2"]))) == ["1 2", "3 4"])
    }

    @Test func searchFindsNodesAndMissingIDs() {
        let flow = DependencyFlow(Self.doc(ready: ["1", "2<1,99"], done: ["4"]))
        #expect(flow.matches("item 2") == ["B-002"])
        #expect(flow.matches("b-09") == ["B-099"])
        #expect(flow.matches("item 4").isEmpty)
        #expect(flow.matches(" ") == ["B-001", "B-002", "B-099"])
    }

    @Test func manyItemsAreQuick() {
        let mixed = (1...300).map { n in
            let on = [n / 2, n - 7, (n * 31) % 300 + 1].filter { $0 > 0 }
            return n % 4 == 0 ? "\(n)" : "\(n)<" + Set(on).sorted().map(String.init).joined(separator: ",")
        }
        let chain = (1...300).map { $0 == 1 ? "1" : "\($0)<" + (max(1, $0 - 5)..<$0).map(String.init).joined(separator: ",") }
        let ring = (1...300).map { "\($0)<\($0 % 300 + 1)" }
        for items in [mixed, chain, ring] {
            let doc = Self.doc(open: items)
            let time = ContinuousClock().measure { _ = DependencyFlow(doc) }
            #expect(time < .seconds(1))
            print("300 items laid out in \(time)")
            _ = Self.check(doc)
        }
    }
}
