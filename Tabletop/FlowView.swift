import SwiftUI
import TabletopKit

extension BoardLayout {
    /// The one switch for Flow: false takes it off every board, and a stored choice for it then reads as List.
    static let showsFlow = true

    /// The views a board can be shown in here.
    static let offered = offered(flow: showsFlow)
}

/// The items that are not done, from left to right by what they depend on. TabletopKit decides what stands where
/// (`DependencyFlow`). A search dims what does not match and leaves every card where it is.
struct FlowBoard: View {
    @Environment(\.locale) private var locale
    @Environment(\.horizontalSizeClass) private var sizeClass
    let doc: BacklogDocument
    let query: String
    @Binding var editing: String?
    private let flow: DependencyFlow
    private let matches: Set<String>

    @FocusState private var focused: String?
    /// The focus came to the board less than a second ago and has not moved since.
    @State private var arrived = false
    @ScaledMetric private var cardWidth = 210.0
    private let margin = 16.0
    private var gap: Double { sizeClass == .compact ? 40 : 52 }

    init(doc: BacklogDocument, query: String, editing: Binding<String?>) {
        self.doc = doc
        self.query = query
        _editing = editing
        flow = DependencyFlow(doc)
        matches = flow.matches(query)
    }

    private var searching: Bool { !BacklogSearch.isEmpty(query) }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width - 2 * margin
            // A card stays readable down to 130 pt, more with larger text.
            let fit = FlowFit(board: geo.size.width, columns: flow.columns.count, card: cardWidth, narrowest: cardWidth * 130 / 210, gap: gap, inset: inset)
            ScrollViewReader { scroll in
                ScrollView([.horizontal, .vertical]) {
                    VStack(alignment: .leading, spacing: 16) {
                        notes.frame(width: max(0, width), alignment: .leading).padding(.horizontal, -turnRoom)
                        if flow.hasDependencies {
                            chart(cardWidth: fit.cardWidth)
                                // The message that nothing matches stands in its place.
                                .opacity(matches.isEmpty ? 0 : 1)
                        } else {
                            ContentUnavailableView("No item that is still to do depends on another item, so there is no flow to show.",
                                                   systemImage: BoardLayout.flow.symbol)
                                .frame(width: max(0, width))
                        }
                    }
                    .frame(minWidth: max(0, geo.size.width - 2 * inset), minHeight: max(0, geo.size.height - 2 * margin), alignment: .topLeading)
                }
                // Margins, not padding: a card that is scrolled to then stops there too, with room for its focus ring.
                .contentMargins(.horizontal, inset, for: .scrollContent)
                .contentMargins(.vertical, margin, for: .scrollContent)
                .modifier(RestOnColumn(fit: fit))
                .modifier(HoldOnArrival(arrived: $arrived) { if let focused { scroll.scrollTo(DependencyFlow.Slot.node(focused)) } })
                #if os(iOS)
                // Beside the camera of an iPhone on its side there is room for half a card.
                .clipShape(BoardSides())
                #endif
                .defaultScrollAnchor(.topLeading)
                .onChange(of: focused) { old, id in
                    if let id { withAnimation(old == nil ? nil : .default) { scroll.scrollTo(DependencyFlow.Slot.node(id)) } }
                    #if os(iOS)
                    arrived = old == nil
                    if arrived { Task { try? await Task.sleep(for: .seconds(1)); arrived = false } }
                    #endif
                }
                .onChange(of: query) {
                    guard searching, let column = cards.firstIndex(where: { !matches.isDisjoint(with: $0) }),
                          let first = cards[column].first(where: matches.contains) else { return }
                    // Without animation: one that is still running for the letter before swallowed this one on an iPad.
                    scroll.scrollTo(DependencyFlow.Slot.node(first), anchor: UnitPoint(x: fit.anchor(column), y: 0.5))
                }
            }
        }
        #if os(iOS)
        .background(Color(.systemGroupedBackground))
        // It scrolls sideways as well, so a large title has nothing to shrink with.
        .navigationBarTitleDisplayMode(.inline)
        // As in Kanban: with a keyboard on an iPad the arrows start at the first card.
        .onAppear { Task { focused = cards.joined().first } }
        #endif
    }

    /// What the list says above its items too, and which items wait for each other.
    @ViewBuilder
    private var notes: some View {
        let warnings = doc.guidelineWarnings
        if !warnings.isEmpty || !flow.cycles.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(warnings, id: \.self) { WarningLabel(warning: $0) }
                ForEach(flow.cycles, id: \.self) { ids in
                    Label {
                        if ids.count == 1 {
                            Text("\(ids[0]) depends on itself.")
                        } else {
                            Text("\(ids.joined(separator: ", ")) depend on each other in a circle, so none of them can go first.")
                        }
                    } icon: {
                        Image(systemName: "arrow.triangle.2.circlepath").foregroundStyle(.red)
                    }
                    .font(.callout)
                }
            }
        }
    }

    // MARK: Cards and lines

    /// Room beside the first and last column for the lines that turn back.
    private var turnRoom: Double { flow.cycles.isEmpty ? 0 : gap / 2 }
    private var inset: Double { margin + turnRoom }

    private func chart(cardWidth: Double) -> some View {
        let slots = flow.columns.flatMap { $0 }
        return FlowColumns(flow: flow, width: cardWidth, gap: gap) {
            ForEach(slots, id: \.self) { slot in
                Group {
                    switch slot {
                    case .node(let id): node(flow.nodes[id]!)
                    case .pass: Color.clear.frame(height: 8).accessibilityHidden(true)
                    }
                }
                .anchorPreference(key: SlotBounds.self, value: .bounds) { [slot: $0] }
            }
        }
        .backgroundPreferenceValue(SlotBounds.self) { bounds in
            GeometryReader { geo in
                // Those of a cycle last, so they lie on top, and a little lower at a card where another line ends too.
                let ends = Set(flow.segments.filter { !$0.inCycle }.map(\.to))
                ForEach(flow.segments.filter { !$0.inCycle } + flow.segments.filter(\.inCycle), id: \.self) { segment in
                    if let from = bounds[segment.from], let to = bounds[segment.to] {
                        FlowLine(segment: segment, from: geo[from], to: geo[to], turn: gap / 2, low: segment.inCycle && ends.contains(segment.to))
                    }
                }
            }
            .opacity(searching ? 0.35 : 1)
            .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private func node(_ node: DependencyFlow.Node) -> some View {
        let dimmed = !matches.contains(node.id)
        if let item = node.item, let kind = node.kind {
            FlowCard(item: item, kind: kind, closed: node.closed)
                .opacity(dimmed ? 0.35 : 1)
                .contentShape(.rect(cornerRadius: 8))
                .onTapGesture { editing = item.id }
                .focusable(interactions: [.activate, .edit])
                .focused($focused, equals: item.id)
                .onKeyPress(keys: [.return, .space, .leftArrow, .rightArrow, .upArrow, .downArrow]) { press($0.key, on: item.id) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: spoken(node, item, kind)))
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { editing = item.id }
                // VoiceOver cannot hear what is dimmed, so while searching it gets the matches only.
                .accessibilityHidden(dimmed)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: node.id).font(.caption.monospaced())
                Text("archived or missing").font(.callout)
            }
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(.secondary, style: StrokeStyle(lineWidth: 1, dash: [4, 3])) }
            .opacity(dimmed ? 0.35 : 1)
            .accessibilityElement(children: .combine)
            .accessibilityHidden(dimmed)
        }
    }

    /// The card in one sentence, with what the lines and the quiet line show.
    private func spoken(_ node: DependencyFlow.Node, _ item: BacklogItem, _ kind: SectionKind) -> String {
        var parts = [item.id, item.title] + [item.priority?.rawValue, kind.rawValue].compactMap { $0 }
        if !node.dependencies.isEmpty {
            let names = node.dependencies.map { d in
                switch d {
                case .item(let id, _, let kind): kind.isClosed ? "\(id) \(kind.rawValue)" : id
                case .missing(let id): "\(id) \(locale.text("archived or missing"))"
                case .itself(let id): id
                }
            }
            parts.append(locale.text("Depends on \(names.joined(separator: ", "))"))
        }
        return parts.joined(separator: ", ")
    }

    // MARK: Keyboard

    /// The IDs of the items in each column, without the missing ones: those do nothing.
    private var cards: [[String]] {
        flow.columns.map { $0.compactMap { if case .node(let id) = $0, flow.nodes[id]?.item != nil { id } else { nil } } }
    }

    /// Return and Space open the card. Up and down walk its column; left and right follow a line when there is one.
    private func press(_ key: KeyEquivalent, on id: String) -> KeyPress.Result {
        let cards = cards
        guard let x = cards.firstIndex(where: { $0.contains(id) }), let y = cards[x].firstIndex(of: id) else { return .ignored }
        switch key {
        case .return, .space:
            editing = id
        case .upArrow, .downArrow:
            let next = y + (key == .upArrow ? -1 : 1)
            if cards[x].indices.contains(next) { focused = cards[x][next] }
        default:
            let way = key == .leftArrow ? Array(cards[..<x].reversed()) : Array(cards[(x + 1)...])
            let linked = Set(key == .leftArrow ? flow.connectors.filter { $0.to == id }.map(\.from) : flow.connectors.filter { $0.from == id }.map(\.to))
            if let next = way.joined().first(where: linked.contains) {
                focused = next
            } else if let column = way.first(where: { !$0.isEmpty }) {
                focused = column[min(y, column.count - 1)]
            }
        }
        return .handled
    }
}

