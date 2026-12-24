import SwiftUI
import TabletopKit

struct ContentView: View {
    @Environment(AppModel.self) private var model
    /// Read from the setting, not the environment: this view is where the language is applied.
    @AppStorage(AppLanguage.storageKey, store: .app) private var language = AppLanguage.system
    @State private var columns: NavigationSplitViewVisibility = .automatic
    /// Whether the window's shape last showed the repo list; nil until it first sets it.
    @State private var shapeShowedList: Bool?
    #if os(macOS)
    @Environment(\.openSettings) private var openSettings
    #endif

    var body: some View {
        @Bindable var model = model
        NavigationSplitView(columnVisibility: $columns) {
            RepoListView()
                .navigationTitle("Tabletop")
                #if os(macOS)
                .navigationSplitViewColumnWidth(min: 200, ideal: 240)
                #endif
        } detail: {
            if model.showWaiting {
                WaitingView()
            } else if model.showAutopilot {
                AutopilotOverviewView()
            } else if let repo = model.selection {
                BacklogView(repo: repo)
                    .id(repo)
            } else if model.startScreen == .setup {
                ContentUnavailableView {
                    Label("Connect GitHub", systemImage: "key")
                } description: {
                    Text("A short walkthrough connects your GitHub account and opens your first backlog. Or look around with sample backlogs first: they need no token.")
                } actions: {
                    Button("Set up GitHub") { model.showSetup = true }
                        .buttonStyle(.borderedProminent)
                    Button("Use another service") { model.showAddConnection = true }
                    Button("Try with sample backlogs") { model.startSample() }
                }
            } else {
                // With the sidebar hidden there is no list to point at, so name its button instead.
                ContentUnavailableView("Pick a repo", systemImage: "tablecells",
                                       description: columns == .detailOnly
                                           ? Text("Open the sidebar with \(Image(systemName: "sidebar.leading")) to choose a repo, or add more there.")
                                           : Text("Choose a repo from the list, or add more with \(Image(systemName: "plus"))."))
            }
        }
        #if os(iOS)
        // An iPad window taller than wide gives the backlog the full width, with the repo list
        // one tap away; a wide one shows both. iPhone keeps its stack as it was.
        // A list hidden or shown by hand stays that way when the shape changes, until it is
        // back where the shape put it. Kept for this window only, so a launch follows the shape.
        .onGeometryChange(for: Bool.self) { $0.size.width > $0.size.height } action: { wide in
            guard UIDevice.current.userInterfaceIdiom == .pad else { return }
            if let shown = shapeShowedList, shown != (columns != .detailOnly) { return }
            columns = wide ? .all : .detailOnly
            shapeShowedList = wide
        }
        #endif
        .focusedSceneValue(\.repoListColumns, $columns)
        #if os(macOS)
        // Every way to Settings on the Mac brings forward the one Settings window, never a sheet.
        .onChange(of: model.showSettings, initial: true) { _, show in
            guard show else { return }
            model.showSettings = false
            openSettings()
        }
        #else
        .sheet(isPresented: $model.showSettings) {
            NavigationStack {
                SettingsView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { model.showSettings = false }
                        }
                    }
            }
            .appLanguage()
        }
        #endif
        .sheet(isPresented: $model.showSetup) {
            SetupView.forLaunch().appLanguage()
        }
        .sheet(isPresented: $model.showAddConnection) { AddConnectionView().appLanguage() }
        .sheet(isPresented: $model.showAddRepos) { AddReposView().appLanguage() }
        .sheet(isPresented: $model.showHelp) { HelpView().appLanguage() }
        .sheet(item: $model.conflict) { pending in
            ConflictView(pending: pending).appLanguage()
        }
        .alert("Tabletop", isPresented: Binding(get: { model.message != nil }, set: { if !$0 { model.message = nil } })) {
            if model.tokenRejected {
                Button("Open Settings") { model.message = nil; model.showSettings = true }
            }
            Button("OK", role: .cancel) { model.message = nil }
        } message: {
            Text(model.message?(language.locale) ?? "")
        }
        .returnCloses(model.message != nil && !model.tokenRejected) { model.message = nil }
        .appLanguage()
    }
}

