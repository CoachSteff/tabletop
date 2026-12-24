import Foundation

/// The items that are not done, from left to right by what they depend on (B-164). It says what stands in which
/// column and which lines run between them; the app only draws it.
public struct DependencyFlow: Equatable, Sendable {
    /// An item in Doing, Ready, Open or Blocked, or an ID one of them names that is in none of the six sections.
    public struct Node: Equatable, Sendable, Identifiable {
        public let id: String
        /// Nil for an ID that is archived or missing, as `kind` is.
        public let item: BacklogItem?
        public let kind: SectionKind?
        /// Everything its `Depends on` line names, in that order.
        public let dependencies: [Dependency]

        /// The dependencies that are Done or Dropped: they have no node, so the item's own card names them.
        public var closed: [Dependency] {
            dependencies.filter { if case .item(_, _, let kind) = $0 { kind.isClosed } else { false } }
        }
    }

    /// From a dependency to the item that depends on it.
    public struct Connector: Hashable, Sendable {
        public let from: String
        public let to: String
        public let inCycle: Bool
    }

    /// A place in a column.
    public enum Slot: Hashable, Sendable {
        case node(String)
        /// Room for the connectors of one item that run on through this column, so they never lie under a card.
        case pass(from: String, Way, column: Int)

        public enum Way: Hashable, Sendable {
            case ahead
            /// To the right as well, for connectors in a cycle.
            case cycle
            /// To the left: what closes a cycle.
            case back
        }
    }

    /// One piece of line, between two places in neighbouring columns or, where a line turns back, in the same one.
    /// Connectors from one item share the pieces they have in common.
    public struct Segment: Hashable, Sendable {
        public let from: Slot
        public let to: Slot
        public let inCycle: Bool
    }

    public let nodes: [String: Node]
    /// From left to right, and in each from top to bottom.
    public let columns: [[Slot]]
    public let connectors: [Connector]
    public let segments: [Segment]
    /// The IDs of each group of items that depend on each other in a circle, or of one item that names itself.
    public let cycles: [[String]]
    /// Whether an item that is not done depends on anything at all.
    public let hasDependencies: Bool