/// The section by its colour, symbol and name; what is Done or Dropped already in a quiet line.
private struct FlowCard: View {
    @AppStorage("density", store: .app) private var density = Density.default
    let item: BacklogItem
    let kind: SectionKind
    let closed: [Dependency]

    var body: some View {
        VStack(alignment: .leading, spacing: density.rowSpacing) {
            // One line, or two where the text is too large for it.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { number; Spacer(minLength: 4); section }
                VStack(alignment: .leading, spacing: 4) { HStack(spacing: 6) { number }; section }
            }
            Text(item.title)
                #if os(macOS)
                .fontWeight(.medium)
                #endif
                .fixedSize(horizontal: false, vertical: true)
            if !closed.isEmpty { closedLine.font(.caption).foregroundStyle(.secondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8 + density.rowPadding)
        .cardSurface()
    }

    @ViewBuilder
    private var number: some View {
        Text(item.id).font(.caption.monospaced()).foregroundStyle(.secondary).lineLimit(1).fixedSize()
        if let p = item.priority { PriorityBadge(priority: p).fixedSize() }
    }

    private var section: some View {
        HStack(spacing: 4) {
            Image(systemName: kind.symbol).foregroundStyle(kind.tint)
            Text(kind.rawValue).foregroundStyle(.secondary)
        }
        .font(.caption)
        .fixedSize()
    }

    private var closedLine: Text {
        closed.enumerated().reduce(Text(verbatim: "")) { text, next in
            guard case .item(let id, _, let kind) = next.element else { return text }
            return text + Text(verbatim: next.offset == 0 ? "" : ", ") + Text(Image(systemName: kind.symbol)) + Text(verbatim: "\u{00A0}\(id) \(kind.rawValue)")
        }
    }
}

// MARK: Scrolling

/// Sideways scrolling comes to rest with whole columns on the board, however it was scrolled. Up and down stays free.
private struct RestOnColumn: ViewModifier {
    let fit: FlowFit

