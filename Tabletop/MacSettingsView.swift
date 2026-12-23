#if os(macOS)
import SwiftUI
import TabletopKit

/// The sections of the Mac's Settings window (B-065).
enum SettingsSection: CaseIterable, Identifiable {
    case connections, repos, lists, notifications, language, help, about

    var id: Self { self }

    var title: String.LocalizationValue {
        switch self {
        case .connections: "Connections"
        case .repos: "Repos"
        case .lists: "Lists"
        case .notifications: "Notifications"
        case .language: "Language"
        case .help: "Help"
        case .about: "About"
        }
    }

    var symbol: String {
        switch self {
        case .connections: "key.fill"
        case .repos: "folder.fill"
        case .lists: "list.bullet"
        case .notifications: "bell.badge.fill"
        case .language: "globe"
        case .help: "questionmark"
        case .about: "info"
        }
    }

    var tint: Color {
        switch self {
        case .connections: .blue
        case .repos: .teal
        case .lists: .purple
        case .notifications: .red
        case .language: .green
        case .help: .orange
        case .about: .gray
        }
    }
}

/// The Mac's Settings window: sections on the left, the cards of the chosen one on the right.
/// iPhone and iPad keep the single form in SettingsView.swift.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    /// This window applies the language itself and reads it from the setting.
    @AppStorage(AppLanguage.storageKey, store: .app) private var language = AppLanguage.system
    @State private var section: SettingsSection? = .connections

    var body: some View {
        NavigationSplitView {
            List(SettingsSection.allCases, selection: $section) { section in
                Label {
                    Text(verbatim: language.locale.text(section.title))
                } icon: {
                    Image(systemName: section.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(section.tint.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .padding(.vertical, 3)
            }
            .frame(minWidth: 180)
            .toolbar(removing: .sidebarToggle)
            .navigationSplitViewColumnWidth(min: 180, ideal: 190, max: 240)
        } detail: {
            ScrollView {
                VStack(spacing: 18) { cards }
                    .padding(24)
                    .frame(maxWidth: 640)
                    .frame(maxWidth: .infinity)
            }
            // Every section starts at its top.
            .id(section)
            // Resolved here: the window takes its title from outside this view's locale.
            .navigationTitle(language.locale.text((section ?? .connections).title))
        }
        .toggleStyle(CardToggleStyle())
        .labeledContentStyle(CardRowStyle())
        .frame(minWidth: 700, minHeight: 480)
        // "Open Settings" after GitHub refused the token leads to the token.
        .onChange(of: model.tokenRejected, initial: true) { _, rejected in
            if rejected { section = .connections }
        }
        .appLanguage()
    }

    @ViewBuilder private var cards: some View {
        switch section ?? .connections {
        case .connections:
            NameCard()
            GitHubCard {
                // The walkthrough is a sheet of the main window: Settings steps aside for it.
                model.showSetup = true
                dismiss()
            }
            ServicesCard()
            TokenHelpCard()
        case .repos:
            if model.hasToken || !model.connections.connections.isEmpty {
                SyncCard()
                FollowedCard()
            } else {
                SettingsCard("No repos yet", caption: "Connect GitHub or another service first; its repos then show here.") {
                    Button("Connections") { section = .connections }
                }
            }
        case .lists:
            ListsCard()
        case .notifications:
            NotifySection()
        case .language:
            LanguageCard()
        case .help:
            SettingsCard("Commands for your agent", caption: "Which commands fill your backlog, and where you type them.") {
                Button("Agent commands") {
                    model.showHelp = true
                    dismiss()
                }
            }
        case .about:
            AboutCards()
        }
    }
}

// MARK: Building blocks

/// A rounded card: a bold title with one line of explanation, a control on its right and rows below.
struct SettingsCard<Accessory: View, Rows: View>: View {
    private let title: LocalizedStringKey
    private let caption: LocalizedStringKey
    private let accessory: Accessory
    private let rows: Rows

    init(_ title: LocalizedStringKey, caption: LocalizedStringKey,
         @ViewBuilder accessory: () -> Accessory, @ViewBuilder rows: () -> Rows = { EmptyView() }) {
        self.title = title
        self.caption = caption
        self.accessory = accessory()
        self.rows = rows()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).accessibilityAddTraits(.isHeader)
                    Text(caption).font(.callout).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                accessory.fixedSize()
            }
            rows
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.separator.opacity(0.6)))
    }
}

