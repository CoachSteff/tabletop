import SwiftUI
import TabletopKit

/// A question the app must ask before an item can move: why, what evidence, waiting on what.
enum ItemPrompt: Identifiable {
    case block(String, at: Int? = nil)
    case done(String)
    case drop(String)

    var id: String {
        switch self {
        case .block(let id, _): "block-\(id)"
        case .done(let id): "done-\(id)"
        case .drop(let id): "drop-\(id)"
        }
    }
}

struct BacklogView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    let repo: RepoRef
    /// Looking at the other format in a repo that has both; kept nowhere else.
    @State private var showingOther = false

    var body: some View {
        Group {
            switch model.backlogs[repo] {
            case .loaded, .unreadable:
                board
            case .missing:
                ContentUnavailableView {
                    Label("No backlog yet", systemImage: "list.bullet.rectangle")
                } description: {
                    Text("\(repo.fullName) has no BACKLOG.md.")
                } actions: {
                    Button("Create backlog") { Task { await model.createBacklog(repo) } }
                        .buttonStyle(.borderedProminent)
                }
            case .failed(let message):
                ContentUnavailableView {
                    Label("Could not load", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message(locale))
                } actions: {
                    if model.tokenRejected {
                        Button("Open Settings") { model.showSettings = true }
                            .buttonStyle(.borderedProminent)
                    }
                    Button("Try again") { Task { await model.loadBacklog(repo) } }
                }
            case .upstream(let board):
                UpstreamBoardView(repo: repo, board: board)
            case .loading, nil:
                ProgressView()
            }
        }
        .navigationTitle(repo.name)
        .task { if model.backlogs[repo] == nil { await model.loadBacklog(repo) } }
        #if DEBUG
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-demoOther") { showingOther = true } }
        #endif
    }

    /// What BACKLOG.md holds, or the other format after asking for it. The bar is inside the inset, so the backlog
    /// stays the same view when the other format is found a moment after it opened.
    @ViewBuilder
    private var board: some View {
        let other = model.upstreamBoards[repo]
        if showingOther, let other {
            UpstreamBoardView(repo: repo, board: other)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .top, spacing: 0) { FormatBar(directory: other.directory, showingOther: $showingOther) }
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
        } else {
            Group {
                if case .loaded(let session) = model.backlogs[repo] {
                    BacklogList(repo: repo, session: session)
                } else if case .unreadable(let backlog) = model.backlogs[repo], backlog.reason == .newerFormat {
                    NewerBacklogView(repo: repo, text: backlog.text)
                } else {
                    // Fills the window, so the bar sits at the top of it and not on top of the text.
                    UnreadableBacklogView(repo: repo)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if let other { FormatBar(directory: other.directory, showingOther: $showingOther) }
            }
            #if os(iOS)
            // The bar, or the note that the file is gone, appears just after the list and would cover a large title.
            .navigationBarTitleDisplayMode(other == nil && model.session(repo)?.fileIsGone != true ? .automatic : .inline)
            #endif
        }
    }
}