extension View {
    /// Return closes a message whose only button is OK. On the Mac the cancel role gives that button Escape
    /// alone, and an alert button takes one key (B-177).
    @ViewBuilder
    func returnCloses(_ shown: Bool, _ close: @escaping () -> Void) -> some View {
        #if os(macOS)
        modifier(ReturnCloses(shown: shown, close: close))
        #else
        self
        #endif
    }
}

#if os(macOS)
private struct ReturnCloses: ViewModifier {
    let shown: Bool
    let close: () -> Void
    @State private var monitor: Any?

    func body(content: Content) -> some View {
        content
            .onChange(of: shown, initial: true) { _, shown in watch(shown) }
            .onDisappear { watch(false) }
    }

    private func watch(_ on: Bool) {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = !on ? nil : NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            // Return or Enter, in the alert's own panel only. A key still held from before does not count.
            guard [36, 76].contains(event.keyCode), !event.isARepeat,
                  event.window is NSPanel, event.window?.sheetParent != nil else { return event }
            close()
            return nil
        }
    }
}
#endif

/// Says the sample backlogs are only that, with the two ways out: connect GitHub, or leave them.
struct SampleBanner: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Sample backlogs. Edits stay on this device until you close the app and are never sent to GitHub.")
                .lineLimit(4)
                .fixedSize(horizontal: false, vertical: true)
                .font(.footnote)
                .foregroundStyle(.secondary)
            HStack {
                Button("Connect GitHub") { model.showSetup = true }
                Button("Leave samples") { model.leaveSample() }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }
}

