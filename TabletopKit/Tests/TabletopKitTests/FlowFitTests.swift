import Testing
@testable import TabletopKit

struct FlowFitTests {
    /// The measures of the app: at compact width a gap of 40, else 52; the insets are wider beside a cycle.
    private func fit(_ board: Double, columns: Int, card: Double = 210, compact: Bool = false, cycle: Bool = false) -> FlowFit {
        let gap = compact ? 40.0 : 52
        return FlowFit(board: board, columns: columns, card: card, narrowest: card * 0.62, gap: gap, inset: 16 + (cycle ? gap / 2 : 0))
    }

    @Test func aFlowThatFitsKeepsItsCards() {
        let two = fit(744, columns: 2)
        #expect(two.cardWidth == 210)
        #expect(two.visible == 2)
        #expect(two.stop(1) == 0)
        #expect(fit(504, columns: 2).cardWidth == 210)
        #expect(fit(503, columns: 2).cardWidth < 210)
    }

    @Test func showsAsManyWholeCardsAsStayReadable() {
        // iPhone 17 Pro and SE, an upright iPad mini, a Mac window of 900 pt beside the repo list.
        #expect(fit(402, columns: 9, compact: true).visible == 2)
        #expect(fit(402, columns: 9, compact: true).cardWidth == 165)
        #expect(fit(375, columns: 5, compact: true, cycle: true).visible == 2)
        #expect(fit(744, columns: 9).visible == 3)
        #expect(fit(660, columns: 9).visible == 3)
        // Fewer columns than would fit at that width share the board.
        #expect(fit(480, columns: 2).visible == 2)
        // At the largest text size one card has the board.
        let large = fit(402, columns: 9, card: 655, compact: true)
        #expect(large.visible == 1)
        #expect(large.cardWidth == 370)
        // Too narrow for two cards that can be read.
        #expect(fit(320, columns: 3, compact: true, cycle: true).visible == 1)
    }

    /// On any board, at every stop, each column is either whole on the board or wholly outside it.
    @Test func noStopCutsACard() {
        for compact in [true, false] { for cycle in [true, false] { for card in [180.0, 210, 655] {
            let inset = 16 + (cycle ? (compact ? 20.0 : 26) : 0)
            for board in stride(from: 280.0, through: 1800, by: 7) { for columns in 1...12 {
                let f = fit(board, columns: columns, card: card, compact: compact, cycle: cycle)
                for first in 0..<columns {
                    let whole = (0..<columns).filter { c in
                        let left = inset + Double(c) * f.step - f.stop(first), right = left + f.cardWidth
                        let inside = left > inset - 0.01 && right < board - inset + 0.01
                        #expect(inside || right < 0.01 || left > board - 0.01, "\(board) \(columns) \(first) \(c)")
                        return inside
                    }
                    #expect(whole.count == f.visible)
                }
            } }
        } } }
    }

    @Test func comesToRestAtAColumn() {
        let f = fit(402, columns: 5, compact: true)
        #expect(f.step == 205)
        #expect(f.column(at: 100) == 0)
        #expect(f.column(at: 110) == 1)
        #expect(f.column(at: -40) == 0)
        #expect(f.column(at: 5000) == 3)
        #expect(f.stop(3) == 615)
        #expect(f.stop(4) == 615)
        // Step by step with a mouse wheel, either way, and not past the ends.
        #expect(f.column(from: 1, to: 235) == 2)
        #expect(f.column(from: 1, to: 175) == 0)
        #expect(f.column(from: 1, to: 208) == 1)
        #expect(f.column(from: 1, to: 600) == 3)
        #expect(f.column(from: 3, to: 650) == 3)
        #expect(f.column(from: 0, to: -30) == 0)
    }

    @Test func aMatchStandsInTheMiddleWithoutCuttingACard() {
        let three = fit(744, columns: 6)
        #expect((0..<6).map(three.anchor) == [0, 0.5, 0.5, 0.5, 0.5, 1])
        let two = fit(402, columns: 4, compact: true)
        #expect((0..<4).map(two.anchor) == [0, 1, 1, 1])
        #expect(fit(402, columns: 4, card: 655, compact: true).anchor(2) == 0)
    }
}
