import SwiftUI
import TabletopKit

#if os(iOS)
/// Settings: the services added besides GitHub, each with its own token (B-054). The Mac shows them in MacSettingsView.swift.
struct ConnectionsSection: View {
    @Environment(AppModel.self) private var model
    @State private var adding = false

    var body: some View {
        Section {
            ForEach(model.connections.connections) { connection in
                LabeledContent {
                    Button("Remove", role: .destructive) { model.removeConnection(connection) }
                } label: {
                    Text(verbatim: connection.service)
                    Text(verbatim: connection.host)
                }
            }
            Button("Add a connection") { adding = true }
                // On the button, not the section: a form gives each row of a section its modifiers, and
                // several rows presenting one sheet closed Settings instead.
                .sheet(isPresented: $adding) { AddConnectionView().appLanguage() }
        } header: {
            Text("Other services")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text("A Codeberg token needs the scopes \(HostKind.codeberg.scopes.joined(separator: ", ")). Each token stays in this device's Keychain and goes only to its own service.")
                Link("Which scopes a token needs", destination: HostKind.codeberg.scopeHelp)
                Text("A GitLab token needs the scope \(HostKind.gitlab.scopes.joined(separator: ", ")). On a self-managed GitLab, Tabletop needs version \(HostKind.gitlab.minimumVersion ?? "") or newer.")
                Link("Which scope a GitLab token needs", destination: HostKind.gitlab.scopeHelp)
                if let versions = HostKind.gitlab.versionHelp {
                    Link("Which GitLab versions are supported", destination: versions)
                }
                Text("A self-hosted Forgejo needs release \(HostKind.minimumForgejo.description) or newer, at an https address with a trusted certificate.")
                Link("Supported Forgejo releases", destination: HostKind.releaseSchedule)
            }
        }
    }
}
#endif

