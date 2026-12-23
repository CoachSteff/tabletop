import SwiftUI
import TabletopKit

/// Above a board whose BACKLOG.md is no longer in the repo (B-136): what is on screen, and the ways on.
/// Only the confirmed "Put it back" writes. `below` is what else belongs above the board; when the two take
/// more than `maxHeight` they scroll, so large text leaves room for the board and every button can be reached.
struct MissingFileNote<Below: View>: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    let repo: RepoRef
    /// How many edits only this copy has.
    let unsaved: Int
    let maxHeight: Double
    @ViewBuilder let below: Below

    private enum Question: Identifiable {
        case putBack, close
        var id: Self { self }
    }

    @State private var question: Question?
    @State private var checking = false
    /// When "Check again" last found nothing.
    @State private var stillGone: Date?
    @State private var height = 0.0

    var body: some View {
        Group {
            if maxHeight > 0, height > maxHeight {
                ScrollView { content }
                    .scrollIndicatorsFlash(onAppear: true)
                    .frame(height: maxHeight)
            } else {
                content
            }
        }
        .background(.bar)
        .alert(question == .close ? Text("Close this copy?") : Text("Put BACKLOG.md back?"),
               isPresented: Binding(get: { question != nil }, set: { if !$0 { question = nil } }), presenting: question) { asked in
            switch asked {
            case .putBack: Button("Put it back") { Task { await model.putBack(repo) } }
            case .close: Button("Close and lose edits", role: .destructive) { close() }
            }
            Button("Cancel", role: .cancel) {}
        } message: { asked in
            switch asked {
            case .putBack where unsaved == 0:
                Text("Tabletop will write this board to \(repo.fullName) as a new BACKLOG.md. If the file is there again by then, nothing is written over it.")
            case .putBack:
                Text("Tabletop will write this board to \(repo.fullName) as a new BACKLOG.md, with your \(unsaved) unsaved edits. If the file is there again by then, nothing is written over it.")
            case .close: Text("Your \(unsaved) unsaved edits will be lost. This cannot be undone.")
            }
        }
        #if DEBUG
        // With -demo, -demoConfirm opens the question, for screenshots without tapping.
        .task {
            guard ProcessInfo.processInfo.arguments.contains("-demoConfirm") else { return }
            try? await Task.sleep(for: .seconds(1))
            if !Task.isCancelled { question = .putBack }
        }
        #endif
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            note
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
            below
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: Double.self) { $0.size.height } action: { height = $0 }
    }

    private var note: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Label { Text("BACKLOG.md is no longer in this repo") } icon: {
                    Image(systemName: "questionmark.folder.fill").foregroundStyle(.orange).accessibilityHidden(true)
                }
                .font(.headline)
                Group {
                    if unsaved == 0 { Text("This is the copy from before.") }
                    else { Text("This is the copy from before, with \(unsaved) unsaved edits. They stay here until you close the app.") }
                }
                .font(.callout)
                if let stillGone {
                    Text("Checked at \(stillGone.formatted(.dateTime.hour().minute().locale(locale))): still not there.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            // Side by side when they fit, below each other for long labels, narrow screens or large text.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { checkButton; putBackButton; closeButton }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) { checkButton; putBackButton }
                    closeButton
                }
                VStack(alignment: .leading, spacing: 8) { checkButton; putBackButton; closeButton }
            }
            .buttonStyle(.bordered)
            .disabled(checking || model.saving.contains(repo))
        }
    }

    private var checkButton: some View {
        Button("Check again") {
            checking = true
            Task {
                if await model.checkAgain(repo) == false {
                    stillGone = Date()
                    AccessibilityNotification.Announcement(locale.text("BACKLOG.md is no longer in this repo")).post()
                }
                checking = false
            }
        }
    }

    private var putBackButton: some View { Button("Put it back…") { question = .putBack } }

    /// The dots say that a question comes first.
    private var closeButton: some View {
        Button(unsaved == 0 ? "Close this copy" : "Close this copy…") { if unsaved == 0 { close() } else { question = .close } }
    }

    private func close() { Task { await model.letCopyGo(repo) } }
}
