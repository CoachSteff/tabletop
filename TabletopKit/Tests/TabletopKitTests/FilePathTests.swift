import Foundation
import Testing
@testable import TabletopKit

/// File names as people write them, in the requests of the three adapters and in the link to the website (B-099).
@Suite struct FilePathTests {
    static let name = "a b#c?d%20é&+[x];ü.md"

    func read(_ path: String, on service: BacklogFormatTests.Service) async throws -> (text: String?, urls: [String]) {
        let token = "tok-\(UUID().uuidString)"
        StubRepo.seed(token, [path: "text"], .none)
        let (provider, repo) = StubRepo.provider(service, token)
        let text = try await provider.readFile(repo, path: path)?.text
        return (text, StubRepo.requests(token).map(\.url))
    }

    @Test func everyCharacterReachesTheFile() async throws {
        let path = "my folder/tasks/" + Self.name
        let github = try await read(path, on: .github)
        #expect(github.text == "text")
        #expect(github.urls == ["https://api.github.com/repos/steff/demo/contents/my%20folder/tasks/a%20b%23c%3Fd%2520%C3%A9&+%5Bx%5D;%C3%BC.md"])
        let forgejo = try await read(path, on: .forgejo)
        #expect(forgejo.text == "text")
        #expect(forgejo.urls == ["https://codeberg.org/api/v1/repos/steff/demo/contents/my%20folder/tasks/a%20b%23c%3Fd%2520%C3%A9&+%5Bx%5D;%C3%BC.md"])
        let gitlab = try await read(path, on: .gitlab)
        #expect(gitlab.text == "text")
        #expect(gitlab.urls.last == "https://gitlab.com/api/v4/projects/steff%2Fdemo/repository/files/my%20folder%2Ftasks%2Fa%20b%23c%3Fd%2520%C3%A9%26%2B%5Bx%5D%3B%C3%BC.md?ref=trunk")
    }

    /// What was asked for before names were encoded.
    @Test func requestsForOurOwnFilesAreAsBefore() async throws {
        for path in ["BACKLOG.md", ".tabletop/settings.json"] {
            #expect(try await read(path, on: .github).urls == ["https://api.github.com/repos/steff/demo/contents/\(path)"])
            #expect(try await read(path, on: .forgejo).urls == ["https://codeberg.org/api/v1/repos/steff/demo/contents/\(path)"])
        }
        #expect(try await read("BACKLOG.md", on: .gitlab).urls
            == ["https://gitlab.com/api/v4/projects/steff%2Fdemo", "https://gitlab.com/api/v4/projects/steff%2Fdemo/repository/files/BACKLOG.md?ref=trunk"])
    }

    @Test func theWebsiteLinkReachesTheFile() {
        let encoded = "my%20folder/a%20b%23c%3Fd%2520%C3%A9&+%5Bx%5D;%C3%BC.md"
        func link(_ c: Connection) -> String? { RepoRef(connection: c, namespace: ["steff"], name: "demo").webURL(path: "my folder/" + Self.name)?.absoluteString }
        #expect(link(.gitHub) == "https://github.com/steff/demo/blob/HEAD/\(encoded)")
        #expect(link(.codeberg) == "https://codeberg.org/steff/demo/src/HEAD/\(encoded)")
        #expect(link(.gitLabCom) == "https://gitlab.com/steff/demo/-/blob/HEAD/\(encoded)")
    }
}
