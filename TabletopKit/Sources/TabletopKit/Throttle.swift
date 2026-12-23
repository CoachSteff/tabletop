/// Runs `body` once for every item, with at most `limit` running at the same time.
/// Returns when all of them have finished.
public func forEach<T: Sendable>(_ items: [T], limit: Int, _ body: @escaping @Sendable (T) async -> Void) async {
    await withTaskGroup(of: Void.self) { group in
        var queue = items.makeIterator()
        for _ in 0..<max(1, limit) {
            guard let item = queue.next() else { break }
            group.addTask { await body(item) }
        }
        while await group.next() != nil {
            if let item = queue.next() { group.addTask { await body(item) } }
        }
    }
}

/// One limit for several batches: however many run at once, together they stay under it.
public actor SharedLimit {
    private let limit: Int
    private var running = 0
    private var waiting: [CheckedContinuation<Void, Never>] = []

    public init(_ limit: Int) { self.limit = max(1, limit) }

    public func forEach<T: Sendable>(_ items: [T], _ body: @escaping @Sendable (T) async -> Void) async {
        await TabletopKit.forEach(items, limit: limit) { item in
            await self.enter()
            await body(item)
            await self.leave()
        }
    }

    private func enter() async {
        if running < limit { running += 1 } else { await withCheckedContinuation { waiting.append($0) } }
    }

    /// A batch that waits takes over the place that comes free.
    private func leave() {
        if waiting.isEmpty { running -= 1 } else { waiting.removeFirst().resume() }
    }
}
