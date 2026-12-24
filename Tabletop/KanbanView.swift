import SwiftUI
import TabletopKit
import UniformTypeIdentifiers

extension BoardLayout {
    func title(_ l: Locale) -> String {
        switch self {
        case .list: l.text("List")
        case .kanban: l.text("Kanban")
        case .flow: l.text("Flow")
        }
    }

    var symbol: String {
        switch self {
        case .list: "list.bullet"
        case .kanban: "rectangle.split.3x1"
        case .flow: "flowchart"
        }
    }
}

/// Which way the board is shown: a segmented control where there is room, one button with a menu at compact width.
struct BoardLayoutPicker: View {
    @Binding var layout: BoardLayout
    let compact: Bool
    /// Keep the segments at their own width: iPadOS squeezes them on a full bar until their icons touch.
    let crowded: Bool
    @Environment(\.locale) private var locale

    var body: some View {
        if compact {
            Menu {
                picker.pickerStyle(.inline)
            } label: {
                Label(layout.title(locale), systemImage: layout.symbol)
            }
            // In one label: a toolbar menu drops the value.
            .accessibilityLabel(Text(verbatim: "\(locale.text("View as")): \(layout.title(locale))"))
        } else {
            picker.pickerStyle(.segmented)
                #if os(iOS)
                .fixedSize(horizontal: crowded, vertical: false)
                #endif
                .help("View as")
        }
    }

    private var picker: some View {
        Picker("View as", selection: $layout) {
            ForEach(BoardLayout.offered) { layout in
                // The Mac names a segment after its symbol ("Column View") unless the image has a label of its own.
                Label { Text(layout.title(locale)) } icon: { Image(systemName: layout.symbol).accessibilityLabel(layout.title(locale)) }.tag(layout)
            }
        }
        .accessibilityLabel("View as")
    }
}

/// ⌘1, ⌘2 and on choose the view from the keyboard, as in the board's toolbar.
struct BoardLayoutCommands: Commands {
    @FocusedBinding(\.boardLayout) private var layout
    @AppStorage(AppLanguage.storageKey, store: .app) private var language = AppLanguage.system

    var body: some Commands {
        CommandGroup(before: .sidebar) {
            ForEach(Array(BoardLayout.offered.enumerated()), id: \.element) { i, choice in
                Toggle(choice.title(language.locale), isOn: Binding { layout == choice } set: { _ in layout = choice })
                    .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")), modifiers: .command)
                    .disabled(layout == nil)
            }
            Divider()
        }
    }
}

