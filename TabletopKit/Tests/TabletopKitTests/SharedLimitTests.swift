import Testing
@testable import TabletopKit

@Suite struct SharedLimitTests {
    actor Meter {
        var now = 0, most = 0, done = 0
        func enter() { now += 1; most = max(most, now) }
        func leave() { now -= 1; done += 1 }
    }

    @Test func batchesAtOnceStayUnderOneLimit() async {
        let limit = SharedLimit(6), meter = Meter()
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<3 {
                group.addTask {
                    await limit.forEach(Array(0..<40)) { _ in
                        await meter.enter()
                        try? await Task.sleep(for: .milliseconds(2))
                        await meter.leave()
                    }
                }
            }
        }
        #expect(await meter.done == 120)
        #expect(await meter.most == 6)
    }
}
