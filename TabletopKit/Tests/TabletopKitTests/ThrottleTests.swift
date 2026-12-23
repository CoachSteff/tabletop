import Foundation
import Testing
@testable import TabletopKit

private actor Tally {
    var inFlight = 0
    var peak = 0
    var runs: [Int: Int] = [:]

    func begin(_ i: Int) {
        inFlight += 1
        peak = max(peak, inFlight)
        runs[i, default: 0] += 1
    }

    func end() { inFlight -= 1 }
}

@Test func forEachKeepsAtMostSixInFlight() async {
    let tally = Tally()
    await forEach(Array(0..<124), limit: 6) { i in
        await tally.begin(i)
        try? await Task.sleep(for: .milliseconds(Int.random(in: 1...5)))
        await tally.end()
    }
    #expect(await tally.peak <= 6)
    #expect(await tally.peak > 1)
    #expect(await tally.runs.count == 124)
    #expect(await tally.runs.values.allSatisfy { $0 == 1 })
    #expect(await tally.inFlight == 0)
}

@Test func rateLimitAnswersSayItInPlainWords() {
    #expect(GitHubClient.error(status: 429, message: nil) == .rateLimited)
    #expect(GitHubClient.error(status: 403, message: "You have exceeded a secondary rate limit.") == .rateLimited)
    #expect(GitHubClient.error(status: 403, message: "API rate limit exceeded for user ID 1.") == .rateLimited)
    #expect(GitHubClient.error(status: 403, message: "Bad credentials") == .unauthorized)
    #expect(GitHubClient.error(status: 403, message: "Resource not accessible") == .http(403, "Resource not accessible"))
    let text = RepoError.rateLimited.localizedDescription
    #expect(!text.contains("403") && !text.contains("429"))
}