    @State private var position = ScrollPosition()
    @State private var spot = CGPoint.zero
    @State private var phase = ScrollPhase.idle
    /// The column at the left edge at rest, how far down, and the widths that was with: the column stays there when the
    /// board is resized.
    @State private var rest: Rest?

    private struct Rest: Equatable { var column: Int; var y: Double; var fit: FlowFit }
    private struct Moment: Equatable { var spot: CGPoint; var phase: ScrollPhase; var fit: FlowFit }

    func body(content: Content) -> some View {
        content
            .scrollTargetBehavior(Columns(fit: fit, rest: rest))
            .scrollPosition($position)
            .onScrollGeometryChange(for: CGPoint.self) {
                CGPoint(x: $0.contentOffset.x + $0.contentInsets.leading, y: $0.contentOffset.y + $0.contentInsets.top)
            } action: { spot = $1 }
            .onScrollPhaseChange { phase = $1 }
            // What does not go through the scroll target: a scroll bar, the focus, another board size.
            .task(id: Moment(spot: spot, phase: phase, fit: fit)) {
                guard phase == .idle else { return }
                repeat { do { try await Task.sleep(for: .milliseconds(150)) } catch { return } } while holdsScroller
                let resized = rest.map { $0.fit != fit } ?? false
                let column = rest.map { resized ? $0.column : fit.column(from: $0.column, to: spot.x) } ?? fit.column(at: spot.x)
                rest = Rest(column: column, y: spot.y, fit: fit)
                let x = fit.stop(column)
                guard abs(x - spot.x) > 0.5 else { return }
                withAnimation(resized ? nil : .default) { position.scrollTo(x: x, y: spot.y) }
            }
    }