    public init(_ doc: BacklogDocument) {
        // One pass over the file: looking up each ID in the document would take ever longer on a large board.
        var known: [String: (item: BacklogItem, kind: SectionKind)] = [:]
        var order: [String] = []
        for kind in SectionKind.allCases {
            for item in doc.items(in: kind) where known[item.id] == nil {
                known[item.id] = (item, kind)
                if !kind.isClosed { order.append(item.id) }
            }
        }

        var nodes: [String: Node] = [:]
        var needs: [String: [String]] = [:]
        var connected: Set<String> = []
        var missing: [String] = []
        for id in order {
            let dependencies: [Dependency] = known[id]!.item.dependsOn.map { other in
                if other == id { return .itself(id: other) }
                return known[other].map { .item(id: other, title: $0.item.title, kind: $0.kind) } ?? .missing(id: other)
            }
            let node = Node(id: id, item: known[id]!.item, kind: known[id]!.kind, dependencies: dependencies)
            nodes[id] = node
            let closed = Set(node.closed.map(\.id))
            needs[id] = dependencies.map(\.id).filter { !closed.contains($0) }
            for case .missing(let other) in dependencies where nodes[other] == nil {
                nodes[other] = Node(id: other, item: nil, kind: nil, dependencies: [])
                missing.append(other)
            }
            if !needs[id]!.isEmpty { connected.formUnion(needs[id]! + [id]) }
        }
        hasDependencies = order.contains { !nodes[$0]!.dependencies.isEmpty }
        self.nodes = nodes

        let all = order + missing
        let rank = Dictionary(uniqueKeysWithValues: all.enumerated().map { ($1, $0) })
        let walk = Self.walk(all, needs: needs)
        let groups = Self.groups(walk.finished, needs: needs)
        cycles = Dictionary(grouping: order.filter { id in groups[id]!.size > 1 || needs[id]!.contains(id) }, by: { groups[$0]!.name })
            .values.sorted { rank[$0[0]]! < rank[$1[0]]! }
        connectors = order.flatMap { id in
            needs[id]!.map { Connector(from: $0, to: id, inCycle: groups[$0]!.name == groups[id]!.name) }
        }

        // Right of everything it depends on, leaving out the connectors that close a cycle.
        var column: [String: Int] = [:]
        for id in walk.finished {
            column[id] = (needs[id] ?? []).filter { !walk.closing.contains([$0, id]) }.map { column[$0]! + 1 }.max() ?? 0
        }
        // An ID without an item stands next to the first item that names it, not at the far left.
        let absent = Set(missing)
        var nearest: [String: Int] = [:]
        for c in connectors where absent.contains(c.from) { nearest[c.from] = min(nearest[c.from] ?? .max, column[c.to]!) }
        for id in missing { column[id] = nearest[id]! - 1 }

        var columns = [[Slot]](repeating: [], count: (column.values.max() ?? -1) + 1)
        // In the order of the file. What has no connector at all goes below the rest.
        for id in order.filter(connected.contains) + missing + order.filter({ !connected.contains($0) }) {
            columns[column[id]!].append(.node(id))
        }

        // Numbers instead of slots, which are slow to hash by the thousand: nodes first, then passes as they turn up.
        var slots = columns.flatMap { $0 }
        var number = [Int](repeating: 0, count: all.count)
        for (n, slot) in slots.enumerated() { if case .node(let id) = slot { number[rank[id]!] = n } }
        var segments: [Segment] = [], lines: [(from: Int, to: Int)] = [], passes = columns.map { _ in [Int]() }
        /// The number of each pass, by the item its connectors start at, the way they run and the column.
        var made: [Int: Int] = [:]
        for connector in connectors {
            let from = column[connector.from]!, to = column[connector.to]!
            let way: Slot.Way = to <= from ? .back : connector.inCycle ? .cycle : .ahead
            let item = rank[connector.from]!
            var last = number[item]
            // A line back passes below its own item and below the one it ends at as well, to turn around there.
            for c in stride(from: way == .back ? from : from + 1, to: way == .back ? to - 1 : to, by: way == .back ? -1 : 1) {
                let key = (item * columns.count + c) * 3 + (way == .ahead ? 0 : way == .cycle ? 1 : 2)
                if let pass = made[key] {
                    last = pass
                    continue
                }
                // A new pass has one piece leading into it: the same one for every connector that shares it.
                let pass = Slot.pass(from: connector.from, way, column: c)
                made[key] = slots.count
                passes[c].append(slots.count)
                segments.append(Segment(from: slots[last], to: pass, inCycle: connector.inCycle))
                lines.append((last, slots.count))
                last = slots.count
                slots.append(pass)
            }
            let end = number[rank[connector.to]!]
            segments.append(Segment(from: slots[last], to: slots[end], inCycle: connector.inCycle))
            lines.append((last, end))
        }
        self.segments = segments
        let loose = Set(order).subtracting(connected)
        let numbered = columns.map { $0.map { if case .node(let id) = $0 { number[rank[id]!] } else { 0 } } }
        self.columns = Self.ordered(numbered, passes: passes, lines: lines, slots: slots, loose: loose).map { $0.map { slots[$0] } }
    }

    /// The nodes whose ID or title has the text, a missing ID by its ID. Every node without a text.
    public func matches(_ query: String) -> Set<String> {
        Set(nodes.values.filter { BacklogSearch.matches(id: $0.id, title: $0.item?.title ?? "", query: query) }.map(\.id))
    }
}

// MARK: Columns and cycles

extension DependencyFlow {
    /// Every ID after the ones it needs, and the pairs `[dependency, dependant]` that would lead back into a cycle.
    /// Without recursion, so a long chain cannot run out of stack.
    private static func walk(_ ids: [String], needs: [String: [String]]) -> (finished: [String], closing: Set<[String]>) {
        var finished: [String] = [], closing: Set<[String]> = [], started: Set<String> = [], done: Set<String> = []
        for root in ids where started.insert(root).inserted {
            var path: [(id: String, next: Int)] = [(root, 0)]
            while let (id, next) = path.last {
                guard let needed = needs[id], next < needed.count else {
                    done.insert(id)
                    finished.append(id)
                    path.removeLast()
                    continue
                }
                path[path.count - 1].next += 1
                if started.insert(needed[next]).inserted {
                    path.append((needed[next], 0))
                } else if !done.contains(needed[next]) {
                    closing.insert([needed[next], id])
                }
            }
        }
        return (finished, closing)
    }

    /// For each ID the group of IDs that all depend on each other, however indirectly (Kosaraju's algorithm, the
    /// second walk). An ID in no cycle is a group of its own.
    private static func groups(_ finished: [String], needs: [String: [String]]) -> [String: (name: String, size: Int)] {
        var neededBy: [String: [String]] = [:]
        for id in finished { for other in needs[id] ?? [] { neededBy[other, default: []].append(id) } }
        var groups: [String: (name: String, size: Int)] = [:], seen: Set<String> = []
        for root in finished.reversed() where seen.insert(root).inserted {
            var members = [root], i = 0
            while i < members.count {
                members += (neededBy[members[i]] ?? []).filter { seen.insert($0).inserted }
                i += 1
            }
            for id in members { groups[id] = (root, members.count) }
        }
        return groups
    }
}

