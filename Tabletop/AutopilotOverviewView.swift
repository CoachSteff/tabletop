import SwiftUI
import TabletopKit

extension AppModel {
    /// The Autopilot view's content, over the backlogs loaded so far, in the order of the followed list.
    func autopilotOverview(now: Date = Date()) -> AutopilotOverview {
        AutopilotOverview(followed.compactMap { repo in session(repo).map { (repo, $0.current) } },
                          global: globalAutopilot, now: now, name: waitingName)
    }
}

/// One item the overview can open.
private struct OpenItem: Identifiable {
    var repo: RepoRef
    var itemID: String
    var id: String { "\(repo.id)#\(itemID)" }
}

/// Across all followed repos: what needs the user first, then what runs, what just closed, and
/// where each repo's autopilot stands. Read only; rows open the item or the repo.
struct AutopilotOverviewView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("density", store: .app) private var density = Density.default
    @Environment(\.defaultMinListRowHeight) private var systemMinRowHeight
    @State private var open: OpenItem?

    var body: some View {
        // Re-read every minute, so "outside hours" turns into "ready" without a reload.
        TimelineView(.everyMinute) { context in
            list(model.autopilotOverview(now: context.date))
        }
        .navigationTitle("Autopilot")
        .keepsBoard(of: open?.repo)
        .sheet(item: $open) { o in
            ItemDetailView(repo: o.repo, item: model.session(o.repo)?.current.item(o.itemID)
                           ?? BacklogItem(id: o.itemID, title: "", priority: nil))
                .appLanguage()
        }
        #if DEBUG
        // With -demoAutopilotOverview, `-demoOpen B-002` opens the first row with that ID, as a tap would.
        .onAppear {
            let args = ProcessInfo.processInfo.arguments
            guard let i = args.firstIndex(of: "-demoOpen"), i + 1 < args.count else { return }
            let o = model.autopilotOverview()
            let rows = o.needsYou.map { ($0.repo, $0.itemID) } + o.running.flatMap(\.items).map { ($0.repo, $0.itemID) }
                + o.recentlyClosed.map { ($0.repo, $0.itemID) }
            if let row = rows.first(where: { $0.1 == args[i + 1] }) { open = OpenItem(repo: row.0, itemID: row.1) }
        }
        #endif
    }

    private func list(_ o: AutopilotOverview) -> some View {
        List {
            Section {
                if model.needsName {
                    Text("Add your name in Settings to see what waits on you.").foregroundStyle(.secondary)
                } else if o.needsYou.isEmpty {
                    Text("Nothing waiting on you.").foregroundStyle(.secondary)
                }
                ForEach(o.needsYou) { q in
                    itemRow(q.repo, q.itemID, q.title,
                            detail: q.question.isEmpty ? Text("No question written down.") : Text(q.question))
                }
            } header: {
                header("Needs you", o.needsYou.count)
            }

            Section {
                if o.running.isEmpty {
                    Text("No sprint is working on an item.").foregroundStyle(.secondary)
                }
                ForEach(o.running) { sprint in
                    Text("Sprint \(sprint.id)")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                    ForEach(sprint.items) { item in
                        itemRow(item.repo, item.itemID, item.title, detail: nil)
                    }
                }
            } header: {
                header("Running", o.runningCount)
            }

            Section {
                if o.recentlyClosed.isEmpty {
                    Text("Nothing closed in the last 7 days.").foregroundStyle(.secondary)
                }
                ForEach(o.recentlyClosed) { item in
                    itemRow(item.repo, item.itemID, item.title, detail: Text(item.done).font(.caption.monospaced()).foregroundStyle(.secondary))
                }
            } header: {
                header("Recently closed", o.recentlyClosed.count)
            }

            Section {
                ForEach(o.repos) { status in
                    Button { model.sidebarSelection = .repo(status.repo) } label: { repoRow(status) }
                        .buttonStyle(.plain)
                }
            } header: {
                Text("Repositories")
            } footer: {
                globalNote(o.global)
            }
        }
        .environment(\.defaultMinListRowHeight, density.minRowHeight(system: systemMinRowHeight))
    }

    private func header(_ title: LocalizedStringKey, _ count: Int) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(count, format: .number).monospacedDigit()
        }
    }

    private func itemRow(_ repo: RepoRef, _ id: String, _ title: String, detail: Text?) -> some View {
        Button { open = OpenItem(repo: repo, itemID: id) } label: {
            VStack(alignment: .leading, spacing: density.rowSpacing) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(id).font(.caption.monospaced()).foregroundStyle(.secondary)
                    Text(title).font(.body.weight(.medium))
                }
                Text(repo.fullName).font(.caption).foregroundStyle(.secondary)
                if let detail { detail.lineLimit(density == .compact ? 1 : nil) }
            }
            .padding(.vertical, density.rowPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func repoRow(_ status: AutopilotOverview.RepoStatus) -> some View {
        VStack(alignment: .leading, spacing: density.rowSpacing) {
            Text(status.repo.fullName).font(.body.weight(.medium))
            stateText(status)
                .font(.subheadline)
                .foregroundStyle(status.state == .ready ? Color.green : Color.secondary)
        }
        .padding(.vertical, density.rowPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private func stateText(_ status: AutopilotOverview.RepoStatus) -> Text {
        switch status.state {
        case .manual: return Text("Manual")
        case .invalid: return Text("Manual, settings not valid")
        case .paused(let reason): return reason.isEmpty ? Text("Paused") : Text("Paused: \(reason)")
        case .budgetZero: return Text("Budget 0, no sprints start")
        case .outsideHours(let time): return Text("Outside hours, resumes at \(time)")
        case .budgetReached: return Text("Budget reached, resumes tomorrow")
        case .ready: return Text("Ready, \(status.sprintsToday) of \(status.budget ?? 0) sprints today")
        }
    }

    @ViewBuilder private func globalNote(_ global: GlobalAutopilotStatus) -> some View {
        switch global {
        case .missing: Text("The shared settings have no autopilot settings, so no sprint starts anywhere.")
        case .invalid: Text("The shared autopilot settings are not valid, so no sprint starts anywhere.")
        case .valid(let g) where g.paused:
            g.pausedReason.isEmpty ? Text("Autopilot is paused everywhere.") : Text("Autopilot is paused everywhere: \(g.pausedReason)")
        case .valid: EmptyView()
        }
    }
}
