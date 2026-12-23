import SwiftUI
import TabletopKit

/// A repo's `autopilot:` block (backlog skill, "Autopilot"): shown and edited field by field.
/// An invalid block is shown as it is written, with its problems, and never rewritten from here.
struct AutopilotSettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    #if os(iOS)
    @Environment(\.dynamicTypeSize) private var typeSize
    #endif
    let repo: RepoRef
    /// Seeded in init: a segmented Picker in a sheet keeps its first-drawn value when state changes in onAppear.
    @State private var draft: AutopilotSettings?
    private let initial: AutopilotStatus

    init(repo: RepoRef, initial: AutopilotStatus) {
        self.repo = repo
        self.initial = initial
        if case .valid(let s, _) = initial { _draft = State(initialValue: s) } else { _draft = State(initialValue: nil) }
    }

    private var saved: AutopilotSettings? {
        if case .valid(let s, _) = initial { return s }
        return nil
    }

    private var runnerChecked: Bool {
        if case .valid(_, let checked) = initial { return checked }
        return false
    }

    private var problems: [AutopilotProblem] { draft?.problems(roles: model.globalAutopilot.roles) ?? [] }

    private var changes: [AutopilotChange] {
        guard let draft else { return [] }
        // A new block is written whole, so every field is there to read and change in the file.
        guard let saved else { return AutopilotField.allCases.map { AutopilotChange(field: $0, value: draft[$0]) } }
        return draft.changes(from: saved)
    }

    var body: some View {
        NavigationStack {
            Form {
                switch initial {
                case .invalid(let found):
                    invalid(found)
                case .none where draft == nil:
                    manual
                    byHand
                default:
                    if draft != nil {
                        byHand
                        editor
                    }
                }
                everywhere
            }
            .formStyle(.grouped)
            .navigationTitle("Autopilot")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                if draft == nil {
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                } else {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            if model.setAutopilot(changes, in: repo) { dismiss() }
                        }
                        .disabled(changes.isEmpty || !problems.isEmpty)
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 560)
        // A Mac sheet otherwise opens with its first text field (Runner) focused and selected.
        .background(NoInitialFocus())
        #endif
    }

    // MARK: Pause

    /// Work by hand, or back to autopilot, written at once in its own commit.
    private var byHand: some View {
        Section {
            if let pause = saved?.pause {
                AutopilotPauseNote(pause: pause)
                Button("Back to autopilot", systemImage: "play.circle") { write(.resume) }
                    .disabled(!changes.isEmpty)
                    .byHandAccessibility(paused: true, locale: locale)
            } else {
                Button("Work by hand", systemImage: "hand.raised") { write(.byHand(on: ThisDevice.name, by: model.waitingName)) }
                    .disabled(!changes.isEmpty)
                    .byHandAccessibility(paused: false, locale: locale)
            }
        } header: {
            if saved?.paused == true { Text("Paused") } else { Text("Work by hand") }
        } footer: {
            if !changes.isEmpty {
                Text("Save or cancel your changes first.")
            } else if saved?.paused == true {
                Text("Back to autopilot lets sprints start here again. Why and when it was paused stay in BACKLOG.md as the record.")
            } else {
                Text("Pauses autopilot in this repo so no sprint starts while you work on it yourself.")
            }
        }
    }

    private func write(_ pause: AutopilotPause) {
        if model.setAutopilot(pause.changes, in: repo) { dismiss() }
    }

    /// The `autopilot` key of the shared settings: one switch for every repo.
    @ViewBuilder
    private var everywhere: some View {
        let global = model.globalAutopilot
        Section {
            switch global {
            case .valid(let g):
                Toggle("Pause autopilot everywhere", isOn: Binding(
                    get: { g.paused },
                    set: { on in Task { await model.setGlobalPause(on ? .everywhere(on: ThisDevice.name, by: model.waitingName) : .resume) } }))
                if let pause = g.pause { AutopilotPauseNote(pause: pause, everywhere: true) }
            default:
                Toggle("Pause autopilot everywhere", isOn: .constant(false)).disabled(true)
            }
        } header: {
            Text("All repos")
        } footer: {
            switch global {
            case .missing: Text("Autopilot is off everywhere: the shared settings have no autopilot settings.")
            case .invalid: Text("Autopilot is off everywhere: the autopilot settings in the shared settings are not valid.")
            case .valid: Text("Stops every sprint start in every repo, written to the shared settings. Sprints already running finish.")
            }
        }
    }

    // MARK: States

    private var manual: some View {
        Section {
            Label("Manual (no autopilot settings)", systemImage: "hand.raised")
                .font(.headline)
            Text("This backlog has no autopilot block, so no sprint starts here unless you start it.")
                .foregroundStyle(.secondary)
            Button("Set up autopilot") { draft = .defaults }
        } footer: {
            Text("Setting up writes an autopilot block with every field to the frontmatter of BACKLOG.md. Mode starts as Manual.")
        }
    }

    private func invalid(_ found: [AutopilotProblem]) -> some View {
        Group {
            Section {
                ForEach(found, id: \.self) { p in
                    Label(p.text(locale), systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                }
            } header: {
                Text("Not valid, so treated as manual")
            } footer: {
                Text("Fix the block in BACKLOG.md on GitHub. Tabletop shows it as written and does not change it.")
            }
            Section {
                Text(verbatim: model.session(repo)?.current.autopilotLines.joined(separator: "\n") ?? "")
                    .font(.system(.callout, design: .monospaced))
                    .textSelection(.enabled)
            } header: {
                Text("As written in BACKLOG.md")
            }
        }
    }

    // MARK: Editor

    @ViewBuilder
    private var editor: some View {
        if !problems.isEmpty {
            Section {
                ForEach(problems, id: \.self) { p in
                    Label(p.text(locale), systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red)
                }
            } header: {
                Text("Fix before saving")
            }
        }

        Section {
            Picker("Mode", selection: bind(\.mode)) {
                Text("Auto").tag(AutopilotMode.auto)
                Text("Manual").tag(AutopilotMode.manual)
            }
            .pickerStyle(.segmented)
            field("Runner", bind(\.runner)).asTypedInput()
        } header: {
            Text("Mode")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text("Auto lets the dispatcher on the runner start sprints here. Manual means only you do.")
                if !runnerChecked || model.globalAutopilot.roles == nil {
                    Text("The runner is not checked: the shared settings have no valid autopilot settings.")
                }
            }
        }

        Section {
            Picker("Trigger", selection: triggerKind) {
                Text("When Ready has an item").tag(TriggerKind.onReady)
                Text("Once a day").tag(TriggerKind.daily)
                Text("When Ready has enough items").tag(TriggerKind.minReady)
            }
            switch triggerKind.wrappedValue {
            case .daily:
                field("At (HH:MM)", triggerDetail).asTypedInput()
            case .minReady:
                Stepper(value: triggerCount, in: 1...99) {
                    LabeledContent("Ready items", value: triggerCount.wrappedValue.formatted(.number.locale(locale)))
                }
            case .onReady:
                EmptyView()
            }
            Stepper(value: bind(\.budgetSprintsPerDay), in: 0...24) {
                LabeledContent("Sprints per day", value: draft!.budgetSprintsPerDay.formatted(.number.locale(locale)))
            }
            field("Hours (HH:MM-HH:MM)", bind(\.budgetHours), above: true).asTypedInput()
        } header: {
            Text("When")
        } footer: {
            Text("Times are the runner's local time. Zero sprints per day blocks starts without pausing.")
        }

        Section {
            ForEach(draft!.checks.indices, id: \.self) { i in
                HStack {
                    field("Command", Binding(
                        get: { draft?.checks[safe: i] ?? "" },
                        set: { if draft?.checks.indices.contains(i) == true { draft?.checks[i] = $0 } }
                    ), above: true)
                    .shellInput()
                    Button(role: .destructive) { draft?.checks.remove(at: i) } label: {
                        Label("Remove", systemImage: "minus.circle")
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                }
            }
            Button("Add check", systemImage: "plus") { draft?.checks.append("") }
            Picker("Merge", selection: bind(\.merge)) {
                Text("When every check passes").tag(AutopilotMerge.checksPass)
                Text("Never, leave the branch").tag(AutopilotMerge.branchOnly)
            }
        } header: {
            Text("Checks")
        } footer: {
            Text("Shell commands run from the repo root. All must pass before a merge.")
        }

        Section {
            command("Deploy", \.deploy)
            command("Live version", \.liveVersion)
            command("Deploy check", \.deployCheck)
            command("Rollback", \.rollback)
        } header: {
            Text("Deploy")
        } footer: {
            Text("Empty means no deploy. With a deploy, Live version and Rollback are required.")
        }

        Section {
            field("Model", bind(\.model)).asTypedInput()
            Picker("Promotion", selection: bind(\.promote)) {
                Text("You confirm").tag(AutopilotPromote.steff)
                Text("Groom may promote").tag(AutopilotPromote.groom)
            }
        } header: {
            Text("Agents")
        } footer: {
            Text("Model default uses the runner's model. With You confirm, an item an agent moved to Ready waits for your confirmation.")
        }

        Section {
            Toggle("Paused", isOn: bind(\.paused))
            field("Reason", bind(\.pausedReason), above: true)
            field("Paused at", bind(\.pausedAt), above: true).asTypedInput()
            field("Paused by", bind(\.pausedBy)).asTypedInput()
        } header: {
            Text("Pause")
        }
    }

    private func command(_ title: LocalizedStringKey, _ path: WritableKeyPath<AutopilotSettings, String>) -> some View {
        field(title, bind(path), above: true)
            .shellInput()
    }

    /// The Mac form draws a field's title as its label; iPhone and iPad only as a placeholder, gone once the field is filled.
    /// There the label stands beside the field, or above it where the text can be long or the type is very large.
    @ViewBuilder
    private func field(_ title: LocalizedStringKey, _ text: Binding<String>, above: Bool = false) -> some View {
        #if os(iOS)
        // The empty prompt keeps the title from showing twice while the field is empty.
        let input = TextField(title, text: text, prompt: Text(verbatim: ""))
        if above || typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline).foregroundStyle(.secondary).accessibilityHidden(true)
                // A filled field does not speak its own title.
                input.accessibilityLabel(Text(title))
            }
        } else {
            LabeledContent(title) {
                input
                    .multilineTextAlignment(.trailing)
                    .frame(idealWidth: 100, maxWidth: .infinity)
            }
        }
        #else
        TextField(title, text: text)
        #endif
    }

    private func bind<V>(_ path: WritableKeyPath<AutopilotSettings, V>) -> Binding<V> {
        Binding(get: { (draft ?? .defaults)[keyPath: path] }, set: { draft?[keyPath: path] = $0 })
    }

    // MARK: Trigger

    private enum TriggerKind: Hashable { case onReady, daily, minReady }

    private var triggerKind: Binding<TriggerKind> {
        Binding(
            get: {
                let t = draft?.trigger ?? ""
                return t.hasPrefix("daily") ? .daily : t.hasPrefix("min-ready") ? .minReady : .onReady
            },
            set: { kind in
                switch kind {
                case .onReady: draft?.trigger = "on-ready"
                case .daily: draft?.trigger = "daily 06:00"
                case .minReady: draft?.trigger = "min-ready 2"
                }
            })
    }

    private var triggerDetail: Binding<String> {
        Binding(get: { String((draft?.trigger ?? "").dropFirst("daily ".count)) },
                set: { draft?.trigger = "daily \($0)" })
    }

    private var triggerCount: Binding<Int> {
        Binding(get: { Int((draft?.trigger ?? "").dropFirst("min-ready ".count)) ?? 1 },
                set: { draft?.trigger = "min-ready \($0)" })
    }
}

