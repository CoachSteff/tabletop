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