/// Smaller help below a card's rows, with the links that go with it.
private struct CardNote<Links: View>: View {
    private let text: LocalizedStringKey
    private let links: Links

    init(_ text: LocalizedStringKey, @ViewBuilder links: () -> Links = { EmptyView() }) {
        self.text = text
        self.links = links()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            links
        }
        .font(.callout)
    }
}

/// Label on the left, control on the right, as a form row has it.
private struct CardRowStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) { configuration.label }
            Spacer(minLength: 0)
            configuration.content
        }
    }
}

private struct CardToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 16) {
            // The switch itself carries this label for VoiceOver.
            VStack(alignment: .leading, spacing: 2) { configuration.label }
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            Toggle(configuration).labelsHidden().toggleStyle(.switch)
        }
    }
}

// MARK: Connections

private struct GitHubCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    @State private var token = ""
    @State private var busy = false
    @State private var picking = false
    let openSetup: () -> Void

    var body: some View {
        SettingsCard("GitHub", caption: "Tabletop reads and writes your GitHub repos with a token.") {
            if !model.hasToken { Button("Set up step by step") { openSetup() } }
        } rows: {
            if model.hasToken {
                LabeledContent {
                    Button("Remove token", role: .destructive) {
                        Task { await model.setToken("") }
                    }
                } label: {
                    Text("GitHub token")
                    Text(model.tokenRejected ? "Not accepted by GitHub" : "Saved on this device")
                        .font(.callout)
                        .foregroundStyle(model.tokenRejected ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                }
            } else {
                HStack {
                    TokenField(title: "Paste a GitHub token", text: $token, placeholder: locale.text("Paste a GitHub token"))
                    Button("Save token") {
                        busy = true
                        Task {
                            await model.setToken(token)
                            token = ""
                            busy = false
                            picking = model.offersFirstGitHubRepos
                        }
                    }
                    .disabled(token.isEmpty || busy)
                }
            }
            CardNote("Create a classic token with the repo scope: it reaches every repo of your account and of the organisations you belong to. It stays in this device's Keychain.") {
                Link("Create a token on GitHub", destination: SetupView.newTokenURL)
            }
        }
        .sheet(isPresented: $picking) { AddReposView(first: .gitHub).appLanguage() }
    }
}

private struct ServicesCard: View {
    @Environment(AppModel.self) private var model
    @State private var adding = false

    var body: some View {
        SettingsCard("Other services", caption: "Codeberg, GitLab or your own Forgejo, each with its own token.") {
            Button("Add a connection") { adding = true }
        } rows: {
            ForEach(model.connections.connections) { connection in
                LabeledContent {
                    Button("Remove", role: .destructive) { model.removeConnection(connection) }
                } label: {
                    Text(verbatim: connection.service)
                    Text(verbatim: connection.host).font(.callout).foregroundStyle(.secondary)
                }
            }
        }
        .sheet(isPresented: $adding) {
            AddConnectionView().appLanguage()
        }
    }
}

private struct TokenHelpCard: View {
    var body: some View {
        SettingsCard("What a token needs", caption: "The scopes and versions Tabletop works with on each service.") {
        } rows: {
            CardNote("A Codeberg token needs the scopes \(HostKind.codeberg.scopes.joined(separator: ", ")). Each token stays in this device's Keychain and goes only to its own service.") {
                Link("Which scopes a token needs", destination: HostKind.codeberg.scopeHelp)
            }
            CardNote("A GitLab token needs the scope \(HostKind.gitlab.scopes.joined(separator: ", ")). On a self-managed GitLab, Tabletop needs version \(HostKind.gitlab.minimumVersion ?? "") or newer.") {
                Link("Which scope a GitLab token needs", destination: HostKind.gitlab.scopeHelp)
                if let versions = HostKind.gitlab.versionHelp {
                    Link("Which GitLab versions are supported", destination: versions)
                }
            }
            CardNote("A self-hosted Forgejo needs release \(HostKind.minimumForgejo.description) or newer, at an https address with a trusted certificate.") {
                Link("Supported Forgejo releases", destination: HostKind.releaseSchedule)
            }
        }
    }
}

// MARK: Repos