extension AutopilotProblem {
    /// The field as written in the file, and what is wrong with it, in the app's language.
    func text(_ l: Locale) -> String {
        switch kind {
        case .notAMapping: l.text("\(field): not a block of fields")
        case .notFlat: l.text("\(field): not written as one field per line")
        case .unknownField: l.text("\(field): not an autopilot field")
        case .duplicateField: l.text("\(field): set more than once")
        case .wrongType(let t):
            switch t {
            case .string: l.text("\(field): should be text")
            case .integer: l.text("\(field): should be a whole number")
            case .boolean: l.text("\(field): should be true or false")
            case .list: l.text("\(field): should be a list of commands")
            }
        case .notAllowed(let v): l.text("\(field): \(v) is not an allowed value")
        case .neededForDeploy: l.text("\(field): required when deploy is set")
        case .neededForChecksPass: l.text("\(field): required when merge is checks-pass")
        case .unknownRunner(let r): l.text("\(field): \(r) is not a role in the shared settings")
        }
    }
}

/// A pause as the file records it: why, who and when.
struct AutopilotPauseNote: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    let pause: AutopilotPauseRecord
    var everywhere = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(everywhere ? locale.text("Autopilot is paused everywhere") : locale.text("Autopilot is paused here"),
                  systemImage: "pause.circle.fill")
                .foregroundStyle(.orange)
                .font(.headline)
            if !pause.reason.isEmpty { Text(verbatim: reason) }
            Text(verbatim: who).font(.callout).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    /// The reasons the spec names, in the app's language; any other as written.
    private var reason: String {
        switch pause.reason {
        case "commits not made by autopilot": return locale.text("Commits not made by autopilot")
        case "deploy check failed, rolled back": return locale.text("Deploy check failed, rolled back")
        default:
            for device in ["Mac", "iPhone", "iPad"] {
                if pause.reason == "working by hand on \(device)" { return locale.text("Working by hand on \(device)") }
                if pause.reason == "paused everywhere from \(device)" { return locale.text("Paused everywhere from \(device)") }
            }
            return pause.reason
        }
    }

    private var who: String {
        let by = pause.by.isEmpty ? locale.text("unknown") : pause.isBy(model.waitingName) ? locale.text("you") : pause.by
        if let date = pause.date {
            let when = date.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(locale))
            return locale.text("By \(by), \(when)")
        }
        return pause.at.isEmpty ? locale.text("By \(by)") : locale.text("By \(by), \(pause.at)")
    }
}