/// The board as columns, one per section except Dropped. A card dropped on another column, or moved by its menu,
/// by VoiceOver or with ⌘← and ⌘→, goes through `move`, which asks or refuses as the list's drag does.
struct KanbanBoard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass
    let repo: RepoRef
    let doc: BacklogDocument
    let query: String
    @Binding var editing: String?
    @Binding var prompt: ItemPrompt?
    let move: (String, SectionKind) -> Void

    /// The one column that shows at compact width.
    @State private var column = SectionKind.doing
    /// The card being dragged, so its own column does not offer itself.
    @State private var dragged: String?
    /// The column a card is held over.
    @State private var target: SectionKind?
    @FocusState private var focused: String?
    /// The card the keyboard goes to.
    @State private var next: String?
    /// The focus came to the board less than a second ago and has not moved since.
    @State private var arrived = false
    #if os(macOS)
    private let menuSize = 32.0, margin = 16.0, gap = 12.0
    #else
    // Tight enough for all five columns on an upright 11-inch iPad.
    private let menuSize = 44.0, margin = 12.0, gap = 8.0
    #endif
    @ScaledMetric private var minColumnWidth = 155.0

    var body: some View {
        ScrollViewReader { scroll in
            Group { if sizeClass == .compact { oneColumn } else { allColumns } }
                // Scroll first: a card further down is only drawn, and can only take the focus, once it is near.
                .onChange(of: next) {
                    guard let id = next else { return }
                    next = nil
                    scroll.scrollTo(id)
                    Task { focused = id }
                }
                #if os(iOS)
                .onChange(of: focused) { old, _ in
                    arrived = old == nil
                    if arrived { Task { try? await Task.sleep(for: .seconds(1)); arrived = false } }
                }
                #endif
        }
            #if os(iOS)
            .background(Color(.systemGroupedBackground))
            // With a keyboard on an iPad the arrows start at the first card; on the Mac Tab goes to the cards.
            .onAppear { Task { focused = BoardLayout.kanbanColumns.lazy.compactMap { items(in: $0).first?.id }.first } }
            #endif
    }

    private func items(in kind: SectionKind) -> [BacklogItem] {
        doc.items(in: kind).filter { BacklogSearch.matches($0, query: query) }
    }

    private var allColumns: some View {
        VStack(spacing: 0) {
            warnings.padding(.horizontal, margin).padding(.top, 12)
            GeometryReader { geo in
                let columns = BoardLayout.kanbanColumns
                let width = (geo.size.width - 2 * margin - gap * Double(columns.count - 1)) / Double(columns.count)
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: gap) {
                        ForEach(columns, id: \.self) { columnView($0).frame(width: max(minColumnWidth, width)) }
                    }
                    .padding(.horizontal, margin)
                    .padding(.vertical, 12)
                    .frame(height: geo.size.height)
                }
            }
        }
        #if os(iOS)
        // The columns scroll by themselves, so a large title has nothing to shrink with and ran into the toolbar.
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private func columnView(_ kind: SectionKind) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) { columnName(kind); Spacer(minLength: 0) }
                .font(.headline)
                .padding([.horizontal, .top], 12)
                .padding(.bottom, 4)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
            // Margins, not padding: a card the arrow keys scroll to then keeps room for its focus ring too.
            ScrollView { cards(kind) }
                .contentMargins(8, for: .scrollContent)
                .modifier(HoldOnArrival(arrived: $arrived) { next = focused })
        }
        .accessibilityElement(children: .contain)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(.quaternary.opacity(target == kind ? 1 : 0.4), in: .rect(cornerRadius: 12))
        .contentShape(Rectangle())
        .onDrop(of: [.plainText], delegate: ColumnDrop(kind: kind, from: dragged.flatMap(doc.sectionKind), target: $target) { drop($0, on: kind) })
    }

    private var oneColumn: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                warnings
                Menu {
                    Picker("Column", selection: $column) {
                        ForEach(BoardLayout.kanbanColumns, id: \.self) { kind in
                            Label { Text(verbatim: "\(kind.rawValue) \(items(in: kind).count)") } icon: { Image(systemName: kind.symbol) }.tag(kind)
                        }
                    }
                    .pickerStyle(.inline)
                } label: {
                    HStack(spacing: 6) {
                        columnName(column)
                        Image(systemName: "chevron.up.chevron.down").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    }
                    .font(.headline)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Column")
                .accessibilityValue(Text(verbatim: "\(column.rawValue), \(items(in: column).count)"))
                .accessibilityAddTraits(.isHeader)
                cards(column)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .padding(.top, -8)
        }
        // Room for the ring under the toolbar when the arrow keys scroll up; the padding above takes it back at rest.
        .contentMargins(.top, 8, for: .scrollContent)
        .modifier(HoldOnArrival(arrived: $arrived) { next = focused })
    }

    /// Section names are the file's own headers, so they stay as written there.
    @ViewBuilder
    private func columnName(_ kind: SectionKind) -> some View {
        Image(systemName: kind.symbol).foregroundStyle(kind.tint).accessibilityHidden(true)
        Text(kind.rawValue)
        Text(verbatim: "\(items(in: kind).count)").foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var warnings: some View {
        let warnings = doc.guidelineWarnings
        if !warnings.isEmpty {
            VStack(alignment: .leading, spacing: 6) { ForEach(warnings, id: \.self) { WarningLabel(warning: $0) } }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func cards(_ kind: SectionKind) -> some View {
        let items = items(in: kind)
        if items.isEmpty {
            // When nothing matches at all, the message over the board says so once.
            Text(BacklogSearch.isEmpty(query) ? "No items" : "No match in this column")
                .opacity(BoardLayout.kanbanColumns.allSatisfy { self.items(in: $0).isEmpty } && !BacklogSearch.isEmpty(query) ? 0 : 1)
                .font(.callout).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(4)
        } else {
            LazyVStack(spacing: 8) { ForEach(items) { card($0, kind) } }
        }
    }

    private func card(_ item: BacklogItem, _ kind: SectionKind) -> some View {
        KanbanCard(item: item, kind: kind, locked: doc.isLocked(item.id))
            .contentShape(.rect(cornerRadius: 8))
            .onTapGesture { editing = item.id }
            #if os(macOS)
            .contextMenu { ItemActions(repo: repo, item: item, kind: kind, prompt: $prompt) }
            #endif
            .focusable(interactions: [.activate, .edit])
            .focused($focused, equals: item.id)
            .onKeyPress(keys: [.return, .space, .leftArrow, .rightArrow, .upArrow, .downArrow]) { press($0, on: item, in: kind) }
            // Closed and locked cards lift too: the drop then says why they cannot move.
            .modifier(CardDrag(enabled: sizeClass != .compact) {
                dragged = item.id
                return NSItemProvider(object: (dragPrefix + item.id) as NSString)
            })
            // The card is one button for VoiceOver, so its menu is beside it and offered as actions.
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { editing = item.id }
            .accessibilityActions {
                // VoiceOver offers them last to first.
                ForEach(BoardLayout.kanbanColumns.filter { $0 != kind }.reversed(), id: \.self) { other in
                    Button("Move to \(other.rawValue)") { move(item.id, other) }
                }
            }
            .overlay(alignment: .topTrailing) {
                Menu { ItemActions(repo: repo, item: item, kind: kind, prompt: $prompt) } label: {
                    Image(systemName: "ellipsis").dynamicTypeSize(...DynamicTypeSize.xxxLarge).frame(width: menuSize, height: menuSize).contentShape(Rectangle())
                }
                .menuIndicator(.hidden)
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Actions")
                .accessibilityHidden(true)
            }
    }

    /// Return and Space open the card, the arrows walk the board, and ⌘← and ⌘→ move the card a column.
    private func press(_ key: KeyPress, on item: BacklogItem, in kind: SectionKind) -> KeyPress.Result {
        let columns = sizeClass == .compact ? [column] : BoardLayout.kanbanColumns
        guard let x = columns.firstIndex(of: kind), let y = items(in: kind).firstIndex(where: { $0.id == item.id }) else { return .ignored }
        switch key.key {
        case .return, .space:
            editing = item.id
        case .upArrow, .downArrow:
            let to = y + (key.key == .upArrow ? -1 : 1), all = items(in: kind)
            if all.indices.contains(to) { next = all[to].id }
        default:
            let step = key.key == .leftArrow ? -1 : 1
            if key.modifiers.contains(.command) {
                if columns.indices.contains(x + step) {
                    move(item.id, columns[x + step])
                    // The card is drawn anew in its other column; the keyboard stays with it.
                    Task { next = item.id }
                }
            } else {
                // Past an empty column to the next one with a card.
                let way = step < 0 ? Array(columns[..<x].reversed()) : Array(columns[(x + 1)...])
                if let cards = way.lazy.map(items(in:)).first(where: { !$0.isEmpty }) { next = cards[min(y, cards.count - 1)].id }
            }
        }
        return .handled
    }

    /// Names the board as well, so a card from another window's board, or any other text, does nothing here.
    private var dragPrefix: String { repo.id + " " }

    private func drop(_ provider: NSItemProvider, on kind: SectionKind) {
        dragged = nil
        _ = provider.loadObject(ofClass: String.self) { text, _ in
            Task { @MainActor in
                guard let text, text.hasPrefix(dragPrefix) else { return }
                move(String(text.dropFirst(dragPrefix.count)), kind)
            }
        }
    }
}

/// On the iPad the arrow that brings the focus to the board also scrolls, past the edge of the first card: scroll back.
/// That scroll has no phase; one by touch does, and goes through.
private struct HoldOnArrival: ViewModifier {
    @Binding var arrived: Bool
    let scrollBack: () -> Void

    func body(content: Content) -> some View {
        content
            .onScrollPhaseChange { _, phase in if phase != .idle { arrived = false } }
            .onScrollGeometryChange(for: Double.self) { $0.contentOffset.y } action: { _, _ in if arrived { scrollBack() } }
    }
}

/// At compact width there is no other column to drop on, so cards stay put there.
private struct CardDrag: ViewModifier {
    let enabled: Bool
    let provider: () -> NSItemProvider

    func body(content: Content) -> some View {
        if enabled { content.onDrag(provider) } else { content }
    }
}

private struct ColumnDrop: DropDelegate {
    let kind: SectionKind
    /// Where the dragged card is now.
    let from: SectionKind?
    @Binding var target: SectionKind?
    let drop: (NSItemProvider) -> Void

    func validateDrop(info: DropInfo) -> Bool { from != kind && info.hasItemsConforming(to: [.plainText]) }
    func dropEntered(info: DropInfo) { target = kind }
    func dropExited(info: DropInfo) { if target == kind { target = nil } }
    func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: .move) }

    func performDrop(info: DropInfo) -> Bool {
        target = nil
        guard let provider = info.itemProviders(for: [.plainText]).first else { return false }
        drop(provider)
        return true
    }
}