    /// Dragging a scroll bar has no phase of its own.
    private var holdsScroller: Bool {
        #if os(macOS)
        NSEvent.pressedMouseButtons != 0
        #else
        false
        #endif
    }

    private struct Columns: ScrollTargetBehavior {
        let fit: FlowFit
        let rest: Rest?
        func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
            // The target of `scrollTo` is a single card, which comes with its place on the board.
            guard target.rect.width >= context.containerSize.width else { return }
            let x = target.rect.minX
            var column = fit.column(at: x)
            #if os(macOS)
            // A mouse wheel comes in here a few turns at a time. Scrolling up or down does not change the column.
            if let rest, rest.fit == fit, abs(x - fit.stop(rest.column)) > abs(target.rect.minY - rest.y) {
                column = fit.column(from: rest.column, to: x)
            }
            #endif
            target.rect.origin.x = fit.stop(column)
        }
    }
}

#if os(iOS)
/// Cuts off at the sides only: under the bars the cards scroll on.
private struct BoardSides: Shape {
    func path(in rect: CGRect) -> Path { Path(rect.insetBy(dx: 0, dy: -1000)) }
}
#endif

// MARK: Drawing

private struct SlotBounds: PreferenceKey {
    static let defaultValue: [DependencyFlow.Slot: Anchor<CGRect>] = [:]
    static func reduce(value: inout [DependencyFlow.Slot: Anchor<CGRect>], nextValue: () -> [DependencyFlow.Slot: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}

/// The columns side by side. A card stands level with what it depends on where there is room, else below the one above it.
private struct FlowColumns: Layout {
    /// The subviews of each column, and for each subview the ones a line comes from in the column before.
    private var columns: [[Int]] = []
    private var before: [[Int]]
    let width: Double
    let gap: Double
    private let spacing = 14.0

    init(flow: DependencyFlow, width: Double, gap: Double) {
        self.width = width
        self.gap = gap
        var number: [DependencyFlow.Slot: Int] = [:], column: [Int] = []
        for (c, slots) in flow.columns.enumerated() {
            columns.append(Array(number.count..<number.count + slots.count))
            for slot in slots { number[slot] = number.count; column.append(c) }
        }
        before = Array(repeating: [], count: column.count)
        for s in flow.segments {
            let from = number[s.from]!, to = number[s.to]!
            if column[from] < column[to] { before[to].append(from) }
        }
    }

    /// Where each subview goes. Emptied by SwiftUI when a card changes.
    struct Cache { var width = -1.0; var frames: [CGRect] = [] }
    func makeCache(subviews: Subviews) -> Cache { Cache() }

    private func fill(_ cache: inout Cache, _ subviews: Subviews) {
        guard cache.width != width || cache.frames.count != subviews.count else { return }
        var frames = [CGRect](repeating: .zero, count: subviews.count)
        for (c, column) in columns.enumerated() {
            var top = 0.0
            for i in column where i < subviews.count {
                let height = subviews[i].sizeThatFits(ProposedViewSize(width: width, height: nil)).height
                if !before[i].isEmpty {
                    top = max(top, before[i].reduce(0) { $0 + frames[$1].midY } / Double(before[i].count) - height / 2)
                }
                frames[i] = CGRect(x: Double(c) * (width + gap), y: top, width: width, height: height)
                top += height + spacing
            }
        }
        cache = Cache(width: width, frames: frames)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        fill(&cache, subviews)
        return CGSize(width: cache.frames.map(\.maxX).max() ?? 0, height: cache.frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        fill(&cache, subviews)
        for (i, frame) in cache.frames.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: ProposedViewSize(frame.size))
        }
    }
}

/// One piece of line. It ends in an arrow at a card, and runs on to the far side of a place it only passes.
/// In a cycle it is dashed as well as red.
private struct FlowLine: View {
    let segment: DependencyFlow.Segment
    let from: CGRect
    let to: CGRect
    /// How far a line that turns back goes past its column.
    let turn: Double
    let low: Bool

