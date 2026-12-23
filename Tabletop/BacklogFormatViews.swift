import SwiftUI
import TabletopKit

/// BACKLOG.md is there but is no backlog Tabletop knows (B-068). Looking and trying again write nothing;
/// only the confirmed "Keep the text" does.
struct UnreadableBacklogView: View {
    @Environment(AppModel.self) private var model
    let repo: RepoRef
    @State private var confirming = false

    var body: some View {
        ContentUnavailableView {
            Label("Tabletop can't read this backlog", systemImage: "doc.badge.ellipsis")
        } description: {
            Text("\(repo.fullName) has a BACKLOG.md, but its text doesn't have the layout of a backlog. Tabletop has left it as it is.")
        } actions: {
            // Stacked: side by side, as the Mac puts them, the Dutch and French labels run out of the window.
            VStack(spacing: 14) {
                Button("Try again") { Task { await model.loadBacklog(repo) } }
                    .buttonStyle(.borderedProminent)
                OpenOnServiceLink(repo: repo, path: BacklogLoader.path)
                Button("Keep the text and add sections…") { confirming = true }
            }
        }
        .disabled(model.saving.contains(repo))
        #if DEBUG
        // With -demo, -demoConfirm opens the question, for screenshots without tapping.
        // It waits for the push on iPhone to end, which would swallow the alert.
        .task {
            guard ProcessInfo.processInfo.arguments.contains("-demoConfirm") else { return }
            try? await Task.sleep(for: .seconds(1))
            if !Task.isCancelled { confirming = true }
        }
        #endif
        .alert("Keep the text and add sections?", isPresented: $confirming) {
            Button("Add sections") { Task { await model.keepText(repo) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Tabletop will change BACKLOG.md in \(repo.fullName). All the text that is there now stays, line by line. Above it comes a short header with the project name and today's date. Below it come six empty sections: Doing, Ready, Open, Blocked, Done and Dropped.")
        }
    }
}

/// BACKLOG.md has a `format_version` this app does not know (B-120): its text as it is, to read and to copy.
/// Nothing here writes.
struct NewerBacklogView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    let repo: RepoRef
    let text: String

    var body: some View {
        if typeSize.isAccessibilitySize {
            // At these sizes the explanation can fill the screen: it scrolls away, and the file gets a screen of its own.
            ScrollView {
                explanation
                Divider()
                file.containerRelativeFrame(.vertical)
            }
        } else {
            VStack(spacing: 0) {
                explanation
                Divider()
                file
            }
        }
    }

    private var file: some View { ReadOnlyText(text: text).ignoresSafeArea(edges: .bottom) }

    private var explanation: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Made for a newer version of Tabletop", systemImage: "doc.badge.ellipsis")
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("You can read this backlog here, but not change it. Update Tabletop to edit it.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) { actions }
                VStack(alignment: .leading, spacing: 10) { actions }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    @ViewBuilder
    private var actions: some View {
        Button("Try again") { Task { await model.loadBacklog(repo) } }
            .buttonStyle(.bordered)
        OpenOnServiceLink(repo: repo, path: BacklogLoader.path)
    }
}

/// A whole file, scrolling and selectable. The system's text view: a SwiftUI Text of thousands of lines is slow to lay out.
private struct ReadOnlyText {
    let text: String
}

#if os(macOS)
extension ReadOnlyText: NSViewRepresentable {
    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        guard let view = scroll.documentView as? NSTextView else { return scroll }
        view.isEditable = false
        view.isSelectable = true
        view.drawsBackground = false
        scroll.drawsBackground = false
        view.font = .monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        view.textColor = .labelColor
        view.textContainerInset = NSSize(width: 15, height: 12)
        view.setAccessibilityLabel("BACKLOG.md")
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let view = scroll.documentView as? NSTextView, view.string != text else { return }
        view.string = text
    }
}
#else
extension ReadOnlyText: UIViewRepresentable {
    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.isEditable = false
        view.isSelectable = true
        view.backgroundColor = .clear
        view.font = UIFontMetrics(forTextStyle: .callout).scaledFont(for: .monospacedSystemFont(ofSize: 14, weight: .regular))
        view.adjustsFontForContentSizeCategory = true
        view.textColor = .label
        view.textContainerInset = UIEdgeInsets(top: 12, left: 15, bottom: 12, right: 15)
        view.accessibilityLabel = "BACKLOG.md"
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        if view.text != text { view.text = text }
    }
}
#endif

/// In a repo with both formats: says that the other one is there, and switches between the two.
struct FormatBar: View {
    let directory: String
    @Binding var showingOther: Bool

    var body: some View {
        HStack(spacing: 12) {
            (showingOther ? Text("This repo also has a BACKLOG.md.")
                          : Text("This repo also has tasks in the Backlog.md format by MrLesk, in \u{201C}\(directory)\u{201D}."))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button { showingOther.toggle() } label: { showingOther ? Text("Back to BACKLOG.md") : Text("View") }
                .buttonStyle(.bordered)
                .fixedSize()
        }
        .font(.callout)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(.bar)
    }
}

/// Keeps a repo's board while a sheet on it is open, so nothing typed in the sheet is lost when a refresh finds
/// that BACKLOG.md can no longer be read, and a task sheet stays open when one finds a new BACKLOG.md.
private struct BoardKeeper: ViewModifier {
    @Environment(AppModel.self) private var model
    @State private var id = UUID()
    let repo: RepoRef?

    func body(content: Content) -> some View {
        content
            .onAppear { model.keepBoard(of: repo, for: id) }
            .onChange(of: repo) { _, repo in model.keepBoard(of: repo, for: id) }
            .onDisappear { model.keepBoard(of: nil, for: id) }
    }
}

extension View {
    /// `repo` is the repo whose sheet is open, nil when none is.
    func keepsBoard(of repo: RepoRef?) -> some View { modifier(BoardKeeper(repo: repo)) }
}

/// The way to a file or folder on the website of the service the repo is on.
struct OpenOnServiceLink: View {
    let repo: RepoRef
    let path: String
    var isDirectory = false

    var body: some View {
        if let url = repo.webURL(path: path, isDirectory: isDirectory) {
            Link("Open on \(repo.connection.service)", destination: url)
        }
    }
}