struct BacklogList: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    @Environment(\.horizontalSizeClass) private var sizeClass
    let repo: RepoRef
    let session: EditSession

    @AppStorage("density", store: .app) private var density = Density.default
    @Environment(\.defaultMinListRowHeight) private var systemMinRowHeight
    @State private var collapsed: Set<SectionKind> = [.done, .dropped]
    @State private var editing: String?
    @State private var adding = false
    @State private var prompt: ItemPrompt?
    @State private var showingStats = false
    @State private var showingAutopilot = false
    /// Bumped when a move is refused, so the List drops the order it drew itself.
    @State private var rowsToken = 0
    /// Finds items by ID or title. While it has text, every section with a match shows open and
    /// `collapsed` is left alone, so clearing it brings back the sections as they were.
    @State private var query = ""
    @FocusState private var searchFocused: Bool
    /// An iPad or Mac board with little room for its toolbar.
    @State private var narrow = false
    /// The most the notes above a board whose file is gone may take.
    @State private var notesHeight = 0.0

    private var searching: Bool { !BacklogSearch.isEmpty(query) }

    private var doc: BacklogDocument { session.current }

    /// This repo's pause, when it is paused (B-033).
    private var repoPause: AutopilotPauseRecord? {
        if case .valid(let s, _) = doc.autopilot(global: model.globalAutopilot) { return s.pause }
        return nil
    }

    /// The pause the backlog's header shows: this repo's own, else one for every repo.
    private var autopilotPause: (record: AutopilotPauseRecord, everywhere: Bool)? {
        if let repoPause { return (repoPause, false) }
        if case .valid(let g) = model.globalAutopilot, let p = g.pause { return (p, true) }
        return nil
    }

    /// How this board is shown, kept per board.
    private var layout: Binding<BoardLayout> {
        Binding { model.boardLayouts[repo] } set: { model.boardLayouts[repo] = $0 }
    }

    private var list: some View {
        List {
            let warnings = doc.guidelineWarnings
            if !warnings.isEmpty {
                Section {
                    ForEach(warnings, id: \.self) { WarningLabel(warning: $0) }
                }
            }
            // One flat list with the section headers as rows, so the List's own drag-to-move
            // can carry an item across a header into another section.
            Section {
                ForEach(rows) { row in
                    switch row {
                    case .header(let kind): header(kind)
                    case .item(let item, let kind): itemRow(item, kind)
                    }
                }
                // While searching, hidden rows sit between the visible ones, so nothing moves.
                .onMove(perform: searching ? nil : move)
                .id(rowsToken)
            }
        }
        .environment(\.defaultMinListRowHeight, density.minRowHeight(system: systemMinRowHeight))
    }

    @ViewBuilder
    private var pauseNote: some View {
        if let pause = autopilotPause {
            Button { showingAutopilot = true } label: {
                AutopilotPauseNote(pause: pause.record, everywhere: pause.everywhere)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    var body: some View {
        // The view chosen in the toolbar. Search, sheets, prompts and toolbar are around it, the same for each.
        Group {
            switch layout.wrappedValue {
            case .list: list
            case .kanban: KanbanBoard(repo: repo, doc: doc, query: query, editing: $editing, prompt: $prompt) { place($0, into: $1, at: nil) }
            case .flow: FlowBoard(doc: doc, query: query, editing: $editing)
            }
        }
        // Above the List, not a row in it: a row inserted on a pause kept its old height on the Mac and was cut off.
        .safeAreaInset(edge: .top, spacing: 0) {
            if session.fileIsGone {
                MissingFileNote(repo: repo, hidden: session.repoIsHidden, unsaved: session.unsavedCount, maxHeight: notesHeight) { pauseNote }
            } else {
                pauseNote.background(.bar)
            }
        }
        .overlay {
            if nothingFound {
                ContentUnavailableView {
                    Label("No matching items", systemImage: "magnifyingglass")
                } description: {
                    if BacklogSearch.results(in: doc, query: query).isEmpty {
                        Text("No item in this backlog has \u{201C}\(query)\u{201D} in its ID or title.")
                    } else if layout.wrappedValue == .flow {
                        Text("Only closed items match. The list shows them.")
                    } else {
                        Text("Only dropped items match. The list shows them.")
                    }
                }
            }
        }
        .searchable(text: $query, prompt: searchPrompt)
        .searchFocused($searchFocused)
        #if os(macOS)
        .background { SearchFieldWidth(on: narrow, views: BoardLayout.offered.count, name: locale.text("Find in backlog")) }
        #endif
        .focusedSceneValue(\.findInBacklog, FindInBacklog { searchFocused = true })
        .focusedSceneValue(\.boardLayout, layout)
        .toolbar { toolbar }
        .onGeometryChange(for: Bool.self) { $0.size.width < (threeViews ? 900 : 700) } action: { narrow = $0 }
        .onGeometryChange(for: Double.self) { [gone = session.fileIsGone] in gone ? $0.size.height * 0.6 : 0 } action: { notesHeight = $0 }
        // A Mac sheet is its own window and does not inherit the locale, so each sheet gets it here.
        .sheet(isPresented: $adding) { AddItemView(repo: repo).appLanguage() }
        .sheet(item: Binding(get: { editing.map(EditingID.init) }, set: { editing = $0?.id })) { e in
            ItemDetailView(repo: repo, item: doc.item(e.id) ?? BacklogItem(id: e.id, title: "", priority: nil))
                .appLanguage()
        }
        .sheet(item: $prompt) { p in PromptView(repo: repo, prompt: p).appLanguage() }
        .onChange(of: model.openItem, initial: true) { _, target in
            guard let target, target.repo == repo else { return }
            editing = target.itemID
            model.openItem = nil
        }
        .keepsBoard(of: editing != nil || adding || prompt != nil || showingStats || showingAutopilot ? repo : nil)
        .sheet(isPresented: $showingStats) { DoneStatsView(stats: doc.doneStats(today: AppModel.today)).appLanguage() }
        .sheet(isPresented: $showingAutopilot) {
            AutopilotSettingsView(repo: repo, initial: doc.autopilot(global: model.globalAutopilot)).appLanguage()
        }
        #if DEBUG
        // With -demo, `-demoOpen B-008` opens that item's detail, for screenshots without tapping.
        .onAppear {
            let args = ProcessInfo.processInfo.arguments
            if let i = args.firstIndex(of: "-demoOpen"), i + 1 < args.count { editing = args[i + 1] }
            if args.contains("-demoStats") { showingStats = true }
            if args.contains("-demoAdd") { adding = true }
            if let i = args.firstIndex(of: "-demoAutopilot"), i + 1 < args.count, args[i + 1] == repo.name { showingAutopilot = true }
        }
        #endif
    }

    /// Whether the search leaves the shown view empty.
    private var nothingFound: Bool {
        guard searching else { return false }
        if layout.wrappedValue == .flow {
            let flow = DependencyFlow(doc)
            return flow.hasDependencies && flow.matches(query).isEmpty
        }
        let found = BacklogSearch.results(in: doc, query: query).map(\.kind)
        return layout.wrappedValue == .kanban ? Set(found).isDisjoint(with: BoardLayout.kanbanColumns) : found.isEmpty
    }

    /// Headers and the items of expanded sections, in file order; while searching, only the
    /// sections with a match and their matching items, collapsed or not.
    private var rows: [Row] {
        if searching {
            return BacklogSearch.results(in: doc, query: query).flatMap { match in
                [Row.header(match.kind)] + match.items.map { Row.item($0, match.kind) }
            }
        }
        return SectionKind.allCases.flatMap { kind in
            [Row.header(kind)] + (collapsed.contains(kind) ? [] : doc.items(in: kind).map { Row.item($0, kind) })
        }
    }

    /// While searching, every match shows whatever is collapsed, so the header is a plain heading.
    private func header(_ kind: SectionKind) -> some View {
        Group {
            if searching {
                headerLabel(kind)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
            } else {
                Button {
                    if collapsed.contains(kind) { collapsed.remove(kind) } else { collapsed.insert(kind) }
                } label: {
                    headerLabel(kind)
                }
                .buttonStyle(.plain)
            }
        }
        .listRowBackground(Color.clear)
        #if os(macOS)
        .listRowSeparator(.hidden)
        #endif
    }

    private func headerLabel(_ kind: SectionKind) -> some View {
        let items = doc.items(in: kind)
        let count = searching ? items.filter { BacklogSearch.matches($0, query: query) }.count : items.count
        return HStack {
            if !searching {
                Image(systemName: "chevron.right")
                    .rotationEffect(.degrees(collapsed.contains(kind) ? 0 : 90))
                    .font(.caption.weight(.semibold))
            }
            Image(systemName: kind.symbol)
                .foregroundStyle(kind.tint)
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(kind.rawValue)
                #if os(macOS)
                // An empty section steps back, so two empty headers in a row do not read as content.
                .foregroundStyle(count == 0 ? .secondary : .primary)
                #endif
            Text(verbatim: "\(count)").foregroundStyle(.secondary)
            Spacer()
        }
        #if os(macOS)
        // Larger than an item title, and set apart from the group above it.
        .font(.title3.weight(.semibold))
        .padding(.vertical, density.paddingBeyondNormal)
        .padding(.top, kind == SectionKind.allCases.first ? 0 : density.sectionGap)
        #else
        .font(.headline)
        .padding(.vertical, density.paddingBeyondNormal)
        #endif
        .contentShape(Rectangle())
    }

    private func itemRow(_ item: BacklogItem, _ kind: SectionKind) -> some View {
        let locked = doc.isLocked(item.id)
        return ItemRow(item: item, kind: kind, locked: locked)
            .contentShape(Rectangle())
            .onTapGesture { editing = item.id }
            // The tap gesture alone gives VoiceOver nothing to press on the Mac.
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { editing = item.id }
            #if os(macOS)
            // On iOS a long press must start a drag, so the actions live in the item detail there.
            .contextMenu { ItemActions(repo: repo, item: item, kind: kind, prompt: $prompt) }
            #endif
            .swipeActions(edge: .trailing) {
                if !kind.isClosed && !locked {
                    Button("Drop") { prompt = .drop(item.id) }.tint(.red)
                    Button("Done") { prompt = .done(item.id) }.tint(.green)
                }
            }
            .moveDisabled(kind.isClosed || locked)
    }

    /// Translate a move in the flat list into a section and an index within it.
    private func move(from source: IndexSet, to destination: Int) {
        let before = model.session(repo)?.ops.count
        defer { if model.session(repo)?.ops.count == before { rowsToken += 1 } }
        var all = rows
        guard let from = source.first, case .item(let item, _) = all[from] else { return }
        all.remove(at: from)
        let slot = destination > from ? destination - 1 : destination
        guard let headerAt = all[..<slot].lastIndex(where: \.isHeader), case .header(let kind) = all[headerAt] else { return }
        place(item.id, into: kind, at: slot - headerAt - 1)
    }

    /// Place an item at `index` in a section, or at its end: reorder within it, move between open sections,
    /// or ask first when a rule needs it. Every view moves items through here.
    private func place(_ id: String, into kind: SectionKind, at index: Int?) {
        guard let from = doc.sectionKind(of: id) else { return }
        if from == kind {
            if let index, doc.items(in: kind).firstIndex(where: { $0.id == id }) != index {
                model.perform(.reorder(id: id, index: index), in: repo)
            }
            return
        }
        if from.isClosed {
            model.message = AppText { $0.text("\(id) is closed and can no longer move.") }
            return
        }
        if doc.isLocked(id) {
            model.message = .error(BacklogRuleError.inSprint(id))
            return
        }
        switch kind {
        case .blocked: prompt = .block(id, at: index)
        case .done: prompt = .done(id)
        case .dropped: prompt = .drop(id)
        default: model.perform(.move(id: id, to: kind, index: index, date: AppModel.today), in: repo)
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button { adding = true } label: { Label("Add item", systemImage: "plus") }
                .keyboardShortcut("n", modifiers: .command)
            Menu {
                Button("Undo last change") { model.undo(repo) }.disabled(!session.canUndo)
                Button("Discard all changes", role: .destructive) { model.discard(repo) }.disabled(!session.canUndo)
                Button("Reload from GitHub") { Task { await model.loadBacklog(repo) } }
                    .disabled(session.hasChanges || session.fileIsGone)
                Button("How sprints went", systemImage: "chart.bar") { showingStats = true }
                Button("Autopilot settings", systemImage: "airplane") { showingAutopilot = true }
                if case .invalid = doc.autopilot(global: model.globalAutopilot) {} else if repoPause != nil {
                    Button("Back to autopilot", systemImage: "play.circle") { model.setAutopilot(AutopilotPause.resume.changes, in: repo) }
                        .byHandAccessibility(paused: true, inMenu: true, locale: locale)
                } else {
                    Button("Work by hand", systemImage: "hand.raised") {
                        model.setAutopilot(AutopilotPause.byHand(on: ThisDevice.name, by: model.waitingName).changes, in: repo)
                    }
                    .byHandAccessibility(paused: false, inMenu: true, locale: locale)
                }
                if model.sample {
                    Divider()
                    Button("Connect GitHub", systemImage: "key") { model.showSetup = true }
                    Button("Leave samples", systemImage: "xmark.circle") { model.leaveSample() }
                }
            } label: {
                Label("More", systemImage: "ellipsis.circle")
            }
            saveStatus
        }
        ToolbarItem(placement: .primaryAction) {
            // With two views the words of the save state can stand beside them; a fixed width would then push the
            // control into iPadOS's "..." menu. With three they are icons, and the search field gives way.
            BoardLayoutPicker(layout: layout, compact: sizeClass == .compact, crowded: narrow && threeViews)
        }
    }

    /// On iPhone the words of the save state do not fit beside +, More and the view button in every language,
    /// and iOS then moves them into the "..." menu. On an iPad the same goes for Kanban and Flow, whose title is on
    /// the bar, beside the repo list in an upright window, and for a small Mac window, where a search takes the room.
    /// VoiceOver and the help tags still say them.
    private var shortSaveStatus: Bool {
        #if os(macOS)
        narrow
        #else
        sizeClass == .compact || (narrow && (layout.wrappedValue != .list || threeViews))
        #endif
    }

    /// Beside three views on a small Mac window the French words do not fit; VoiceOver still says them in full.
    private var searchPrompt: Text {
        #if os(macOS)
        if narrow && threeViews { return Text("Find in backlog, little room") }
        #endif
        return Text("Find in backlog")
    }

    /// With Flow the view control takes more room: beside "12 non enregistrés" it was squeezed on an upright iPad.
    private var threeViews: Bool { BoardLayout.offered.count > 2 }

    /// Changes save by themselves; this only says how far that got, and offers Retry when it failed.
    @ViewBuilder
    private var saveStatus: some View {
        if model.saving.contains(repo) {
            HStack(spacing: 6) {
                if shortSaveStatus {
                    ProgressView()
                        #if os(macOS)
                        .controlSize(.small)
                        #endif
                        .accessibilityLabel("Saving…")
                        .help("Saving…")
                } else {
                    ProgressView().controlSize(.small)
                    Text("Saving…").foregroundStyle(.secondary)
                }
            }
            .toolbarTextInset()
        } else if let error = model.saveError(repo), session.hasChanges {
            HStack(spacing: 6) {
                Button { model.message = error } label: {
                    let mark = Label("Not saved", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                    if shortSaveStatus { mark.labelStyle(.iconOnly) } else { mark.labelStyle(.titleAndIcon) }
                }
                // Alone, without Retry, the iOS bar gives the button its own colour instead of the label's red.
                .tint(session.fileIsGone ? .red : nil)
                .help(shortSaveStatus ? "\(locale.text("Not saved")): \(error(locale))" : error(locale))
                // Without a file there is nothing to save to: the note above the board has the ways on.
                if !session.fileIsGone {
                    Button { Task { await model.save(repo) } } label: {
                        if shortSaveStatus { Label("Retry", systemImage: "arrow.clockwise") } else { Text("Retry") }
                    }
                    .keyboardShortcut("s", modifiers: .command)
                    .help("Retry")
                }
            }
            // Without this the Mac toolbar gives both buttons the name of the first one.
            .accessibilityElement(children: .contain)
        } else if session.hasChanges {
            let count = session.unsavedCount
            Label {
                if shortSaveStatus {
                    Text(verbatim: "\(count)").accessibilityLabel("\(count) unsaved")
                } else {
                    Text("\(count) unsaved")
                }
            } icon: { Image(systemName: "clock") }
                .labelStyle(.titleAndIcon)
                .foregroundStyle(.secondary)
                .fixedSize()
                .toolbarTextInset()
                .help(shortSaveStatus
                      ? "\(locale.text("\(count) unsaved")). \(locale.text("Saves to GitHub by itself a few seconds after your last change."))"
                      : locale.text("Saves to GitHub by itself a few seconds after your last change."))
        } else if !session.fileIsGone {
            Group {
                let mark = Label("Saved", systemImage: "checkmark")
                if shortSaveStatus { mark.labelStyle(.iconOnly).help("Saved") } else { mark.labelStyle(.titleAndIcon) }
            }
                .foregroundStyle(.secondary)
                .fixedSize()
                .toolbarTextInset()
        }
    }
}

private extension View {
    /// The Mac toolbar's glass capsule hugs plain text with no inset of its own (buttons bring theirs),
    /// so without this the text runs into, and past, the capsule's right edge.
    func toolbarTextInset() -> some View {
        #if os(macOS)
        padding(.horizontal, 8)
        #else
        // The iPhone capsule hugs it too, and squeezes "Saving…" to "Sa…"; 9 pt matches the buttons' inset.
        fixedSize().padding(.horizontal, 9)
        #endif
    }
}

private struct EditingID: Identifiable { let id: String }

private enum Row: Identifiable {
    case header(SectionKind)
    case item(BacklogItem, SectionKind)

    var id: String {
        switch self {
        case .header(let kind): "header-\(kind.rawValue)"
        case .item(let item, _): item.id
        }
    }

    var isHeader: Bool { if case .header = self { true } else { false } }
}

struct ItemRow: View {
    let item: BacklogItem
    let kind: SectionKind
    var locked = false
    @AppStorage("density", store: .app) private var density = Density.default
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: density.rowSpacing) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(item.id).font(.caption.monospaced()).foregroundStyle(.secondary)
                Text(item.title)
                    #if os(macOS)
                    .fontWeight(.medium)
                    #endif
                    .strikethrough(kind == .dropped)
                    .foregroundStyle(kind.isClosed ? .secondary : .primary)
                Spacer(minLength: 4)
                StaleMark(item: item, kind: kind)
                if let p = item.priority { PriorityBadge(priority: p) }
            }
            if let line = detail {
                Text(line).font(previewFont).foregroundStyle(.secondary).lineLimit(density.secondaryLineLimit)
            }
            SprintMark(item: item, locked: locked)
            if let marker = item.agentMarker(in: kind, name: model.waitingName) { AgentMarkerLabel(marker: marker) }
        }
        .padding(.vertical, density.rowPadding)
        #if os(macOS)
        // Items sit under their section's name, not level with it.
        .padding(.leading, 20)
        #endif
    }

    /// The Mac's caption is too small for a sentence of criteria; there it reads at callout size.
    private var previewFont: Font {
        #if os(macOS)
        .callout
        #else
        .caption
        #endif
    }

    private var detail: String? {
        switch kind {
        case .blocked: item.field("Waiting on").map { locale.text("Waiting on: \($0)") }
        case .done: item.field("Done")
        case .dropped: item.field("Dropped")
        case .open: item.doneWhen ?? criteria ?? locale.text("No Done when yet")
        default: item.doneWhen ?? criteria
        }
    }

    /// For an item with acceptance criteria and no Done when.
    private var criteria: String? {
        let lines = item.checklist(.acceptance)
        return lines.isEmpty ? nil : locale.text("\(lines.count { $0.checked }) of \(lines.count) acceptance criteria checked")
    }
}