struct RepoListView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("onlyWithBacklog", store: .app) private var onlyWithBacklog = false
    @AppStorage("density", store: .app) private var density = Density.default
    @Environment(\.defaultMinListRowHeight) private var systemMinRowHeight
    @Environment(\.locale) private var locale
    @State private var query = Self.initialQuery

    /// Repos known to have no BACKLOG.md; loading or failed ones are not in here, so they stay visible.
    private var missing: Set<RepoRef> {
        Set(model.followed.filter { if case .missing = model.backlogs[$0] { true } else { false } })
            .subtracting(model.justFollowed)
    }

    private var notFollowed: [RepoRef] {
        RepoFilter.notFollowed(model.available, followed: model.followed, query: query)
    }

    var body: some View {
        @Bindable var model = model
        let visible = RepoFilter.visible(model.followed, query: query, onlyWithBacklog: onlyWithBacklog, missing: missing)
        List(selection: $model.sidebarSelection) {
            #if os(macOS)
            // The Mac groups the sidebar: "Waiting on me" first, then the repos under their own header.
            if !model.followed.isEmpty {
                Section {
                    NavigationLink(value: SidebarItem.waiting) {
                        Label("Waiting on me", systemImage: "person.crop.circle.badge.questionmark")
                            .badge(waitingBadge)
                    }
                    NavigationLink(value: SidebarItem.autopilot) {
                        Label("Autopilot", systemImage: "airplane")
                            .badge(waitingBadge)
                    }
                }
            }
            Section("Repositories") {
                if model.sample {
                    SampleBanner()
                }
                if model.offersSetup {
                    Text("Connect GitHub to see your own backlogs.")
                        .lineLimit(3)
                        .foregroundStyle(.secondary)
                    Button("Set up GitHub") { model.showSetup = true }
                    // Wraps instead of truncating in a narrow sidebar, the French labels are long.
                    Button { model.showAddConnection = true } label: {
                        Text("Use another service")
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                    Button { model.startSample() } label: {
                        Text("Try with sample backlogs")
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                } else {
                    emptyNote(visible: visible)
                }
                ForEach(visible) { row($0) }
            }
            notFollowedSection
            #else
            if !model.followed.isEmpty {
                NavigationLink(value: SidebarItem.waiting) {
                    Label("Waiting on me", systemImage: "person.crop.circle.badge.questionmark")
                        .badge(waitingBadge)
                }
                NavigationLink(value: SidebarItem.autopilot) {
                    Label("Autopilot", systemImage: "airplane")
                        .badge(waitingBadge)
                }
            }
            if model.sample {
                SampleBanner()
            }
            if model.offersSetup {
                Text("Connect GitHub to see your own backlogs.")
                    .foregroundStyle(.secondary)
                Button("Set up GitHub") { model.showSetup = true }
                Button("Use another service") { model.showAddConnection = true }
                Button("Try with sample backlogs") { model.startSample() }
            } else {
                emptyNote(visible: visible)
            }
            ForEach(visible) { row($0) }
            notFollowedSection
            #endif
        }
        .environment(\.defaultMinListRowHeight, density.minRowHeight(system: systemMinRowHeight))
        .searchable(text: $query, placement: .sidebar, prompt: "Search repos")
        // In a task of its own: SwiftUI cancels this one when the list goes away, and the loads would fail with it.
        .refreshable { await Task { await model.refresh(byHand: true) }.value }
        .toolbar {
            // Without a connection there is nothing to add from; the list then offers the ways to connect.
            if !model.offersSetup {
                ToolbarItem {
                    Button { model.showAddRepos = true } label: { Label("Add repos", systemImage: "plus") }
                }
            }
            ToolbarItem {
                Button { model.showSettings = true } label: { Label("Settings", systemImage: "gear") }
            }
        }
    }

    /// The count on "Waiting on me" and "Autopilot". It says when it does not cover every repo yet: in the badge
    /// itself, and in words for VoiceOver.
    private var waitingBadge: Text? {
        let count = model.waitingOnMe.count
        let status = model.waitingStatus(locale)
        return status.badge(questions: count).map { badge in
            status.allChecked ? Text(verbatim: badge)
                : Text(verbatim: badge).accessibilityLabel(Text("\(count) so far, not all repos are checked"))
        }
    }

    /// Why the list has no repos to show, and the way on.
    @ViewBuilder
    private func emptyNote(visible: [RepoRef]) -> some View {
        if !query.isEmpty {
            if visible.isEmpty && notFollowed.isEmpty {
                Text("No repo matches \u{201C}\(query)\u{201D}.").foregroundStyle(.secondary)
            }
        } else if model.followed.isEmpty {
            Text("No repos followed yet.").foregroundStyle(.secondary)
            Button("Add repos") { model.showAddRepos = true }
        } else if visible.isEmpty {
            Text("None of your repos has a backlog yet.").foregroundStyle(.secondary)
        }
    }

    private func row(_ repo: RepoRef) -> some View {
        NavigationLink(value: SidebarItem.repo(repo)) {
            RepoRow(repo: repo)
        }
        .contextMenu {
            if case .missing = model.backlogs[repo] {
                Button { Task { await model.createBacklog(repo) } } label: { Label("Create backlog", systemImage: "doc.badge.plus") }
            }
            Button(role: .destructive) { unfollow(repo) } label: { Label("Unfollow", systemImage: "minus.circle") }
        }
        #if os(iOS)
        .swipeActions {
            Button(role: .destructive) { unfollow(repo) } label: { Label("Unfollow", systemImage: "minus.circle") }
        }
        #endif
    }

    private func unfollow(_ repo: RepoRef) {
        Task { await model.setFollowed(repo, false) }
    }

    /// What the search finds beyond the followed repos, each one tap from being followed.
    @ViewBuilder
    private var notFollowedSection: some View {
        let repos = notFollowed
        if !repos.isEmpty {
            Section("Not followed") {
                ForEach(repos) { FollowRow(repo: $0, showsService: true) }
            }
        }
    }

    /// Debug builds take `-search <text>` at launch, so the filtered list can be shown without typing.
    private static var initialQuery: String {
        #if DEBUG
        UserDefaults.app.string(forKey: "search") ?? ""
        #else
        ""
        #endif
    }
}

struct RepoRow: View {
    @Environment(AppModel.self) private var model
    let repo: RepoRef
    @AppStorage("density", store: .app) private var density = Density.default
    #if os(iOS)
    @Environment(\.backgroundProminence) private var prominence
    #endif

    var body: some View {
        #if os(macOS)
        // On the Mac the counts sit right-aligned, one column for every row, and the row gets room.
        VStack(alignment: .leading, spacing: density.rowSpacing - 2) {
            HStack(spacing: 6) {
                Text(repo.name).font(.body.weight(.medium)).lineLimit(1)
                if model.session(repo)?.hasChanges == true {
                    Circle().fill(.orange).frame(width: 7, height: 7)
                        .accessibilityLabel("Unsaved changes")
                }
            }
            HStack(spacing: 4) {
                Text(repo.owner).lineLimit(1)
                Spacer(minLength: 0)
                HStack(spacing: 8) { status }
                    .fixedSize()
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, density.macSidebarRowPadding)
        .help(repo.fullName)
        #else
        VStack(alignment: .leading, spacing: density.rowSpacing - 2) {
            HStack(spacing: 6) {
                Text(repo.name).font(.body.weight(.medium))
                if model.session(repo)?.hasChanges == true {
                    Circle().fill(.orange).frame(width: 7, height: 7)
                        .accessibilityLabel("Unsaved changes")
                }
            }
            HStack(spacing: 10) {
                Text(repo.owner)
                status
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, density.paddingBeyondNormal)
        #endif
    }

    @ViewBuilder
    private var status: some View {
        switch model.backlogs[repo] {
        case .loaded(let s):
            ForEach([SectionKind.doing, .ready, .blocked], id: \.self) { kind in
                let n = s.current.items(in: kind).count
                Label { Text(verbatim: "\(n)") } icon: { Image(systemName: kind.symbol) }
                    .labelStyle(CountLabelStyle())
                    .foregroundStyle(countStyle(kind, n))
                    .accessibilityLabel(Text(verbatim: "\(kind.rawValue) \(n)"))
            }
        case .missing:
            Text("No backlog yet")
                .font(.caption2)
                .lineLimit(1)
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .background(.secondary.opacity(0.15), in: .capsule)
        case .failed:
            Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange).accessibilityLabel("Could not load")
        case .unreadable(let backlog):
            Image(systemName: "doc.badge.ellipsis").foregroundStyle(.orange)
                .accessibilityLabel(backlog.reason == .newerFormat ? Text("Made for a newer version of Tabletop") : Text("BACKLOG.md can't be read as a backlog"))
        case .upstream:
            Text(verbatim: "Backlog.md")
                .font(.caption2)
                .lineLimit(1)
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .background(.tint.opacity(0.15), in: .capsule)
                .accessibilityLabel("Tasks in the Backlog.md format")
        case .loading, nil:
            Image(systemName: "ellipsis").accessibilityLabel("Loading")
        }
    }

    private func countStyle(_ kind: SectionKind, _ n: Int) -> AnyShapeStyle {
        #if os(iOS)
        // With keyboard focus the iPad fills the selected row with solid blue, a lighter one in dark mode, where
        // white falls short of 3:1. The background colour, white in light and black in dark, reads on both.
        if prominence == .increased { return AnyShapeStyle(Color(.systemBackground)) }
        #endif
        return n == 0 ? AnyShapeStyle(.tertiary) : AnyShapeStyle(kind.tint)
    }
}

/// Icon and number close together, so a row of counts reads as one line.
private struct CountLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 2) {
            configuration.icon
            #if os(macOS)
            // Room for two digits, right-aligned, so counts line up from row to row.
            ZStack(alignment: .trailing) {
                Text(verbatim: "00").hidden()
                configuration.title
            }
            .monospacedDigit()
            #else
            configuration.title.monospacedDigit()
            #endif
        }
    }
}

extension SectionKind {
    /// The icon a section shows in the sidebar counts and in its header.
    var symbol: String {
        switch self {
        case .doing: "play.circle"
        case .ready: "checklist"
        case .open: "tray"
        case .blocked: "hand.raised"
        case .done: "checkmark.circle"
        case .dropped: "xmark.circle"
        }
    }

    var tint: Color {
        switch self {
        case .doing: .blue
        case .ready: .green
        case .blocked: .orange
        default: .secondary
        }
    }
}

extension Density {
    /// Extra vertical padding for rows that had none before, so Normal stays as it was.
    var paddingBeyondNormal: Double { rowPadding - Density.normal.rowPadding }

    /// Normal keeps the platform's own minimum row height; the others set theirs.
    func minRowHeight(system: CGFloat) -> CGFloat { self == .normal ? system : minRowHeight }
}

