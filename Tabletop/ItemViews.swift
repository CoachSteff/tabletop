import SwiftUI
import TabletopKit

struct ItemDetailView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    let repo: RepoRef
    let itemID: String

    /// Block, Done or Drop, asked on top of this sheet so the draft stays.
    @State private var prompt: ItemPrompt?
    /// An item this one depends on, opened on top of this sheet so the draft stays.
    @State private var linked: LinkedItem?
    /// Filled from the item before the first draw, so the priority control never starts on a default.
    @State private var edit: ItemEdit
    /// Send answer is saving; Apply waits, so the same answer never goes out twice.
    @State private var sending = false
    /// Why an edit or action was refused, shown by this sheet.
    @State private var refusal: AppText?

    init(repo: RepoRef, item: BacklogItem) {
        self.repo = repo
        itemID = item.id
        _edit = State(initialValue: ItemEdit(item))
    }

    private var doc: BacklogDocument? { model.session(repo)?.current }
    private var item: BacklogItem? { doc?.item(itemID) }
    private var kind: SectionKind? { doc?.sectionKind(of: itemID) }
    private var writesNewFormat: Bool { model.session(repo)?.format.writesNewFormat ?? false }
    /// In Doing with a sprint line: the sprint lead owns it, so the detail is read-only.
    private var locked: Bool { doc?.isLocked(itemID) ?? false }

    var body: some View {
        NavigationStack {
            Form {
                if let item, let kind {
                    let closed = kind.isClosed || locked
                    let newFormat = writesNewFormat && !closed
                    Section {
                        LabeledContent("Status", value: kind.rawValue)
                        if locked {
                            Label("In a sprint: the sprint lead closes it", systemImage: "lock.fill")
                                .foregroundStyle(.blue)
                        }
                        if let age = item.checkAge(in: kind, today: AppModel.today) {
                            Label(age.detailText(locale), systemImage: age.isStale ? "clock.badge.exclamationmark" : "clock")
                                .foregroundStyle(age.isStale ? .orange : .secondary)
                        }
                        TextField("Title", text: $edit.title, axis: .vertical).disabled(closed)
                        Picker("Priority", selection: $edit.priority) {
                            ForEach(Priority.allCases, id: \.self) { Text($0.rawValue).tag(Optional($0)) }
                        }
                        .pickerStyle(.segmented)
                        .disabled(closed)
                    } header: {
                        Text(item.id)
                    }
                    Section {
                        #if os(macOS)
                        // The Mac Form puts a title in a left column; hide it so the text gets the full width.
                        TextField("Done when", text: $edit.doneWhen, prompt: Text("A command that passes, a thing you can see, a count that matches"), axis: .vertical)
                            .labelsHidden()
                            // Grows with the text, so a long criterion reads in full without scrolling inside the field.
                            .lineLimit(2...)
                            .disabled(closed)
                        #else
                        TextField("A command that passes, a thing you can see, a count that matches", text: $edit.doneWhen, axis: .vertical)
                            .lineLimit(2...6)
                            .disabled(closed)
                        #endif
                    } header: {
                        Text("Done when")
                    } footer: {
                        if (newFormat ? edit.acceptance.filled : item.checklist(.acceptance)).isEmpty {
                            Text("Required for Ready and Doing. \"Looks good\" is not a criterion.")
                        } else {
                            Text("This may stay empty: the acceptance criteria count too.")
                        }
                    }
                    if newFormat {
                        ChecklistEditor(kind: .acceptance, draft: $edit.acceptance)
                        ChecklistEditor(kind: .done, draft: $edit.definitionOfDone)
                    } else {
                        ForEach(ChecklistKind.allCases, id: \.self) { ChecklistSection(kind: $0, lines: item.checklist($0)) }
                    }
                    Section("Notes") {
                        TextField("Notes", text: $edit.notes, axis: .vertical).lineLimit(1...6).disabled(closed)
                    }
                    if kind == .blocked {
                        Section("Waiting on") {
                            TextField("One plain question", text: $edit.waitingOn, axis: .vertical).disabled(closed)
                        }
                    }
                    let unsentQuestion = edit.unsentQuestion(for: item, in: kind, locked: locked)
                    let unsentAnswer = edit.unsentAnswer(for: item, in: kind, locked: locked, name: model.waitingName)
                    // Made here, so that the button leaves out what the sections above it name.
                    let rest = edit.withoutUnsent(for: item, in: kind, locked: locked, name: model.waitingName)
                    if let unsentQuestion {
                        UnsentSection(typed: .question, text: edit.waitingOn, reason: unsentQuestion, both: unsentAnswer != nil, sending: sending) {
                            edit.clearQuestion()
                        } saveRest: {
                            if apply(rest) { dismiss() }
                        }
                    }
                    if kind == .blocked, !closed, WaitingOnMe.question(in: item.field("Waiting on") ?? "", for: model.waitingName) != nil {
                        AnswerSection(text: $edit.answer, sending: sending, send: sendAnswer)
                    } else if let unsentAnswer {
                        UnsentSection(typed: .answer, text: edit.answer, reason: unsentAnswer, waitingOn: item.field("Waiting on"),
                                      both: unsentQuestion != nil, sending: sending) {
                            edit.answer = ""
                        } saveRest: {
                            if apply(rest) { dismiss() }
                        }
                    }
                    if let doc {
                        DependsOnSection(doc: doc, itemID: itemID, ids: newFormat ? $edit.dependsOn : .constant(item.dependsOn),
                                         editable: newFormat) { linked = LinkedItem(id: $0) }
                    }
                    if let answered = item.answered(in: kind) {
                        Section {
                            LabeledContent("Waiting on") {
                                Text(answered.question).textSelection(.enabled).multilineTextAlignment(.trailing)
                            }
                            LabeledContent("Answer") {
                                Text(answered.answer).textSelection(.enabled).multilineTextAlignment(.trailing)
                            }
                        }
                    } else if let question = item.unanswered(in: kind) {
                        // VoiceOver reads the question with its label, as it does for the answered pair above.
                        Section {
                            Text(question).textSelection(.enabled)
                                #if os(iOS)
                                .accessibilityLabel("\(locale.text("Waiting on")), \(question)" as String)
                                #endif
                        } header: {
                            Text("Waiting on")
                                #if os(iOS)
                                .accessibilityHidden(true)
                                #else
                                .accessibilityRemoveTraits(.isHeader)
                                #endif
                        }
                    }
                    let other = item.record(in: kind)
                    if !other.isEmpty {
                        Section("Record") {
                            ForEach(Array(other.enumerated()), id: \.offset) { _, f in
                                LabeledContent(f.key) {
                                    Text(f.value).textSelection(.enabled).multilineTextAlignment(.trailing)
                                }
                            }
                        }
                    }
                    if item.sprint != nil, !locked {
                        Section {
                            Text("This item is in a sprint. The sprint skill owns its sprint line.")
                                .font(.callout).foregroundStyle(.secondary)
                        }
                    }
                    if !closed {
                        Section {
                            Menu("Actions") {
                                ItemActions(repo: repo, item: item, kind: kind, prompt: $prompt, move: move) { refusal = model.takeMessage() }
                            }
                            .disabled(sending)
                        }
                    }
                } else {
                    Text("This item is no longer in the backlog.")
                    if edit.typedQuestion(on: nil) != nil {
                        Section("Your question") { Text(edit.waitingOn).textSelection(.enabled) }
                    }
                    if !edit.answer.isEmpty {
                        Section("Answer") { Text(edit.answer).textSelection(.enabled) }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(item?.title ?? itemID)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if !locked {
                        Button("Apply") { if apply(edit) { dismiss() } }
                            .disabled(sending || kind?.isClosed ?? true)
                    }
                }
            }
            .refusalAlert($refusal)
            .sheet(item: $prompt) { p in
                PromptView(repo: repo, prompt: p, draft: edit) { dismiss() }.appLanguage()
            }
            .sheet(item: $linked) { l in
                ItemDetailView(repo: repo, item: doc?.item(l.id) ?? BacklogItem(id: l.id, title: "", priority: nil)).appLanguage()
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 520)
        #endif
    }

    /// Apply, saved right away. Edits made before this sheet are saved first, so they keep their own commit.
    private func sendAnswer() {
        sending = true
        Task {
            if await !model.saveEarlierEdits(repo) {
                refusal = model.takeMessage()
            } else if apply(edit) {
                dismiss()
                await model.save(repo)
            }
            sending = false
        }
    }

    /// Turn the form into edits, a typed answer included. All or nothing, so a refused answer leaves
    /// the sheet open with nothing half applied.
    private func apply(_ edit: ItemEdit) -> Bool {
        guard let item, let kind else { return false }
        do {
            if model.perform(try edit.ops(for: item, in: kind, date: AppModel.today, name: model.waitingName), in: repo) { return true }
            refusal = model.takeMessage()
        } catch {
            refusal = .error(error)
        }
        return false
    }

    /// Move to, with the form's draft: both or neither. The sheet stays open, so its form then starts
    /// again from the saved item and Apply sends nothing twice.
    private func move(to target: SectionKind) {
        guard let session = model.session(repo) else { return }
        do {
            if model.perform(try session.current.ops(.move(to: target), on: itemID, draft: edit, date: AppModel.today, name: model.waitingName, format: session.format), in: repo) {
                if let item { edit = ItemEdit(item) }
            } else {
                refusal = model.takeMessage()
            }
        } catch {
            refusal = .error(error)
        }
    }
}

private struct LinkedItem: Identifiable { let id: String }

private extension AppModel {
    /// Moves the message to the sheet that asks for it, so the main window does not show it too.
    func takeMessage() -> AppText? {
        defer { message = nil }
        return message
    }
}

private extension View {
    /// Why an edit was refused, on top of its own sheet. The main window's alert would sit behind the sheet
    /// on the Mac and close it on iPhone (B-084, B-093).
    func refusalAlert(_ refusal: Binding<AppText?>) -> some View { modifier(RefusalAlert(refusal: refusal)) }
}

private struct RefusalAlert: ViewModifier {
    @Environment(\.locale) private var locale
    @Binding var refusal: AppText?

    func body(content: Content) -> some View {
        content.alert("Tabletop", isPresented: Binding(get: { refusal != nil }, set: { if !$0 { refusal = nil } })) {
            Button("OK", role: .cancel) { refusal = nil }
        } message: {
            Text(refusal?(locale) ?? "")
        }
    }
}

extension CheckAge {
    /// For the row's stale icon, read by VoiceOver.
    func staleLabel(_ l: Locale) -> String {
        guard let days else { return l.text("Never checked") }
        return l.text("Not checked for \(days) days")
    }

    func detailText(_ l: Locale) -> String {
        switch days {
        case nil: l.text("Never checked")
        case 0: l.text("Last checked today")
        case 1: l.text("Last checked yesterday")
        case let d?: l.text("Last checked \(d) days ago")
        }
    }
}

struct AddItemView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let repo: RepoRef

    @State private var title = ""
    @State private var priority: Priority = .p2
    @State private var doneWhen = ""
    @State private var notes = ""
    @State private var refusal: AppText?
    @FocusState private var titleFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Start with a verb", text: $title, axis: .vertical)
                        .focused($titleFocused)
                    Picker("Priority", selection: $priority) {
                        ForEach(Priority.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Title")
                }
                Section {
                    TextField("Optional", text: $doneWhen, axis: .vertical).lineLimit(2...6)
                } header: {
                    Text("Done when")
                } footer: {
                    Text(doneWhen.trimmingCharacters(in: .whitespaces).isEmpty
                         ? "Without it, the item goes to Open."
                         : "With it, the item goes to Ready.")
                }
                Section("Notes") {
                    TextField("Optional", text: $notes, axis: .vertical).lineLimit(1...6)
                }
            }
            .formStyle(.grouped)
            .navigationTitle((model.session(repo)?.nextID).map { Text(verbatim: $0) } ?? Text("New item"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        guard let id = model.session(repo)?.nextID else { return }
                        let op = BacklogOp.add(id: id, title: title, priority: priority, doneWhen: doneWhen,
                                               notes: notes, source: OwnerName.source(model.waitingName), date: AppModel.today)
                        if model.perform(op, in: repo) { dismiss() } else { refusal = model.takeMessage() }
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { titleFocused = true }
            .refusalAlert($refusal)
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 400)
        #endif
    }
}