#if os(macOS)
/// Takes the sheet's first focus itself, invisibly, so no field opens focused; Tab still reaches every field.
private struct NoInitialFocus: NSViewRepresentable {
    final class Sink: NSView {
        override var acceptsFirstResponder: Bool { true }
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            window.initialFirstResponder = self
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.window?.makeFirstResponder(self)
            }
        }
    }
    func makeNSView(context: Context) -> Sink { Sink() }
    func updateNSView(_ nsView: Sink, context: Context) {}
}
#endif

/// What a pause made here names as its device.
enum ThisDevice {
    static var name: String {
        #if os(macOS)
        "Mac"
        #else
        UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"
        #endif
    }
}

private extension View {
    /// A field that holds a shell command: what is typed is what gets run, so the keyboard changes nothing.
    func shellInput() -> some View {
        font(.system(.body, design: .monospaced))
            .autocorrectionDisabled()
        #if os(iOS)
            .textInputAutocapitalization(.never)
        #endif
    }
}

private extension View {
    /// A field that holds a name or a time, written to the file as typed, so the keyboard changes nothing.
    /// Only iPhone and iPad: the Mac field stays as it is.
    func asTypedInput() -> some View {
        #if os(iOS)
        autocorrectionDisabled().textInputAutocapitalization(.never)
        #else
        self
        #endif
    }
}

private extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}

extension View {
    /// What VoiceOver says for the Work by hand / Back to autopilot button: what it does, and whether
    /// this repo is paused. Both labels start with the visible text, so Voice Control still finds it.
    /// On iPhone a menu item drops its accessibility value, so in a menu the label says the state too.
    func byHandAccessibility(paused: Bool, inMenu: Bool = false, locale: Locale) -> some View {
        let label = paused ? locale.text("Back to autopilot, lets sprints start in this repo again")
                           : locale.text("Work by hand, pauses autopilot in this repo")
        let state = paused ? locale.text("Paused") : locale.text("Not paused")
        return accessibilityLabel(Text(verbatim: inMenu ? "\(label), \(state)" : label))
            .accessibilityValue(Text(verbatim: inMenu ? "" : state))
    }
}
