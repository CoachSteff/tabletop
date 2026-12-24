import SwiftUI
import TabletopKit

/// B-035: the answer field for a question parked for the user. Sending it records the answer and
/// puts the item back at the top of Ready. The text lives in the item's form, so Apply sends it too
/// (B-071) and Send answer takes the form's other edits along (B-079).
struct AnswerSection: View {
    @Binding var text: String
    let sending: Bool
    let send: () -> Void

    private var empty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        Section {
            TextField("Your answer", text: $text, axis: .vertical).lineLimit(2...6)
            Button("Send answer", action: send)
                .disabled(empty || sending)
        } header: {
            Text("Answer")
        } footer: {
            Text("Saved together with your other changes here, and the item goes back to Ready.")
        }
    }
}

/// B-127: the typed answer once its question left Blocked, waits on someone else, closed or went into a sprint.
/// It stays readable until Steff clears it or saves the rest of the form without it.
struct UnsentAnswerSection: View {
    let text: String
    let reason: UnsentAnswer
    /// What the item waits on now; the form above can still hold the question from before the refresh.
    let waitingOn: String?
    let sending: Bool
    let clear: () -> Void
    let saveRest: () -> Void

    var body: some View {
        Section("Answer") {
            Text(text).textSelection(.enabled)
            Label(why, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
            if reason == .notForYou, let waitingOn, !waitingOn.isEmpty {
                Text("Waiting on: \(waitingOn)").textSelection(.enabled)
            }
            if reason.canSaveTheRest {
                Button("Clear answer", role: .destructive, action: clear).disabled(sending)
                Button("Save the rest without the answer", action: saveRest).disabled(sending)
            }
        }
    }

    private var why: LocalizedStringKey {
        switch reason {
        case .leftBlocked: "This item is no longer Blocked, so your answer can no longer be sent."
        case .notForYou: "The question no longer waits on you, so your answer can no longer be sent."
        case .closed: "This item is closed, so your answer can no longer be sent."
        case .inSprint: "This item is in a sprint now, so your answer can no longer be sent."
        }
    }
}

/// B-175: a question that got its answer, or that answer, as a paragraph under its label, like an unanswered
/// question. VoiceOver reads the label with the text and not as a heading.
struct AnsweredSection: View {
    @Environment(\.locale) private var locale
    let title: String.LocalizationValue
    let text: String

    var body: some View {
        Section {
            Text(text).textSelection(.enabled)
                #if os(iOS)
                .accessibilityLabel("\(locale.text(title)), \(text)" as String)
                #endif
        } header: {
            Text(locale.text(title))
                .accessibilityRemoveTraits(.isHeader)
                #if os(iOS)
                .accessibilityHidden(true)
                #endif
        }
    }
}
