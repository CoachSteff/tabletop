import SwiftUI
import TabletopKit

/// What the sidebar can select: the "Waiting on me" list, the Autopilot view or one repo's backlog.
enum SidebarItem: Hashable {
    case waiting
    case autopilot
    case repo(RepoRef)
}

extension AppModel {
    /// Every question parked for the user in the backlogs loaded so far, in the order of the followed list.
    var waitingOnMe: [WaitingQuestion] {
        WaitingOnMe.gather(followed.compactMap { repo in session(repo).map { (repo, $0.current) } }, name: waitingName)
    }

    /// Whose questions count. The demo backlogs, in a demo run and in the sample mode, ask for Steff by name.
    var waitingName: String {
        #if DEBUG
        if UserDefaults.isDemoRun { return OwnerName.original }
        #endif
        return sample ? OwnerName.original : ownerName
    }

    /// No name to look for, so an empty list would say nothing about what waits.
    var needsName: Bool { waitingName.trimmingCharacters(in: .whitespaces).isEmpty }

    /// Which followed repos were looked at for questions, with the reasons in the app's language.
    func waitingStatus(_ locale: Locale) -> WaitingStatus {
        WaitingStatus(followed.map { ($0, check($0, locale)) })
    }

    /// A state not named here counts as not checked, so it can never lead to an all-clear.
    private func check(_ repo: RepoRef, _ locale: Locale) -> RepoCheck {
        switch backlogs[repo] {
        case .loaded: return rechecks.check(repo) { $0(locale) }
        case .missing, .upstream: return .checked
        case .loading, nil: return .pending
        case .unreadable(let backlog) where backlog.reason == .newerFormat: return .failed(locale.text("Made for a newer version of Tabletop"))
        case .unreadable: return .failed(locale.text("Tabletop can't read this backlog"))
        default:
            if case .failed(let reason) = backlogs[repo] { return .failed(reason(locale)) }
            return .failed(nil)
        }
    }

    var sidebarSelection: SidebarItem? {
        get { showWaiting ? .waiting : showAutopilot ? .autopilot : selection.map(SidebarItem.repo) }
        set {
            showWaiting = newValue == .waiting
            showAutopilot = newValue == .autopilot
            if case .repo(let repo) = newValue { selection = repo } else { selection = nil }
        }
    }
}

/// One place for every question the backlogs park for the user, grouped by repo.
struct WaitingView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("density", store: .app) private var density = Density.default
    @Environment(\.defaultMinListRowHeight) private var systemMinRowHeight
    @Environment(\.locale) private var locale
    @State private var open: WaitingQuestion?

    var body: some View {
        let questions = model.waitingOnMe
        let status = model.waitingStatus(locale)
        Group {
            if model.needsName {
                ContentUnavailableView {
                    Label("Your name is not set", systemImage: "person.crop.circle.badge.questionmark")
                } description: {
                    Text("Add your name in Settings to see what waits on you.")
                } actions: {
                    Button("Open Settings") { model.showSettings = true }
                }
            } else {
            switch status.screen(hasQuestions: !questions.isEmpty) {
            case .allClear:
                ContentUnavailableView {
                    Label("Nothing waiting on you", systemImage: "checkmark.bubble")
                } description: {
                    Text("No blocked item in your repos is waiting on you.")
                }
            case .loading:
                ContentUnavailableView {
                    Label("Checking your repos", systemImage: "ellipsis.bubble")
                } description: {
                    Text("Still loading \(status.pending) backlogs.")
                }
            case .list:
                List {
                    if !status.allChecked {
                        Section { UncheckedRepos(status: status) }
                    }
                    ForEach(groups(questions), id: \.repo) { group in
                        Section(group.repo.fullName) {
                            ForEach(group.questions) { q in
                                Button { open = q } label: { row(q) }
                                    .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .environment(\.defaultMinListRowHeight, density.minRowHeight(system: systemMinRowHeight))
            }
            }
        }
        .navigationTitle("Waiting on me")
        .keepsBoard(of: open?.repo)
        .sheet(item: $open) { q in
            ItemDetailView(repo: q.repo, item: model.session(q.repo)?.current.item(q.itemID)
                           ?? BacklogItem(id: q.itemID, title: "", priority: nil))
                .appLanguage()
        }
        #if DEBUG
        // With -demo, `-demoOpen B-003` opens the first question with that ID, for screenshots without tapping.
        .onAppear {
            let args = ProcessInfo.processInfo.arguments
            if let i = args.firstIndex(of: "-demoOpen"), i + 1 < args.count {
                open = questions.first { $0.itemID == args[i + 1] }
            }
        }
        #endif
    }

    private func row(_ q: WaitingQuestion) -> some View {
        VStack(alignment: .leading, spacing: density.rowSpacing) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(q.itemID).font(.caption.monospaced()).foregroundStyle(.secondary)
                Text(q.title).font(.body.weight(.medium))
            }
            (q.question.isEmpty ? Text("No question written down.") : Text(q.question))
                .foregroundStyle(q.question.isEmpty ? .secondary : .primary)
                .lineLimit(density == .compact ? 1 : nil)
        }
        .padding(.vertical, density.rowPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private func groups(_ questions: [WaitingQuestion]) -> [(repo: RepoRef, questions: [WaitingQuestion])] {
        var out: [(repo: RepoRef, questions: [WaitingQuestion])] = []
        for q in questions {
            if out.last?.repo == q.repo { out[out.count - 1].questions.append(q) } else { out.append((q.repo, [q])) }
        }
        return out
    }
}

/// What "Waiting on me" cannot speak for yet: repos that failed, with one Try again for all of them, and repos still loading.
private struct UncheckedRepos: View {
    @Environment(AppModel.self) private var model
    let status: WaitingStatus
    @State private var showsAllNames = false
    /// More names than this start folded, so the questions below stay in sight.
    private static let fewNames = 6

    var body: some View {
        if !status.failures.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Label { Text("Could not check \(status.failedRepos.count) repos").font(.headline) } icon: {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                }
                ForEach(status.failures, id: \.reason) { failure in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: failure.repos.map(\.fullName).joined(separator: ", "))
                            .lineLimit(folds && !showsAllNames ? 2 : nil)
                        if let reason = failure.reason {
                            Text(verbatim: reason).font(.callout).foregroundStyle(.secondary)
                        }
                    }
                }
                // Side by side when they fit, below each other for long labels or large text.
                ViewThatFits(in: .horizontal) {
                    HStack { buttons }
                    VStack(alignment: .leading) { buttons }
                }
                .buttonStyle(.bordered)
            }
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        if status.pending > 0 {
            Text("Still loading \(status.pending) backlogs.").foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var buttons: some View {
        Button("Try again") { model.retryBacklogs(status.failedRepos) }
        if model.tokenRejected {
            Button("Open Settings") { model.showSettings = true }
        }
        if folds {
            Button(showsAllNames ? "Show fewer names" : "Show all names") { showsAllNames.toggle() }
        }
    }

    private var folds: Bool { status.failedRepos.count > Self.fewNames }
}