/// Pick a kind of service, its address and a token; the token is kept only once the service accepts it.
struct AddConnectionView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var kind: HostKind
    @State private var address: String
    /// Held only here while it is checked; kept in the Keychain once the service accepts it.
    @State private var token: String
    @State private var problem: AppText?
    /// The service being checked, from the press on Connect until its repos or an error show (B-094).
    @State private var connecting: Connection?
    /// The check itself, so Cancel can stop it before anything is kept.
    @State private var check: Task<Void, Never>?
    /// Once kept, the same sheet goes on to its repos (B-075).
    @State private var connected: Connection?
    /// Told once a connection is kept, so the walkthrough can close with this sheet.
    private let onConnected: () -> Void

    init(kind: HostKind = .codeberg, address: String? = nil, token: String = "", onConnected: @escaping () -> Void = {}) {
        self.onConnected = onConnected
        _kind = State(initialValue: kind)
        _address = State(initialValue: address ?? kind.defaultAddress)
        _token = State(initialValue: token)
    }

    var body: some View {
        if let connected {
            AddReposView(first: connected)
        } else {
            form
        }
    }

    private var form: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Service", selection: $kind) {
                        ForEach(HostKind.allCases) { $0 == .forgejo ? Text("Forgejo (self-hosted)").tag($0) : Text(verbatim: $0.name).tag($0) }
                    }
                    labeled("Address") {
                        TextField("Address", text: $address, prompt: kind == .forgejo ? Text(verbatim: "https://git.example.org/forgejo") : Self.noPrompt)
                            .autocorrectionDisabled()
                            #if os(iOS)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            #endif
                    }
                    labeled("Token") {
                        TokenField(title: "Token", text: $token, prompt: Self.noPrompt)
                    }
                    #if os(iOS)
                    // Right under the token, where the keyboard never covers it.
                    if let connecting { progress(connecting) }
                    #endif
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if kind.scopes.count == 1 {
                            Text("Create a token with the scope \(kind.scopes[0]) and nothing more. It stays in this device's Keychain and goes only to this address.")
                        } else {
                            Text("Create a token with the scopes \(kind.scopes.joined(separator: ", ")) and nothing more. It stays in this device's Keychain and goes only to this address.")
                        }
                        if let connection = try? kind.connection(address: address), let page = kind.tokenPage(connection) {
                            Link("Create a token on \(kind == .forgejo ? connection.host : kind.name)", destination: page)
                        }
                        Link("Which scopes a token needs", destination: kind.scopeHelp)
                        if kind == .forgejo {
                            Text("Forgejo \(HostKind.minimumForgejo.description) or newer. If Forgejo runs under a subpath, include it in the address.")
                            Link("Supported Forgejo releases", destination: HostKind.releaseSchedule)
                        } else if let version = kind.minimumVersion {
                            Text("For a self-managed \(kind.name), enter its own https address, including any subpath such as /gitlab. Version \(version) or newer.")
                            if let versions = kind.versionHelp {
                                Link("Which \(kind.name) versions are supported", destination: versions)
                            }
                        }
                    }
                }
                if let problem {
                    Section {
                        Label(problem(locale), systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                    }
                }
                if let terms = kind.agentTerms {
                    // Below the problem, which would otherwise end up behind the iPhone's keyboard.
                    Section {} footer: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Codeberg discourages repos that AI agents run on their own, and its terms do not allow projects that are mostly AI-written code.")
                            Link("What Codeberg says about AI projects", destination: terms)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .formSheetTitle(locale.text("Add a connection"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        check?.cancel()
                        dismiss()
                    }
                }
                #if os(macOS)
                if let connecting {
                    // An item of its own: beside Connect in one item, the text was cut off.
                    ToolbarItem(placement: .automatic) { progress(connecting).fixedSize() }
                }
                #endif
                ToolbarItem(placement: .confirmationAction) {
                    Button { connect() } label: {
                        #if os(iOS)
                        if connecting == nil { Text("Connect") } else { ProgressView() }
                        #else
                        Text("Connect")
                        #endif
                    }
                    .accessibilityLabel("Connect")
                    .disabled(Credentials.cleaned(token).isEmpty || connecting != nil)
                }
            }
            // Swiping the sheet away on iPhone stops the check as well.
            .onDisappear { check?.cancel() }
            .onChange(of: kind) { address = kind.defaultAddress }
            .onChange(of: address) { problem = nil }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 320)
        #endif
    }

    private func progress(_ connection: Connection) -> some View {
        HStack(spacing: 8) {
            ProgressView().controlSize(.small)
            Text("Connecting to \(connection.service)…").foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    /// The Mac form draws a field's title as its label; iPhone and iPad only as a placeholder, so there it gets one.
    private func labeled(_ title: LocalizedStringKey, @ViewBuilder field: () -> some View) -> some View {
        #if os(iOS)
        LabeledContent(title) {
            field()
                .multilineTextAlignment(.trailing)
                // Asks for little and takes the rest of the row, so a long token stays beside its label (B-095).
                .frame(idealWidth: 100, maxWidth: .infinity)
        }
        #else
        field()
        #endif
    }

    /// On iOS an empty prompt keeps the title from showing twice, as label and as placeholder.
    private static var noPrompt: Text? {
        #if os(iOS)
        Text(verbatim: "")
        #else
        nil
        #endif
    }

    private func connect() {
        guard connecting == nil else { return }
        problem = nil
        let connection: Connection
        do {
            connection = try kind.connection(address: address)
        } catch {
            problem = .error(error)
            return
        }
        let kind = kind, token = Credentials.cleaned(token)
        connecting = connection
        check = Task { await connect(connection, kind: kind, token: token) }
    }

    private func connect(_ connection: Connection, kind: HostKind, token: String) async {
        defer { connecting = nil }
        let result: TokenCheck = model.demo ? .valid(login: "demo", repos: []) : await kind.check(connection, token: token)
        guard !Task.isCancelled else { return }
        // Accepted: closing the sheet from here on no longer interrupts keeping it and loading its repos.
        check = nil
        if case .valid = result {
            await model.addConnection(connection, token: token)
            self.token = ""
            onConnected()
            connected = connection
        } else {
            problem = Self.problem(result, kind: kind, on: connection)
            // Emptied, so the next paste replaces the refused token; one pasted during the check stays.
            if result.refusesToken, Credentials.cleaned(self.token) == token { self.token = "" }
        }
    }

    /// What to tell the user about a token the service did not accept. What to do comes first: the iPhone's keyboard can cover the end.
    static func problem(_ check: TokenCheck, kind: HostKind, on connection: Connection) -> AppText {
        let service = connection.service
        let scopes = kind.scopes.joined(separator: ", ")
        let host = connection.host
        switch check {
        case .valid:
            return AppText.verbatim("")
        case .invalid:
            return AppText { $0.text("Paste a new token here: \(service) did not accept this one. It may have expired, been revoked or mistyped.") }
        case .insufficient:
            return AppText { $0.text("Paste a new token here with these scopes: \(scopes). \(service) knows this one, but it cannot read and write your repos.") }
        case .offline:
            return AppText { $0.text("\(host) could not be reached. Check the address and your internet connection.") }
        case .failed(.untrustedCertificate(let host)):
            return AppText { $0.text("The certificate of \(host) could not be verified, so Tabletop sent nothing to it. Give the server a certificate from a public authority, or install and trust its own certificate on this device first.") }
        case .failed(.notFound) where kind == .forgejo:
            return AppText { $0.text("No Forgejo answered at https://\(host)/api/v1. Check the address, including any subpath.") }
        case .failed(let error):
            return .error(error, on: connection)
        }
    }
}

extension View {
    /// The sheet's title. The Mac sets a sheet's own title further in than the form, so there it is drawn above it, at the form's edge.
    func formSheetTitle(_ title: String) -> some View {
        #if os(macOS)
        VStack(spacing: 0) {
            Text(verbatim: title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding([.horizontal, .top], 20)
                .padding(.bottom, 8)
            self
        }
        #else
        navigationTitle(title)
        #endif
    }
}