/// A guideline the backlog does not keep, above the items in every view.
struct WarningLabel: View {
    @Environment(\.locale) private var locale
    let warning: BacklogWarning

    var body: some View {
        Label(warning.text(locale), systemImage: "exclamationmark.triangle").foregroundStyle(.orange).font(.callout)
    }
}

/// Shows when an Open or Blocked item was not checked for too long.
struct StaleMark: View {
    @Environment(\.locale) private var locale
    let item: BacklogItem
    let kind: SectionKind

    var body: some View {
        if let age = item.checkAge(in: kind, today: AppModel.today), age.isStale {
            Image(systemName: "clock.badge.exclamationmark")
                .foregroundStyle(.orange)
                .accessibilityLabel(age.staleLabel(locale))
                .help(age.staleLabel(locale))
        }
    }
}

struct SprintMark: View {
    let item: BacklogItem
    let locked: Bool

    var body: some View {
        if locked {
            Label("In a sprint: the sprint lead closes it", systemImage: "lock.fill").font(.caption2).foregroundStyle(.blue)
        } else if item.sprint != nil {
            Label("In a sprint", systemImage: "figure.run").font(.caption2).foregroundStyle(.blue)
        }
    }
}

/// Quiet note under a row that an agent added or promoted the item.
struct AgentMarkerLabel: View {
    let marker: AgentMarker