/// Asks the one thing a rule needs before Blocked, Done or Dropped.
struct PromptView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let repo: RepoRef
    let prompt: ItemPrompt
    /// The item sheet's unsaved form, saved together with the action. Nil when there is no sheet.
    var draft: ItemEdit?
    /// Called once the action is through, for the sheet underneath to close too.
    var finished: () -> Void = {}

    @State private var text = ""
    @State private var commit = ""
    @State private var refusal: AppText?
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            Form {
                switch prompt {
                case .block(let id, _):
                    Section {
                        TextField("What are you waiting on?", text: $text, axis: .vertical).focused($focused).lineLimit(2...5)
                    } header: { Text("Block \(id)") } footer: { Text("One plain, answerable question.") }
                case .done(let id):
                    if let doneWhen = draft?.doneWhen ?? model.session(repo)?.current.item(id)?.doneWhen, !doneWhen.isEmpty {
                        Section("Done when") { Text(doneWhen).textSelection(.enabled) }
                    }
                    let item = model.session(repo)?.current.item(id)
                    ChecklistSection(kind: .acceptance, lines: draft?.acceptance.filled ?? item?.checklist(.acceptance) ?? [])
                    ChecklistSection(kind: .done, lines: draft?.definitionOfDone.filled ?? item?.checklist(.done) ?? [])
                    Section {
                        TextField("What you checked, per criterion", text: $text, axis: .vertical).focused($focused).lineLimit(2...6)
                        TextField("Commit (optional)", text: $commit)
                    } header: { Text("Evidence for \(id)") } footer: { Text("Only close it when every criterion passed.") }
                case .drop(let id):
                    Section {
                        TextField("Why is it no longer wanted?", text: $text, axis: .vertical).focused($focused).lineLimit(2...4)
                    } header: { Text("Drop \(id)") } footer: { Text("The item stays in the file under Dropped; its ID is never reused.") }
                }
            }
            .formStyle(.grouped)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(confirmTitle) { if run() { dismiss(); finished() } }
                        .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { focused = true }
            .refusalAlert($refusal)
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 300)
        #endif
    }

    private var confirmTitle: LocalizedStringKey {
        switch prompt {
        case .block: "Block"
        case .done: "Close as done"
        case .drop: "Drop"
        }
    }

    private func run() -> Bool {
        guard let session = model.session(repo) else { return false }
        let (id, transition): (String, ItemTransition) = switch prompt {
        case .block(let id, let index): (id, .block(question: text, index: index))
        case .done(let id): (id, .done(evidence: text, commit: commit))
        case .drop(let id): (id, .drop(reason: text))
        }
        do {
            if model.perform(try session.current.ops(transition, on: id, draft: draft, date: AppModel.today, name: model.waitingName, format: session.format), in: repo) { return true }
            refusal = model.takeMessage()
        } catch {
            refusal = .error(error)
        }
        return false
    }
}

struct ConflictView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    let pending: PendingConflict
    @State private var keepTheirs: Set<String> = []

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Someone else changed these items on GitHub while you were editing them. Your other changes are merged automatically.")
                        .font(.callout)
                }
                ForEach(pending.items, id: \.self) { id in
                    Section(pending.remote.item(id).map { "\(id) \($0.title)" } ?? locale.text("\(id) (removed on GitHub)")) {
                        Picker("Keep", selection: Binding(
                            get: { keepTheirs.contains(id) },
                            set: { if $0 { keepTheirs.insert(id) } else { keepTheirs.remove(id) } }
                        )) {
                            Text("My version").tag(false)
                            Text("GitHub's version").tag(true)
                        }
                        .pickerStyle(.segmented)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Newer version on GitHub")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Later") { model.conflict = nil; dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Merge and save") {
                        Task { await model.resolveConflict(pending, keepTheirs: keepTheirs) }
                        dismiss()
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 360)
        #endif
    }
}
