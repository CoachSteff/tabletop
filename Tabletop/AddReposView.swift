import SwiftUI
import TabletopKit

/// The one place to pick repos (B-066): every repo of every connected service, each one tap from being
/// followed or unfollowed. `first` puts the service that was just connected on top (B-075).
struct AddReposView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    var first: Connection?
    @State private var query = ""
    @State private var loading = false
    /// Follow all or Unfollow all, waiting for a yes. It stays set while the alert fades, so its text does too.
    @State private var asked: BulkFollow?
    @State private var asking = false

    var body: some View {
        let groups = RepoFilter.groups(available: model.available, followed: model.followed,
                                       connections: model.connected, first: first, query: query)
        NavigationStack {
            List {
                ForEach(groups) { group in
                    Section {
                        ForEach(group.repos) { FollowRow(repo: $0) }
                        note(for: group)
                    } header: {
                        header(for: group)
                    }
                }
            }
            .overlay {
                if groups.isEmpty && !query.isEmpty {
                    Text("No repo matches \u{201C}\(query)\u{201D}.").foregroundStyle(.secondary)
                }
            }
            #if os(macOS)
            // A Mac sheet has no place for `.searchable`, so the field sits above the list.
            .safeAreaInset(edge: .top, spacing: 0) {
                TextField("Search repos", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
            }
            #else
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search repos")
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .autocorrectionDisabled()
            .formSheetTitle(locale.text("Add repos"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(width: 460, height: 560)
        #endif
        // On the sheet itself: an alert on the main window hides behind it on the Mac (B-084).
        .alert(asked.map(question) ?? "", isPresented: $asking, presenting: asked) { bulk in
            Button(locale.text(bulk.on ? "Follow all" : "Unfollow all"), role: bulk.on ? nil : .destructive) { apply(bulk) }
            Button(locale.text("Cancel"), role: .cancel) {}
        } message: { bulk in
            if !bulk.on { Text(verbatim: locale.text("This only changes your list in Tabletop. Nothing is deleted.")) }
        }
        // A repo made since the app started is in the list too. A new connection has just been read.
        .task {
            guard first == nil else { return }
            loading = true
            await model.loadAvailableRepos(alert: false)
            loading = false
        }
    }

    /// A search shows only part of a service, so "all" would be unclear: the buttons are away until it is cleared.
    private func header(for group: RepoGroup) -> some View {
        let searching = !query.trimmingCharacters(in: .whitespaces).isEmpty
        let title = Text(verbatim: group.connection.title)
        let buttons = HStack(spacing: 16) {
            ForEach([true, false], id: \.self) { on in
                if !searching, let bulk = group.followAll(on, followed: model.followed) {
                    Button(on ? "Follow all" : "Unfollow all") {
                        guard bulk.needsConfirmation else { return apply(bulk) }
                        asked = bulk
                        asking = true
                    }
                    .accessibilityLabel(on ? Text("Follow all on \(group.connection.shortTitle)") : Text("Unfollow all on \(group.connection.shortTitle)"))
                }
            }
        }
        .buttonStyle(.borderless)
        .foregroundStyle(.tint)
        .font(.subheadline)
        .fixedSize()
        return ViewThatFits(in: .horizontal) {
            HStack { title.fixedSize(); Spacer(minLength: 12); buttons }
            VStack(alignment: .leading, spacing: 6) { title; buttons }
        }
    }

    private func question(_ bulk: BulkFollow) -> String {
        let service = bulk.connection.shortTitle
        return bulk.on ? locale.text("Follow all \(bulk.repos.count) \(service) repos?")
            : locale.text("Unfollow all \(bulk.repos.count) \(service) repos?")
    }

    private func apply(_ bulk: BulkFollow) {
        Task { await model.setFollowed(bulk.repos, bulk.on) }
    }

    @ViewBuilder
    private func note(for group: RepoGroup) -> some View {
        if let error = model.listErrors[group.connection] {
            Label(error(locale), systemImage: "exclamationmark.triangle").foregroundStyle(.secondary)
        } else if group.repos.isEmpty {
            Text(loading ? "Loading your repos…" : "No repos visible to this token yet.").foregroundStyle(.secondary)
        }
    }
}

/// A repo with its Follow button; a followed one shows a tick, and tapping that unfollows it.
struct FollowRow: View {
    @Environment(AppModel.self) private var model
    let repo: RepoRef
    /// Names the service of a repo that is not on GitHub, where no header says it.
    var showsService = false

    var body: some View {
        let followed = model.followed.contains(repo)
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: repo.name).font(.body.weight(.medium))
                Text(verbatim: showsService && repo.provider != .github ? "\(repo.owner) · \(repo.connection.service)" : repo.owner)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: 8)
            Button { Task { await model.setFollowed(repo, !followed) } } label: {
                if followed {
                    Image(systemName: "checkmark.circle.fill").imageScale(.large).foregroundStyle(.tint)
                } else {
                    Text("Follow")
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .accessibilityLabel(followed ? Text("Unfollow \(repo.fullName)") : Text("Follow \(repo.fullName)"))
            .help(followed ? "Unfollow" : "Follow")
        }
    }
}
