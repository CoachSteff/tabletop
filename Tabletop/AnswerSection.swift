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

/// B-127, B-172: a typed answer or question once its item left Blocked, waits on someone else, closed or went into
/// a sprint. It stays readable until Steff clears it or saves the rest of the form without it.
struct UnsentSection: View {
    enum Typed { case question, answer }

    let typed: Typed
    let text: String
    let reason: UnsentReason
    /// What the item waits on now; the form above can still hold the question from before the refresh.
    var waitingOn: String?
    /// The sheet has a section for the other one too, and saving the rest leaves out both.
    let both: Bool
    let sending: Bool
    let clear: () -> Void
    let saveRest: () -> Void

    var body: some View {
        Section(typed == .question ? "Your question" : "Answer") {
            Text(text).textSelection(.enabled)
            Label(why, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
            if reason == .notForYou, let waitingOn, !waitingOn.isEmpty {
                Text("Waiting on: \(waitingOn)").textSelection(.enabled)
            }
            if reason.canSaveTheRest {
                Button(typed == .question ? "Clear question" : "Clear answer", role: .destructive, action: clear).disabled(sending)
                // With both, one button at the end of the second section.
                if !(both && typed == .question) {
                    Button(saveTitle, action: saveRest).disabled(sending)
                }
            }
        }
    }

    private var saveTitle: LocalizedStringKey {
        if both { return "Save the rest without the question and the answer" }
        return typed == .question ? "Save the rest without the question" : "Save the rest without the answer"
    }

    private var why: LocalizedStringKey {
        switch (typed, reason) {
        case (.answer, .leftBlocked): "This item is no longer Blocked, so your answer can no longer be sent."
        case (.answer, .notForYou): "The question no longer waits on you, so your answer can no longer be sent."
        case (.answer, .closed): "This item is closed, so your answer can no longer be sent."
        case (.answer, .inSprint): "This item is in a sprint now, so your answer can no longer be sent."
        case (.question, .leftBlocked), (.question, .notForYou): "This item is no longer Blocked, so your question can no longer be saved."
        case (.question, .closed): "This item is closed, so your question can no longer be saved."
        case (.question, .inSprint): "This item is in a sprint now, so your question can no longer be saved."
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
