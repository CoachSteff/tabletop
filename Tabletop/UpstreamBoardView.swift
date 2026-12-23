import SwiftUI
import TabletopKit

/// The tasks of a Backlog.md (MrLesk) folder, to look at (B-099). Nothing here changes a task, and nothing is written.
struct UpstreamBoardView: View {
    @Environment(AppModel.self) private var model
    let repo: RepoRef
    let board: UpstreamBoard

    var body: some View {
        let store = model.upstreamTasks(repo, board)
        UpstreamTaskList(repo: repo, store: store)
            // Runs while the board is open: leaving it stops the reading, coming back goes on where it stopped.
            .task(id: TaskID(store: ObjectIdentifier(store), request: store.request)) { await model.loadUpstreamTasks(store, of: repo) }
    }

    private struct TaskID: Hashable {
        let store: ObjectIdentifier
        let request: Int
    }
}

private struct UpstreamTaskList: View {
    @Environment(\.locale) private var locale
    let repo: RepoRef
    let store: UpstreamTaskStore

    @AppStorage("density", store: .app) private var density = Density.default
    @Environment(\.defaultMinListRowHeight) private var systemMinRowHeight
    /// The sections opened or closed by hand; the others follow their status.
    @State private var toggled: Set<String> = []
    @State private var opened: UpstreamSection.Row?
    /// Finds tasks by ID or title among those loaded, and never loads any itself. While it has text, every section
    /// with a match shows open and `toggled` is left alone, so clearing it brings back the sections as they were.
    @State private var query = ""
    @FocusState private var searchFocused: Bool

    private var searching: Bool { !BacklogSearch.isEmpty(query) }

