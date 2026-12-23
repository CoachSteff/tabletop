import SwiftUI

/// The three agent commands that fill a backlog (B-049): what each does, where it runs and one
/// example to copy. Shown as the walkthrough's last step and in Help; it needs no token.
struct AgentCommandsLesson: View {
    @Environment(\.locale) private var locale

    /// Official pages on adding skills to an agent app, checked on 2026-12-21.
    static let craftAgentsSkillsURL = URL(string: "https://thecraftagents.com/docs/skills/overview/")!
    static let claudeCodeSkillsURL = URL(string: "https://code.claude.com/docs/en/skills")!

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Three commands for your agent").font(.title2.bold())
            Text("Tabletop shows your backlog. The work itself happens in an agent app, such as Craft Agents or Claude Code, through three commands.")
            Label {
                Text("**Tabletop does not run these commands.** You type them in your agent app, the agent writes the result to BACKLOG.md in your repo, and Tabletop shows it.")
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "info.circle").foregroundStyle(.tint)
            }

            command(name: "/backlog",
                    does: "Captures work: each item goes into BACKLOG.md with the conditions that make it done. It also shows what is next and closes finished items. It keeps the list; it does not do the work.",
                    runs: "In any agent app that has the skill, opened on your project's folder.",
                    example: locale.text("/backlog Add a contact form to the website"))
            command(name: "/sprint",
                    does: "Runs one sprint: takes three to six ready items from BACKLOG.md, gives each to a worker session, checks the results against their conditions and closes them in the backlog.",
                    runs: "In Craft Agents only, because it starts a session for each item.",
                    example: "/sprint")
            command(name: "/sprint-lead",
                    does: "Leads a sprint from a short kickoff: the project, which items (or let it pick) and what may be released. It runs the sprint and reports back with evidence and questions.",
                    runs: "In Craft Agents, with a session per item, or in Claude Code, with helpers inside one session.",
                    example: "/sprint-lead\nProject: website\nScope: pick\nRelease: none")

            Text("How to type a command").font(.headline)
            Text("In Claude Code, type the command with its slash, as in the examples. In Craft Agents, you can also mention the skill with @, such as @backlog.")
                .fixedSize(horizontal: false, vertical: true)

            Text("Add the skills first").font(.headline)
            Text("Each command comes from a skill: a small folder of instructions your agent app reads. A command only works once its skill is added to the app. Tabletop does not add skills for you.")
                .fixedSize(horizontal: false, vertical: true)
            Link(destination: Self.craftAgentsSkillsURL) {
                Label("Skills in Craft Agents", systemImage: "arrow.up.forward.app")
            }
            Link(destination: Self.claudeCodeSkillsURL) {
                Label("Skills in Claude Code", systemImage: "arrow.up.forward.app")
            }
        }
    }

    private func command(name: String, does: LocalizedStringKey, runs: LocalizedStringKey, example: String) -> some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: name).font(.headline.monospaced())
                Text(does).fixedSize(horizontal: false, vertical: true)
                Label { Text(runs).fixedSize(horizontal: false, vertical: true) } icon: {
                    Image(systemName: "macwindow")
                }
                .foregroundStyle(.secondary)
                CopyableExample(text: example)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// One example, shown exactly as it is copied.
struct CopyableExample: View {
    let text: String
    @State private var copied = false

    var body: some View {
        HStack(alignment: .top) {
            Text(verbatim: text)
                .font(.callout.monospaced())
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                copy()
            } label: {
                Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(8)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 6))
    }

    private func copy() {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #else
        UIPasteboard.general.string = text
        #endif
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            copied = false
        }
    }
}

/// Help: the same lesson, from the Help menu and from Settings, with or without a token.
struct HelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            HelpContent()
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
        #if os(macOS)
        .frame(width: 540, height: 640)
        #endif
    }
}

struct HelpContent: View {
    @Environment(\.locale) private var locale

    var body: some View {
        ScrollView {
            AgentCommandsLesson()
                .frame(maxWidth: 520, alignment: .leading)
                .padding()
                .frame(maxWidth: .infinity)
        }
        .navigationTitle(locale.text("Help"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}
