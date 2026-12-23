import SwiftUI
import TabletopKit

/// The walkthrough from "no token" to a first open backlog (B-048). It can be left at any step
/// and opened again from the first screen, the repo list, the sample backlogs and Settings.
enum SetupStep: Int, CaseIterable {
    /// `skills` teaches the agent commands (B-049). It needs no token, and Help shows the same lesson.
    case welcome, create, paste, pick, skills
}

struct SetupView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    @State private var step: SetupStep
    /// Held only here while it is checked; kept in the Keychain once GitHub accepts it, never anywhere else.
    @State private var token = ""
    /// The last token that failed the check, for Check again after its permissions were changed on GitHub:
    /// a refused token is taken out of the field.
    @State private var failed = ""
    @State private var checking = false
    @State private var outcome: TokenCheck?
    @State private var login = ""
    @State private var filter = ""
    @State private var addingOther = false
    @State private var connectedOther = false

    /// A classic token with the repo scope ticked and a name filled in. SPEC: one classic token
    /// reaches every repo of the account and its organisations; a fine-grained one only one owner.
    static let newTokenURL = URL(string: "https://github.com/settings/tokens/new?scopes=repo&description=Tabletop")!
    static let tokensURL = URL(string: "https://github.com/settings/tokens")!

    init(step: SetupStep = .welcome, outcome: TokenCheck? = nil, token: String = "") {
        // Seeded here, not in onAppear: a sheet keeps what it first drew.
        _step = State(initialValue: step)
        _outcome = State(initialValue: outcome)
        _token = State(initialValue: token)
        if case .valid(let user, _) = outcome { _login = State(initialValue: user) }
    }

    /// The walkthrough from its first step, or in Debug builds where the launch arguments ask:
    /// `-demoSetup welcome|create|paste|pick|skills` opens that step, and with `paste`,
    /// `-demoSetupProblem invalid|scope|access|organisation|offline` shows that answer from GitHub,
    /// so every state can be seen without a token.
    static func forLaunch() -> SetupView {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        func value(_ key: String) -> String? {
            args.firstIndex(of: key).flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil }
        }
        guard let name = value("-demoSetup"), let step = SetupStep.allCases.first(where: { "\($0)" == name }) else {
            return SetupView()
        }
        let outcome: TokenCheck? = switch value("-demoSetupProblem") {
        case "invalid": .invalid
        case "scope": .insufficient(.repoScope)
        case "access": .insufficient(.repoAccess)
        case "organisation": .insufficient(.organisation)
        case "offline": .offline
        default: step == .pick ? .valid(login: "octocat", repos: demoRepos) : nil
        }
        return SetupView(step: step, outcome: outcome, token: step == .paste ? "ghp_demoTokenNotReal0000000000000000000" : "")
        #else
        return SetupView()
        #endif
    }

    #if DEBUG
    static let demoRepos = ["demo/tabletop-demo", "demo/website", "demo-org/notes", "demo-org/handbook"]
        .compactMap(RepoRef.init(id:))
    #endif

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Group {
                    switch step {
                    case .welcome: welcome
                    case .create: create
                    case .paste: paste
                    case .pick: pick
                    case .skills: page { AgentCommandsLesson() }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                Divider()
                footer.padding()
            }
            .navigationTitle(title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            #if os(iOS)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Not now") { model.showSetup = false }
                }
            }
            #endif
        }
        // Once another service is connected the walkthrough has nothing left to do: on to the repo list.
        .sheet(isPresented: $addingOther, onDismiss: { if connectedOther { model.showSetup = false } }) {
            AddConnectionView { connectedOther = true }.appLanguage()
        }
        #if os(macOS)
        .frame(width: 540, height: 600)
        #endif
    }

    private var title: String {
        let n = step.rawValue + 1, total = SetupStep.allCases.count
        return locale.text("Step \(n) of \(total)")
    }

    // MARK: Steps

    private var welcome: some View {
        page {
            Image(systemName: "key.horizontal")
                .font(.system(size: 44))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            Text("Connect Tabletop to GitHub").font(.title2.bold())
            Text("Tabletop reads and edits the BACKLOG.md files in your GitHub repos. To reach them it needs a personal access token: a password made only for Tabletop, which you create on GitHub and can revoke there at any time.")
            Text("The token is kept in this device's Keychain. Tabletop never shows it again and sends it only to GitHub.")
                .foregroundStyle(.secondary)
            Button("Use another service") { addingOther = true }
            Text("Just looking around? Close this and try the sample backlogs: they need no token.")
                .foregroundStyle(.secondary)
        }
    }

    private var create: some View {
        page {
            Text("Create a token on GitHub").font(.title2.bold())
            fact("key", "**Type:** a personal access token (classic). Tabletop is set up for this type: one classic token reaches your own repos and those of your organisations.")
            fact("checkmark.shield", "**Permission:** tick the **repo** scope. It lets Tabletop read and write files in your repos, private ones included. Nothing else is needed. The link below ticks it for you.")
            fact("calendar", "**Expiration:** pick a date that suits you, such as 90 days. When it runs out GitHub stops accepting the token: create a new one and paste it in Settings.")
            fact("building.2", "**Organisations:** if an organisation uses single sign-on, click **Configure SSO** next to the token on GitHub and authorise that organisation. Some organisations block classic tokens; their owners can allow them.")
            Link(destination: Self.newTokenURL) {
                Label("Open GitHub's token page", systemImage: "arrow.up.forward.app")
            }
            .buttonStyle(.borderedProminent)
            Text("GitHub shows the token once. Copy it, then come back here.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var paste: some View {
        page {
            Text("Paste your token").font(.title2.bold())
            Text("It stays hidden while you paste it. Tabletop checks it with GitHub before keeping it.")
                .foregroundStyle(.secondary)
            HStack {
                TokenField(title: "Token", text: $token, placeholder: locale.text("Token"))
                    .textFieldStyle(.roundedBorder)
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .autocorrectionDisabled()
                    .onSubmit { check() }
                    // Emptying the field after a refusal keeps the reason on screen.
                    .onChange(of: token) { if !token.isEmpty { outcome = nil } }
                PasteButton(payloadType: String.self) { strings in
                    token = strings.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                }
                .labelStyle(.iconOnly)
            }
            if checking {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Checking with GitHub…").foregroundStyle(.secondary)
                }
            } else if let outcome, outcome.isProblem {
                problem(outcome)
            }
        }
    }

    private var pick: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Open your first backlog").font(.title2.bold())
                Text("Connected as \(login.isEmpty ? locale.text("your GitHub account") : login). Pick a repo to open its backlog; if it has no BACKLOG.md yet, Tabletop offers to create one. Add more repos later with + above the repo list.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                TextField("Filter", text: $filter)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
            }
            .padding([.horizontal, .top])
            List(repos) { repo in
                Button { Task { await model.openFirst(repo); step = .skills } } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(repo.name).font(.body.weight(.medium))
                            Text(repo.owner).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if model.followed.contains(repo) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.tint)
                                .accessibilityLabel("Followed")
                        }
                        Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .overlay {
                if repos.isEmpty {
                    Text(filter.isEmpty ? "Loading your repos…" : "No repo matches \u{201C}\(filter)\u{201D}.")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var repos: [RepoRef] {
        let f = filter.trimmingCharacters(in: .whitespaces).lowercased()
        // Repos with a backlog are the likely first pick, so they come first.
        let all = model.available.sorted { a, b in
            let aHas = model.session(a) != nil, bHas = model.session(b) != nil
            return aHas != bHas ? aHas : a < b
        }
        return f.isEmpty ? all : all.filter { $0.fullName.lowercased().contains(f) }
    }

    // MARK: Footer

    @ViewBuilder
    private var footer: some View {
        HStack {
            #if os(macOS)
            // A Mac sheet puts toolbar buttons in a bar of their own, so the way out joins the others here.
            if step != .pick && step != .skills {
                Button("Not now") { model.showSetup = false }
                    .keyboardShortcut(.cancelAction)
            }
            #endif
            if step != .welcome && step != .pick {
                Button("Back") { step = SetupStep(rawValue: step.rawValue - 1) ?? .welcome }
            }
            Spacer()
            switch step {
            case .welcome:
                Button("Continue") { step = .create }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            case .create:
                Button("I have my token") { step = .paste }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            case .paste:
                Button("Check token") { check() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || checking)
            case .pick:
                Button("Later") { step = .skills }
            case .skills:
                Button("Skip") { model.showSetup = false }
                Button("Done") { model.showSetup = false }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
    }

    // MARK: Checking

    /// Checks what is in the field, or the `again` token when the field is empty.
    private func check(again: String = "") {
        let typed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        let pasted = typed.isEmpty ? again : typed
        guard !pasted.isEmpty, !checking else { return }
        checking = true
        outcome = nil
        Task {
            let result = await GitHubClient(token: pasted).checkToken()
            if case .valid(let user, let repos) = result {
                await model.connect(token: pasted, repos: repos)
                token = ""
                failed = ""
                login = user
                step = .pick
            } else {
                failed = pasted
                // Emptied, so the next paste replaces the refused token; one pasted during the check stays.
                if result.refusesToken, token.trimmingCharacters(in: .whitespacesAndNewlines) == pasted { token = "" }
            }
            outcome = result
            checking = false
        }
    }

    /// What went wrong and the one thing to do about it. The token itself is never part of it.
    private func problem(_ outcome: TokenCheck) -> some View {
        let (icon, heading, detail): (String, LocalizedStringKey, LocalizedStringKey) = switch outcome {
        case .invalid:
            ("xmark.octagon", "GitHub did not accept this token",
             "It may be mistyped, cut off when copied, expired or revoked. Copy it again, or create a new one.")
        case .insufficient(.repoScope):
            ("lock.trianglebadge.exclamationmark", "This token cannot reach your backlogs",
             "GitHub knows the token, but the **repo** scope is not ticked. Edit the token on GitHub, tick **repo**, save, then check again.")
        case .insufficient(.repoAccess):
            ("lock.trianglebadge.exclamationmark", "This token reaches no repositories",
             "GitHub knows the token, but it gives access to no repo. Edit it on GitHub so it reaches the repos with your backlogs, then check again.")
        case .insufficient(.organisation):
            ("building.2", "An organisation has to allow this token",
             "On GitHub, click **Configure SSO** next to the token and authorise the organisation, or ask its owners to allow classic tokens. Then check again.")
        case .offline:
            ("wifi.slash", "GitHub cannot be reached",
             "Check that this device is online, then try again. Nothing was saved yet.")
        case .failed, .valid:
            ("exclamationmark.triangle", "The token could not be checked", "GitHub did not give a clear answer. Wait a moment, then try again.")
        }
        return GroupBox {
            VStack(alignment: .leading, spacing: 10) {
                Label { Text(heading).font(.headline) } icon: { Image(systemName: icon) }
                    .foregroundStyle(.orange)
                Text(detail).fixedSize(horizontal: false, vertical: true)
                if case .failed(let error) = outcome {
                    Text(AppText.error(error)(locale)).font(.footnote).foregroundStyle(.secondary)
                }
                switch outcome {
                case .invalid:
                    Link(destination: Self.newTokenURL) { Label("Create a new token", systemImage: "arrow.up.forward.app") }
                        .buttonStyle(.bordered)
                case .insufficient:
                    HStack {
                        Link(destination: Self.tokensURL) { Label("Edit tokens on GitHub", systemImage: "arrow.up.forward.app") }
                            .buttonStyle(.bordered)
                        Button("Check again") { check(again: failed) }.disabled(token.isEmpty && failed.isEmpty)
                    }
                default:
                    Button("Try again") { check(again: failed) }.buttonStyle(.bordered).disabled(token.isEmpty && failed.isEmpty)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: Layout

    private func page<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) { content() }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 520, alignment: .leading)
                .padding()
                .frame(maxWidth: .infinity)
        }
    }

    private func fact(_ icon: String, _ text: LocalizedStringKey) -> some View {
        Label { Text(text).fixedSize(horizontal: false, vertical: true) } icon: {
            Image(systemName: icon).foregroundStyle(.tint).frame(width: 24)
        }
    }
}

extension TokenCheck {
    var isProblem: Bool {
        if case .valid = self { return false }
        return true
    }
}
