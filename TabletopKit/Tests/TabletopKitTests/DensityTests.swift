import Testing
@testable import TabletopKit

@Suite struct DensityTests {
    @Test func casesHaveStableRawValues() {
        #expect(Density.allCases == [.compact, .normal, .spacious])
        #expect(Density.allCases.map(\.rawValue) == ["compact", "normal", "spacious"])
        #expect(Density.allCases.map(\.label) == ["Compact", "Normal", "Spacious"])
    }

    @Test func defaultIsNormal() {
        #expect(Density.default == .normal)
        #expect(Density(stored: nil) == .normal)
    }

    @Test func unknownStoredValueFallsBackToNormal() {
        #expect(Density(stored: "spatious") == .normal)
        #expect(Density(stored: "") == .normal)
        #expect(Density(stored: "Compact") == .normal)
        #expect(Density(stored: "compact") == .compact)
        #expect(Density(stored: "spacious") == .spacious)
    }

    @Test func metricsAreStrictlyOrdered() {
        let (c, n, s) = (Density.compact, Density.normal, Density.spacious)
        #expect(c.rowPadding < n.rowPadding && n.rowPadding < s.rowPadding)
        #expect(c.rowSpacing < n.rowSpacing && n.rowSpacing < s.rowSpacing)
        #expect(c.minRowHeight < n.minRowHeight && n.minRowHeight < s.minRowHeight)
        #expect(c.macSidebarRowPadding < n.macSidebarRowPadding && n.macSidebarRowPadding < s.macSidebarRowPadding)
    }

    @Test func macSidebarNormalHasRoomBeyondTheOldRow() {
        // The Mac sidebar rows had no padding of their own at Normal; B-046 gave them room.
        #expect(Density.normal.macSidebarRowPadding > 0)
    }

    @Test func groupsStandFurtherApartThanRows() {
        let gaps = Density.allCases.map(\.sectionGap)
        #expect(gaps == gaps.sorted() && Set(gaps).count == 3)
        for d in Density.allCases { #expect(d.sectionGap > d.rowPadding) }
    }

    @Test func normalKeepsTodaysRow() {
        #expect(Density.normal.rowPadding == 2)
        #expect(Density.normal.rowSpacing == 4)
        #expect(Density.normal.secondaryLineLimit == 2)
        #expect(Density.compact.secondaryLineLimit == 1)
    }
}