    var body: some View {
        switch marker {
        case .byAgent:
            Label("By agent", systemImage: "sparkles")
                .font(.caption2).foregroundStyle(.secondary)
        case .awaitingConfirmation:
            Label("By agent, awaiting your confirmation", systemImage: "sparkles")
                .font(.caption2).foregroundStyle(.secondary)
        }
    }
}

struct PriorityBadge: View {
    let priority: Priority

    var body: some View {
        Text(priority.rawValue)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(color.opacity(0.18), in: Capsule())
            .foregroundStyle(color)
    }

    private var color: Color {
        switch priority {
        case .p1: .red
        case .p2: .orange
        case .p3: .gray
        }
    }
}

/// Move, close and priority actions, shared by the context menu and the detail view.
struct ItemActions: View {
    @Environment(AppModel.self) private var model
    let repo: RepoRef
    let item: BacklogItem
    let kind: SectionKind
    @Binding var prompt: ItemPrompt?
    /// The item sheet moves the item itself, together with its unsaved form.
    var move: ((SectionKind) -> Void)?
    /// Called after a refused action. The item sheet shows the reason itself; without it the main window does.
    var refused: () -> Void = {}

    var body: some View {
        if kind.isClosed {
            Text("Closed items cannot change")
        } else if model.session(repo)?.current.isLocked(item.id) == true {
            Text("In a sprint: the sprint lead closes it")
        } else {
            Menu("Move to") {
                ForEach([SectionKind.doing, .ready, .open], id: \.self) { target in
                    if target != kind {
                        Button(target.rawValue) {
                            if let move { move(target) } else { perform(.move(id: item.id, to: target, index: nil, date: AppModel.today)) }
                        }
                    }
                }
                if kind != .blocked {
                    // Section names are the file's own headers, so they stay as written there.
                    Button(SectionKind.blocked.rawValue + "…") { prompt = .block(item.id) }
                }
            }
            Menu("Priority") {
                ForEach(Priority.allCases, id: \.self) { p in
                    Button(p.rawValue) { perform(.setPriority(id: item.id, priority: p)) }
                }
            }
            if kind == .open || kind == .blocked {
                Button("Mark as checked today") {
                    perform(.stampChecked(id: item.id, date: AppModel.today))
                }
            }
            Divider()
            Button("Done…") { prompt = .done(item.id) }
            Button("Drop…", role: .destructive) { prompt = .drop(item.id) }
        }
    }

    private func perform(_ op: BacklogOp) {
        if !model.perform(op, in: repo) { refused() }
    }
}