// MARK: Order within a column

extension DependencyFlow {
    /// Puts the lines that run through a column between its nodes, then changes the order only where that makes
    /// fewer lines cross. Slots are their places in `slots`. The loops are plain ones, which are far quicker than
    /// closures in a debug build.
    private static func ordered(_ nodes: [[Int]], passes: [[Int]], lines: [(from: Int, to: Int)], slots: [Slot], loose: Set<String>) -> [[Int]] {
        var column = [Int](repeating: 0, count: slots.count)
        for c in nodes.indices {
            for s in nodes[c] { column[s] = c }
            for s in passes[c] { column[s] = c }
        }
        let isLoose = slots.map { if case .node(let id) = $0 { loose.contains(id) } else { false } }

        var left = [[Int]](repeating: [], count: slots.count), right = left
        /// The nodes a line back starts or ends at, in the column where it turns around.
        var turns = left
        for (from, to) in lines {
            switch column[to] - column[from] {
            case 1: right[from].append(to); left[to].append(from)
            case -1: left[from].append(to); right[to].append(from)
            default: turns[from].append(to); turns[to].append(from)
            }
        }

        var columns = nodes
        /// Where each slot stands in its column.
        var place = [Int](repeating: 0, count: slots.count)
        func settle(_ c: Int) {
            var i = 0
            for s in columns[c] { place[s] = i; i += 1 }
        }
        func mean(_ neighbours: [Int]) -> Double? {
            if neighbours.isEmpty { return nil }
            var sum = 0
            for n in neighbours { sum += place[n] }
            return Double(sum) / Double(neighbours.count)
        }

        for c in columns.indices {
            var heights = columns[c].map { mean(left[$0]) ?? -1 }
            for pass in passes[c] {
                var height = mean(left[pass]) ?? -1
                let at: Int?
                if let turn = turns[pass].first {
                    at = columns[c].firstIndex(of: turn).map { $0 + 1 }
                    height = -1
                } else if case .pass(_, .back, _) = slots[pass] {
                    at = nil
                } else {
                    at = heights.firstIndex { $0 > height }
                }
                columns[c].insert(pass, at: at ?? columns[c].count)
                heights.insert(height, at: at ?? heights.count)
            }
            settle(c)
        }

        /// By where the neighbours stand, one without any staying where it is. Each slot goes in from the end: most
        /// columns are in order already, and it takes far less time in a debug build than `sorted`.
        func sort(_ c: Int, by neighbours: [[Int]]) {
            var keys: [Double] = [], sorted: [Int] = []
            for s in columns[c] {
                let key = isLoose[s] ? .infinity : mean(neighbours[s]) ?? Double(keys.count)
                var i = keys.count
                while i > 0, keys[i - 1] > key { i -= 1 }
                keys.insert(key, at: i)
                sorted.insert(s, at: i)
            }
            columns[c] = sorted
            settle(c)
        }
        func crossings() -> Int {
            var sum = 0
            for c in columns.indices.dropLast() {
                var ends: [Int] = []
                for s in columns[c] {
                    let first = ends.count
                    for n in right[s] {
                        let end = place[n]
                        var i = ends.count
                        while i > first, ends[i - 1] > end { i -= 1 }
                        ends.insert(end, at: i)
                    }
                }
                sum += inversions(ends, below: columns[c + 1].count)
            }
            return sum
        }
        var best = columns, fewest = crossings()
        for _ in 0..<4 where fewest > 0 {
            for ahead in [true, false] {
                for c in ahead ? Array(columns.indices.dropFirst()) : columns.indices.dropLast().reversed() { sort(c, by: ahead ? left : right) }
                let now = crossings()
                if now < fewest { (best, fewest) = (columns, now) }
            }
        }
        return best
    }

    /// How many pairs stand in the wrong order, counted with a Fenwick tree: a full board has thousands of lines.
    private static func inversions(_ values: [Int], below limit: Int) -> Int {
        var tree = [Int](repeating: 0, count: limit + 1), count = 0
        var seen = 0
        while seen < values.count {
            let value = values[seen]
            var i = value + 1, notAbove = 0
            while i > 0 { notAbove += tree[i]; i -= i & -i }
            count += seen - notAbove
            i = value + 1
            while i <= limit { tree[i] += 1; i += i & -i }
            seen += 1
        }
        return count
    }
}
