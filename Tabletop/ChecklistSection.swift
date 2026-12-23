import SwiftUI
import TabletopKit

extension ChecklistKind {
    var title: LocalizedStringKey {
        switch self {
        case .acceptance: "Acceptance criteria"
        case .done: "Definition of Done"
        }
    }
}

/// A checklist to read (B-121). Symbols, not checkboxes: there is nothing to tick.
struct ChecklistSection: View {
    let kind: ChecklistKind
    let lines: [ChecklistLine]

    var body: some View {
        if !lines.isEmpty {
            Section(kind.title) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: line.checked ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(line.checked ? AnyShapeStyle(.green) : AnyShapeStyle(.secondary))
                        Text(verbatim: line.text)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(checklistLabel(line.text, line.checked))
                    .accessibilityAddTraits(.isStaticText)
                }
            }
        }
    }
}

/// A checklist to tick and change, only where the new BACKLOG.md format may be written. It belongs to the item's
/// form: Apply saves it.
struct ChecklistEditor: View {
    let kind: ChecklistKind
    @Binding var draft: ChecklistDraft
    @FocusState private var focused: Int?

    var body: some View {
        Section(kind.title) {
            ForEach(draft.lines) { line in
                // Not on the baseline: an empty field on iPhone reports one that is a line too high.
                HStack(alignment: .top, spacing: 12) {
                    Button { change(line.id) { $0.checked.toggle() } } label: {
                        Image(systemName: line.checked ? "checkmark.square.fill" : "square").imageScale(.large)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(checklistLabel(line.text, line.checked))
                    TextField("One thing to check", text: text(of: line), prompt: Text("One thing to check"), axis: .vertical)
                        .labelsHidden()
                        .focused($focused, equals: line.id)
                    Button { draft.lines.removeAll { $0.id == line.id } } label: {
                        Image(systemName: "minus.circle").foregroundStyle(.red)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Remove \(line.text)")
                }
            }
            Button { focused = draft.add() } label: { Label("Add a line", systemImage: "plus") }
        }
    }

    /// By id: a field that is still on its way out must not write to the line that took its place.
    private func text(of line: ChecklistDraft.Line) -> Binding<String> {
        Binding(get: { draft.lines.first { $0.id == line.id }?.text ?? "" }, set: { new in change(line.id) { $0.text = new } })
    }

    private func change(_ id: Int, _ edit: (inout ChecklistDraft.Line) -> Void) {
        guard let i = draft.lines.firstIndex(where: { $0.id == id }) else { return }
        edit(&draft.lines[i])
    }
}

private func checklistLabel(_ text: String, _ checked: Bool) -> Text {
    checked ? Text("Checked: \(text)") : Text("Not checked: \(text)")
}
