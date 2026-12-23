#if os(iOS)
import SwiftUI
import TabletopKit

/// Settings on iPhone and iPad; the Mac has its own window in MacSettingsView.swift.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var token = ""
    @State private var managing = false
    /// A first GitHub token goes on to its repos, as another service does.
    @State private var picking = false
    @State private var busy = false
    @Environment(\.dismiss) private var dismiss
    @AppStorage("density", store: .app) private var density = Density.default
    @AppStorage("onlyWithBacklog", store: .app) private var onlyWithBacklog = false
    /// This view applies the language itself and reads it from the setting.
    @AppStorage(AppLanguage.storageKey, store: .app) private var language = AppLanguage.system

    private static let tokenURL = SetupView.newTokenURL

    var body: some View {
        @Bindable var model = model
        return Form {
            Section {
                TextField("Your name", text: $model.ownerName)
                    .textContentType(.givenName)
                    .autocorrectionDisabled()
            } header: {
                Text("Your name")
            } footer: {
                Text("Waiting on me shows the blocked items that wait on this name.")
            }

            Section {
                Picker("Spacing", selection: $density) {
                    ForEach(Density.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                Toggle("Hide repos without a backlog", isOn: $onlyWithBacklog)
            } header: {
                Text("Lists")
            }

            Section {
                Picker("Language", selection: $language) {
                    Text("System").tag(AppLanguage.system)
                    // Each language by its own name, so it can be found whatever the app speaks now.
                    Text(verbatim: "English").tag(AppLanguage.en)
                    Text(verbatim: "Nederlands").tag(AppLanguage.nl)
                    Text(verbatim: "Français").tag(AppLanguage.fr)
                }
            } header: {
                Text("Language")
            } footer: {
                Text("System uses the language of this device when it is English, Dutch or French, and English otherwise.")
            }

            Section {
                if model.hasToken {
                    LabeledContent("GitHub token") {
                        Text(model.tokenRejected ? "Not accepted by GitHub" : "Saved on this device")
                    }
                    Button("Remove token", role: .destructive) {
                        Task { await model.setToken("") }
                    }
                } else {
                    Button("Set up step by step") { openSetup() }
                    TokenField(title: "Paste a GitHub token", text: $token)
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
            } header: {
                Text("GitHub")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Create a classic token with the repo scope: it reaches every repo of your account and of the organisations you belong to. It stays in this device's Keychain.")
                    Link("Create a token on GitHub", destination: Self.tokenURL)
                }
            }

            ConnectionsSection()

            if model.hasToken || !model.connections.connections.isEmpty {
                Section {
                    Picker("Settings repo", selection: Binding(
                        get: { model.settingsRepo },
                        set: { repo in Task { await model.setSettingsRepo(repo) } }
                    )) {
                        Text("None").tag(RepoRef?.none)
                        ForEach(model.available) { Text($0.fullName).tag(RepoRef?.some($0)) }
                    }
                } header: {
                    Text("Sync")
                } footer: {
                    if let status = model.settingsStatus?(language.locale) {
                        Text("\(status) Pick the same repo on every device; the list of followed repos lives there in .tabletop/settings.json.")
                    } else {
                        Text("Pick the same repo on every device; the list of followed repos lives there in .tabletop/settings.json.")
                    }
                }

                Section {
                    Button("Manage followed repos") { managing = true }
                } header: {
                    Text("Followed repos")
                } footer: {
                    Text("\(model.followed.count) of \(model.available.count) followed")
                }
            }

            Section {
                NavigationLink("Agent commands") { HelpContent() }
            } header: {
                Text("Help")
            } footer: {
                Text("Which commands fill your backlog, and where you type them.")
            }

            Section {
                VersionText()
            } header: {
                Text("About")
            }
        }
        .formStyle(.grouped)
        .sheet(isPresented: $managing) { AddReposView().appLanguage() }
        .sheet(isPresented: $picking) { AddReposView(first: .gitHub).appLanguage() }
        .navigationTitle(language.locale.text("Settings"))
        .appLanguage()
    }

    /// The walkthrough is a sheet of the main window: Settings steps aside for it.
    private func openSetup() {
        model.showSettings = false
        // One sheet at a time on iOS: the walkthrough waits until Settings has gone.
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            model.showSetup = true
        }
    }
}
#endif
