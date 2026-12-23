import Foundation
import Testing
@testable import TabletopKit

// Set TABLETOP_REAL_BACKLOGS to a colon-separated list of BACKLOG.md paths to check that
// parsing and writing them back keeps every non-blank line in order.
@Test func realBacklogsKeepTheirContent() throws {
    guard let list = ProcessInfo.processInfo.environment["TABLETOP_REAL_BACKLOGS"] else { return }
    for path in list.split(separator: ":") {
        let text = try String(contentsOfFile: String(path), encoding: .utf8)
        let out = BacklogDocument(parsing: text).text
        #expect(out == text, "\(path)")
        // An edit must only touch the sections it changes.
        var doc = BacklogDocument(parsing: text)
        if let first = doc.allItems.first(where: { !($0.section?.isClosed ?? true) }) {
            doc = try doc.applying(.stampChecked(id: first.item.id, date: "2099-01-01"))
            let changed = doc.text.components(separatedBy: "\n").difference(from: text.components(separatedBy: "\n")).count
            #expect(changed <= 2, "\(path)")
        }
    }
}