    var body: some View {
        List {
            Section {
                if searching, isPartial, let files = store.files, !files.isEmpty {
                    HStack(spacing: 8) {
                        Text("This searches \(store.searchableCount) of the \(files.count) tasks: the ones loaded so far.")
                            .fixedSize(horizontal: false, vertical: true)
                        if store.isLoading { ProgressView().controlSize(.small) }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    scope.font(.callout).foregroundStyle(.secondary)
                    OpenOnServiceLink(repo: repo, path: store.board.directory, isDirectory: true).font(.callout)
                }
                .fixedSize(horizontal: false, vertical: true)
                progress
            }
            if let files = store.files {
                if files.isEmpty {
                    Text("There are no tasks in this folder.").foregroundStyle(.secondary)
                } else {
                    // One flat list with the headers as rows, like the board of a BACKLOG.md.
                    Section {
                        let sections = BacklogSearch.results(in: store.sections, query: query)
                        // A row and not an overlay, which would cover what was searched, Show more and a loading problem.
                        if searching, sections.isEmpty, store.readCount > 0 { noMatch(of: files.count) }
                        ForEach(sections) { section in
                            let isOpen = searching || section.isFinished == toggled.contains(section.id)
                            header(section, isOpen: isOpen)
                            if isOpen { ForEach(section.rows) { row($0) } }
                        }
                    }
                    unreadable
                    if store.hasMore {
                        Button("Show more") { store.showMore() }.disabled(store.isLoading)
                    }
                }
            }
        }
        .environment(\.defaultMinListRowHeight, density.minRowHeight(system: systemMinRowHeight))
        // On iPhone the toolbar goes while searching, and Reload with it. Before the sheet, which would inherit it.
        .refreshable { if !store.isLoading { store.reload() } }
        .searchable(text: $query, prompt: Text("Find in backlog"))
        .searchFocused($searchFocused)
        .focusedSceneValue(\.findInBacklog, FindInBacklog { searchFocused = true })
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { store.reload() } label: { Label("Reload", systemImage: "arrow.clockwise") }
                    .disabled(store.isLoading)
            }
        }
        .keepsBoard(of: opened == nil ? nil : repo)
        // A Mac sheet is its own window and does not inherit the locale.
        .sheet(item: $opened) { UpstreamTaskView(repo: repo, row: $0).appLanguage() }
        #if DEBUG
        // With -demo, `-demoOpen TASK-14` opens that task's detail once it is read, for screenshots without tapping.
        .onChange(of: store.isLoading) { _, loading in
            let args = ProcessInfo.processInfo.arguments
            if !loading, let i = args.firstIndex(of: "-demoOpen"), i + 1 < args.count {
                opened = store.sections.flatMap(\.rows).first { $0.task.id == args[i + 1] }
            }
        }
        #endif
    }

    private var scope: Text {
        store.board.isWorkspace
            ? Text("Read-only: the tasks in \u{201C}\(store.board.tasksPath)\u{201D}, in the Backlog.md format by MrLesk. This is a workspace: the tasks of its projects are not shown here. Nor are completed, archived and draft tasks, or other branches.")
            : Text("Read-only: the tasks in \u{201C}\(store.board.tasksPath)\u{201D}, in the Backlog.md format by MrLesk. Completed, archived and draft tasks and other branches are not shown.")
    }

    private var isPartial: Bool { store.isLoading || store.hasUnread }

    /// Says that the board has no such task only when every file on it was searched. Small, so the iPhone's keyboard
    /// leaves it in sight.
    private func noMatch(of total: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("No matching tasks").font(.headline)
            Group {
                if store.searchableCount == total {
                    Text("No task on this board has \u{201C}\(query)\u{201D} in its ID or title.")
                } else {
                    Text("None of the tasks loaded here has \u{201C}\(query)\u{201D} in its ID or title.")
                }
            }
            .font(.callout)
            .foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, density.rowPadding)
    }

    /// How far the reading is, while not every task is there, and what went wrong.
    @ViewBuilder
    private var progress: some View {
        if let failure = store.failure {
            VStack(alignment: .leading, spacing: 6) {
                Label {
                    if let count = failure.count {
                        Text("Tasks that could not be loaded: \(count).")
                    } else {
                        Text("The tasks could not be loaded.")
                    }
                } icon: {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                }
                Text(AppText.error(failure.error, on: repo.connection)(locale)).font(.callout).foregroundStyle(.secondary)
                Button("Try again") { store.retry() }.disabled(store.isLoading)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        let total = store.files?.count ?? 0
        // While searching, the line at the top of the list says it.
        if isPartial, !searching || total == 0 {
            HStack(spacing: 8) {
                if total > 0 { Text("\(store.readCount) of \(total) tasks") } else { Text("Loading") }
                if store.isLoading { ProgressView().controlSize(.small) }
            }
            .foregroundStyle(.secondary)
        }
    }

    /// While searching, every match shows whatever is closed, so the header is a plain heading.
    private func header(_ section: UpstreamSection, isOpen: Bool) -> some View {
        Group {
            if searching {
                headerLabel(section, isOpen: isOpen)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
            } else {
                Button { toggled.formSymmetricDifference([section.id]) } label: { headerLabel(section, isOpen: isOpen) }
                    .buttonStyle(.plain)
                    .accessibilityValue(isOpen ? Text("Expanded") : Text("Collapsed"))
            }
        }
        .listRowBackground(Color.clear)
        #if os(macOS)
        .listRowSeparator(.hidden)
        #endif
    }

    private func headerLabel(_ section: UpstreamSection, isOpen: Bool) -> some View {
        HStack {
            if !searching {
                Image(systemName: "chevron.right")
                    .rotationEffect(.degrees(isOpen ? 90 : 0))
                    .font(.caption.weight(.semibold))
                    .accessibilityHidden(true)
            }
            section.status.isEmpty ? Text("No status") : Text(verbatim: section.status)
            count(section.rows.count).foregroundStyle(.secondary)
            Spacer()
        }
        #if os(macOS)
        .font(.title3.weight(.semibold))
        #else
        .font(.headline)
        #endif
        .padding(.vertical, density.paddingBeyondNormal)
        .contentShape(Rectangle())
    }

    /// While files are unread a count is not the whole answer, and says so.
    private func count(_ count: Int) -> Text {
        store.hasUnread
            ? Text("\(count) so far").accessibilityLabel(Text("\(count) so far, not all tasks are loaded"))
            : Text(verbatim: "\(count)")
    }

    private func row(_ row: UpstreamSection.Row) -> some View {
        Button { opened = row } label: {
            VStack(alignment: .leading, spacing: density.rowSpacing) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(verbatim: row.task.id).font(.caption.monospaced()).foregroundStyle(.secondary).fixedSize()
                    row.task.titleText
                        #if os(macOS)
                        .fontWeight(.medium)
                        #endif
                    Spacer(minLength: 0)
                }
                let criteria = row.task.acceptanceCriteria
                if !criteria.isEmpty {
                    let checked = criteria.count { $0.checked }
                    HStack(spacing: 4) {
                        Image(systemName: "checklist")
                        Text(verbatim: "\(checked)/\(criteria.count)").monospacedDigit()
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(checked) of \(criteria.count) acceptance criteria checked")
                }
            }
            .padding(.vertical, density.rowPadding)
            #if os(macOS)
            .padding(.leading, 20)
            #endif
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// Files that upstream would leave out without a word.
    @ViewBuilder
    private var unreadable: some View {
        let files = store.unreadable
        if !files.isEmpty {
            Section {
                ForEach(files) { file in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: file.name).font(.callout.monospaced())
                        OpenOnServiceLink(repo: repo, path: file.path).font(.callout)
                    }
                    .padding(.vertical, density.rowPadding)
                }
            } header: {
                Label {
                    if store.hasUnread {
                        Text("Can't be read (\(files.count) so far)")
                            .accessibilityLabel(Text("Can't be read: \(files.count) so far, not all tasks are loaded"))
                    } else {
                        Text("Can't be read (\(files.count))")
                    }
                } icon: {
                    Image(systemName: "doc.badge.ellipsis").accessibilityHidden(true)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
            }
        }
    }
}

/// One task as its file has it.
private struct UpstreamTaskView: View {
    @Environment(\.dismiss) private var dismiss
    let repo: RepoRef
    let row: UpstreamSection.Row

    var body: some View {
        let task = row.task
        NavigationStack {
            Form {
                Section {
                    task.titleText.font(.headline).textSelection(.enabled)
                    LabeledContent("Status") {
                        task.status.isEmpty ? Text("No status") : Text(verbatim: task.status)
                    }
                    if !task.dependencies.isEmpty {
                        LabeledContent("Depends on") {
                            VStack(alignment: .trailing, spacing: 2) {
                                ForEach(Array(task.dependencies.enumerated()), id: \.offset) { Text(verbatim: $1) }
                            }
                        }
                    }
                } header: {
                    Text(verbatim: task.id)
                }
                if let description = task.plainDescription {
                    Section("Description") {
                        Text(verbatim: description).textSelection(.enabled)
                    }
                }
                checklist("Acceptance criteria", task.acceptanceCriteria)
                checklist("Definition of Done", task.definitionOfDone)
                Section {
                    OpenOnServiceLink(repo: repo, path: row.file.path)
                } footer: {
                    Text("This task is read-only in Tabletop.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle(Text(verbatim: task.id))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 520)
        #endif
    }

    /// Symbols, not checkboxes: there is nothing to tick.
    @ViewBuilder
    private func checklist(_ title: LocalizedStringKey, _ items: [UpstreamChecklistItem]) -> some View {
        if !items.isEmpty {
            Section(title) {
                ForEach(items, id: \.index) { item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: item.checked ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.checked ? AnyShapeStyle(.green) : AnyShapeStyle(.secondary))
                        Text(verbatim: item.text)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(item.checked ? Text("Checked: \(item.text)") : Text("Not checked: \(item.text)"))
                }
            }
        }
    }
}

private extension UpstreamTask {
    var titleText: Text {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return title.isEmpty ? Text("No title").foregroundStyle(.secondary) : Text(verbatim: title)
    }
}