    var body: some View {
        let color = segment.inCycle ? Color.red : Color.gray.mix(with: .primary, by: 0.25)
        line.stroke(color, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: segment.inCycle ? [5, 4] : []))
        if endsAtCard { arrow.fill(color) }
    }

    private var endsAtCard: Bool { if case .node = segment.to { true } else { false } }
    private var goesBack: Bool {
        [segment.from, segment.to].contains { if case .pass(_, .back, _) = $0 { true } else { false } }
    }
    /// Where the arrow touches the card.
    private var tip: CGPoint { CGPoint(x: to.minX - 1, y: to.midY + (goesBack || low ? min(12, to.height / 4) : 0)) }

    private var line: Path {
        Path { p in
            let sameColumn = from.minX == to.minX
            if goesBack, endsAtCard {
                p.move(to: CGPoint(x: from.minX, y: from.midY))
                p.addCurve(to: CGPoint(x: tip.x - 6, y: tip.y), control1: CGPoint(x: from.minX - turn, y: from.midY), control2: CGPoint(x: tip.x - turn, y: tip.y))
            } else if goesBack {
                let start = sameColumn ? from.maxX : from.minX, reach = sameColumn ? turn : (from.minX - to.maxX) / 2
                p.move(to: CGPoint(x: start, y: from.midY))
                p.addCurve(to: CGPoint(x: to.maxX, y: to.midY), control1: CGPoint(x: start + (sameColumn ? reach : -reach), y: from.midY), control2: CGPoint(x: to.maxX + reach, y: to.midY))
                p.addLine(to: CGPoint(x: to.minX, y: to.midY))
            } else {
                let end = endsAtCard ? CGPoint(x: tip.x - 6, y: tip.y) : CGPoint(x: to.minX, y: to.midY), middle = (from.maxX + end.x) / 2
                p.move(to: CGPoint(x: from.maxX, y: from.midY))
                p.addCurve(to: end, control1: CGPoint(x: middle, y: from.midY), control2: CGPoint(x: middle, y: end.y))
                if !endsAtCard { p.addLine(to: CGPoint(x: to.maxX, y: to.midY)) }
            }
        }
    }

    private var arrow: Path {
        Path { p in
            p.move(to: tip)
            p.addLine(to: CGPoint(x: tip.x - 8, y: tip.y - 4.5))
            p.addLine(to: CGPoint(x: tip.x - 8, y: tip.y + 4.5))
            p.closeSubpath()
        }
    }
}
