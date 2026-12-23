import Testing
@testable import TabletopKit

private func item(_ priority: Priority?) -> BacklogItem {
    var item = BacklogItem(id: "B-007", title: "Look into offline mode", priority: priority, body: ["- Added: 2026-11-22"])
    item.setField("Notes", "Some notes")
    return item
}

@Test func untouchedFormGivesNoOps() throws {
    for priority in [Priority.p3, .p1, nil] {
        let it = item(priority)
        for kind in [SectionKind.open, .ready, .blocked] {
            #expect(try ItemEdit(it).ops(for: it, in: kind, date: "2026-12-22") == [])
        }
    }
}

@Test func untouchedFormOnAReadyItemWithDoneWhenGivesNoOps() throws {
    var it = item(.p3)
    it.setField("Done when", "swift test passes")
    #expect(try ItemEdit(it).ops(for: it, in: .ready, date: "2026-12-22") == [])
}

@Test func changedPriorityGivesOneSetPriority() throws {
    let it = item(.p3)
    var edit = ItemEdit(it)
    edit.priority = .p1
    #expect(try edit.ops(for: it, in: .open, date: "2026-12-22") == [.setPriority(id: "B-007", priority: .p1)])
}

@Test func choosingAPriorityForAnItemWithoutOneGivesOneSetPriority() throws {
    let it = item(nil)
    var edit = ItemEdit(it)
    edit.priority = .p2
    #expect(try edit.ops(for: it, in: .open, date: "2026-12-22") == [.setPriority(id: "B-007", priority: .p2)])
}

@Test func emptyingDoneWhenOnReadyIsRefused() {
    var it = item(.p2)
    it.setField("Done when", "swift test passes")
    var edit = ItemEdit(it)
    edit.doneWhen = ""
    #expect(throws: BacklogRuleError.needsDoneWhen("B-007")) { try edit.ops(for: it, in: .ready, date: "2026-12-22") }
}
