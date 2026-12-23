import Foundation
import Testing
@testable import TabletopKit

@Test func unauthorizedSaysItInPlainWords() {
    let text = RepoError.unauthorized.localizedDescription
    #expect(text == "GitHub did not accept your token. It may have expired, been revoked or mistyped. Add a new one in Settings.")
    #expect(!text.contains("401"))
}