private struct SyncCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale

    var body: some View {
        SettingsCard("Sync", caption: "Keeps your list of followed repos the same on every device.") {
        } rows: {
            LabeledContent("Settings repo") {
                Picker("Settings repo", selection: Binding(
                    get: { model.settingsRepo },
                    set: { repo in Task { await model.setSettingsRepo(repo) } }
                )) {
                    Text("None").tag(RepoRef?.none)
                    ForEach(model.available) { Text($0.fullName).tag(RepoRef?.some($0)) }
                }
                .labelsHidden()
                .fixedSize()
            }
            if let status = model.settingsStatus?(locale) {
                CardNote("\(status) Pick the same repo on every device; the list of followed repos lives there in .tabletop/settings.json.")
            } else {
                CardNote("Pick the same repo on every device; the list of followed repos lives there in .tabletop/settings.json.")
            }
        }
    }
}

private struct FollowedCard: View {
    @Environment(AppModel.self) private var model
    @State private var managing = false

    var body: some View {
        SettingsCard("Followed repos", caption: "Followed repos show in the sidebar. The + there opens the same list.") {
            Button("Manage followed repos") { managing = true }
        } rows: {
            Text("\(model.followed.count) of \(model.available.count) followed").foregroundStyle(.secondary)
        }
        .sheet(isPresented: $managing) { AddReposView().appLanguage() }
    }
}

// MARK: Your name

private struct NameCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        SettingsCard("Your name", caption: "Waiting on me shows the blocked items that wait on this name.") {
        } rows: {
            TextField("Your name", text: $model.ownerName)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .labelsHidden()
        }
    }
}

// MARK: Lists and language

private struct ListsCard: View {
    @AppStorage("density", store: .app) private var density = Density.default
    @AppStorage("onlyWithBacklog", store: .app) private var onlyWithBacklog = false

    var body: some View {
        SettingsCard("Spacing", caption: "How much room each item takes in a list.") {
            Picker("Spacing", selection: $density) {
                ForEach(Density.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        SettingsCard("Hide repos without a backlog", caption: "Leaves followed repos with no BACKLOG.md out of the sidebar. A search still finds them.") {
            Toggle("Hide repos without a backlog", isOn: $onlyWithBacklog)
                .labelsHidden()
                .toggleStyle(.switch)
        }
    }
}

private struct LanguageCard: View {
    @AppStorage(AppLanguage.storageKey, store: .app) private var language = AppLanguage.system

    var body: some View {
        SettingsCard("Language", caption: "System uses the language of this device when it is English, Dutch or French, and English otherwise.") {
            Picker("Language", selection: $language) {
                Text("System").tag(AppLanguage.system)
                // Each language by its own name, so it can be found whatever the app speaks now.
                Text(verbatim: "English").tag(AppLanguage.en)
                Text(verbatim: "Nederlands").tag(AppLanguage.nl)
                Text(verbatim: "Français").tag(AppLanguage.fr)
            }
            .labelsHidden()
        }
    }
}

// MARK: About

private struct AboutCards: View {
    private static let site = URL(string: "https://tabletop.coachsteff.live/")!
    private static let info = Bundle.main.infoDictionary ?? [:]
    private static let version = info["CFBundleShortVersionString"] as? String ?? ""
    private static let build = info["CFBundleVersion"] as? String ?? ""

    var body: some View {
        VStack(spacing: 6) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 96, height: 96)
                .accessibilityHidden(true)
            Text(verbatim: "Tabletop").font(.title.bold())
            Text("Version \(Self.version) (\(Self.build))").foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)

        SettingsCard("Designed by CoachSteff", caption: "© 2026 Steff Vanhaverbeke, CS Workx (BE)") {
            Link(destination: URL(string: "https://coachsteff.live/")!) { Text(verbatim: "coachsteff.live") }
        }
        SettingsCard("Links", caption: "More about Tabletop, and help when you are stuck.") {
        } rows: {
            LabeledContent("Website") {
                Link(destination: Self.site) { Text(verbatim: "tabletop.coachsteff.live") }
            }
            LabeledContent("Support") {
                Link(destination: Self.site.appending(path: "support.html")) { Text("Questions and answers") }
            }
            LabeledContent("Privacy") {
                Link(destination: Self.site.appending(path: "privacy.html")) { Text("Privacy policy") }
            }
        }
    }
}
#endif