/// What a row in the list says, laid out for a narrow column and without the Done when.
private struct KanbanCard: View {
    @Environment(AppModel.self) private var model
    @AppStorage("density", store: .app) private var density = Density.default
    let item: BacklogItem
    let kind: SectionKind
    let locked: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: density.rowSpacing) {
            HStack(spacing: 6) {
                Text(item.id).font(.caption.monospaced()).foregroundStyle(.secondary).lineLimit(1).fixedSize()
                if let p = item.priority { PriorityBadge(priority: p).fixedSize() }
                StaleMark(item: item, kind: kind)
            }
            // Room for the menu, which lies on top.
            .padding(.trailing, 22)
            Text(item.title)
                #if os(macOS)
                .fontWeight(.medium)
                #endif
                .foregroundStyle(kind.isClosed ? .secondary : .primary)
            if kind == .blocked, let question = item.field("Waiting on") {
                Text("Waiting on: \(question)").font(.caption).foregroundStyle(.secondary)
            }
            SprintMark(item: item, locked: locked)
            if let marker = item.agentMarker(in: kind, name: model.waitingName) { AgentMarkerLabel(marker: marker) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8 + density.rowPadding)
        .cardSurface()
    }
}

extension View {
    /// The ground and edge of a card, in Kanban and in Flow.
    func cardSurface() -> some View {
        #if os(macOS)
        let ground = Color(.controlBackgroundColor)
        #else
        let ground = Color(.secondarySystemGroupedBackground)
        #endif
        return background(ground, in: .rect(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(.quaternary) }
    }
}
