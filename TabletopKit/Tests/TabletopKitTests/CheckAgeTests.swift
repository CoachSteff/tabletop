import Testing
@testable import TabletopKit

private func item(checked: String?) -> BacklogItem {
    var item = BacklogItem(id: "B-001", title: "Something", priority: .p2, body: ["- Added: 2026-11-01"])
    item.setField("Checked", checked)
    return item
}

@Test func checkedFourteenDaysAgoIsNotStale() {
    let age = item(checked: "2026-11-22").checkAge(in: .open, today: "2026-12-06")
    #expect(age == CheckAge(days: 14))
    #expect(age?.isStale == false)
}

@Test func checkedFifteenDaysAgoIsStale() {
    let age = item(checked: "2026-11-21").checkAge(in: .blocked, today: "2026-12-06")
    #expect(age == CheckAge(days: 15))
    #expect(age?.isStale == true)
}

@Test func missingCheckedOnOpenOrBlockedIsStale() {
    for section in [SectionKind.open, .blocked] {
        let age = item(checked: nil).checkAge(in: section, today: "2026-12-06")
        #expect(age == CheckAge(days: nil))
        #expect(age?.isStale == true)
    }
}

@Test func otherSectionsAreNeverStale() {
    for section in [SectionKind.doing, .ready, .done, .dropped] {
        #expect(item(checked: nil).checkAge(in: section, today: "2026-12-06") == nil)
        #expect(item(checked: "2020-01-01").checkAge(in: section, today: "2026-12-06") == nil)
    }
    #expect(item(checked: nil).checkAge(in: nil, today: "2026-12-06") == nil)
}

@Test func unparseableDateCountsAsNeverChecked() {
    for bad in ["last week", "2026-13-01", "2026-02-30", "26-11-2026", ""] {
        let age = item(checked: bad).checkAge(in: .open, today: "2026-12-06")
        #expect(age == CheckAge(days: nil), "\(bad)")
        #expect(age?.isStale == true)
    }
}

@Test func trailingNoteAfterDateIsIgnored() {
    let age = item(checked: "2026-11-26, still wanted per spec section 4.").checkAge(in: .open, today: "2026-12-06")
    #expect(age == CheckAge(days: 10))
    #expect(age?.isStale == false)
}

@Test func daysCountAcrossMonthsAndYears() {
    #expect(item(checked: "2026-12-20").checkAge(in: .open, today: "2027-01-03") == CheckAge(days: 14))
    #expect(item(checked: "2026-12-07").checkAge(in: .open, today: "2026-12-06") == CheckAge(days: 0))
}
