/// How wide the cards of a Flow are on a board, and where scrolling sideways comes to rest, so that no card is cut
/// off (B-179). A flow that fits keeps its own card width. A wider one shows as many whole columns as fit, between
/// its insets: the next column starts beyond the edge.
public struct FlowFit: Equatable, Sendable {
    public let cardWidth: Double
    /// From one column to the next.
    public let step: Double
    /// How many columns are whole on the board at once.
    public let visible: Int
    public let columns: Int

    /// `inset` is the room beside the first and last visible column. It must not be larger than `gap`.
    public init(board: Double, columns: Int, card: Double, narrowest: Double, gap: Double, inset: Double) {
        let room = max(0, board - 2 * inset)
        func width(_ count: Int) -> Double { max(0, (room - Double(count - 1) * gap) / Double(count)) }
        self.columns = columns
        if columns == 0 || width(columns) >= card {
            visible = max(1, columns)
            cardWidth = card
        } else {
            // The number that brings a card nearest to its own width. Two where that would be one, if a card can still
            // be read then: a line from card to card is what Flow is for.
            var count = max(1, Int(((room + gap) / (card + gap)).rounded()))
            if count == 1, width(2) >= narrowest { count = 2 }
            visible = min(count, columns)
            cardWidth = width(visible)
        }
        step = cardWidth + gap
    }

    /// The last column that can be the first one on the board.
    private var last: Int { max(0, columns - visible) }

    /// The column at the left edge when scrolling stops at or near `x`.
    public func column(at x: Double) -> Int { min(max(0, Int((x / step).rounded())), last) }

    /// The column at the left edge after a scroll by hand from `column` to `x`. A few turns of a mouse wheel go on to
    /// the next column, where the nearest one would be back at the start.
    public func column(from column: Int, to x: Double) -> Int {
        let nearest = self.column(at: x), moved = x - stop(column)
        guard nearest == column, abs(moved) > 8 else { return nearest }
        return min(max(0, column + (moved > 0 ? 1 : -1)), last)
    }

    /// How far the flow is scrolled with this column at the left edge.
    public func stop(_ column: Int) -> Double { Double(min(max(0, column), last)) * step }

    /// Where a column stands on the board, from 0 at the left to 1 at the right, once it is scrolled as near to the
    /// middle as it goes without cutting off a card.
    public func anchor(_ column: Int) -> Double {
        guard visible > 1 else { return 0 }
        let first = min(max(0, column - visible / 2), last)
        return Double(column - first) / Double(visible - 1)
    }
}
