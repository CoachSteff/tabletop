import SwiftUI
import TabletopKit

@main
struct TabletopApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppLanguage.storageKey, store: .app) private var language = AppLanguage.system

    #if os(macOS) && DEBUG
    init() {
        // AppKit and SwiftUI save window and sidebar sizes in the real preferences, whatever `UserDefaults.app`
        // is, so in a demo run they save nothing (B-115).
        guard UserDefaults.isDemoRun else { return }
        let noFrameName: @convention(block) (NSWindow, NSString) -> Bool = { _, _ in false }
        // SwiftUI also saves the frame itself, when the window becomes key or closes.
        let noFrameSave: @convention(block) (NSWindow, NSString) -> Void = { _, _ in }
        let noSplitName: @convention(block) (NSSplitView, NSString?) -> Void = { _, _ in }
        method_setImplementation(class_getInstanceMethod(NSWindow.self, #selector(NSWindow.setFrameAutosaveName(_:)))!,
                                 imp_implementationWithBlock(noFrameName))
        method_setImplementation(class_getInstanceMethod(NSWindow.self, NSSelectorFromString("saveFrameUsingName:"))!,
                                 imp_implementationWithBlock(noFrameSave))
        method_setImplementation(class_getInstanceMethod(NSSplitView.self, #selector(setter: NSSplitView.autosaveName))!,
                                 imp_implementationWithBlock(noSplitName))
    }
    #endif

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(model)
                .task {
                    await model.start()
                    #if os(macOS)
                    NeedsYouNotifications.shared.attach(model)
                    #endif
                }
                #if os(macOS)
                // A Mac window stays "active" while another app is in front, so listen to the app itself.
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    Task { await model.refresh() }
                }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                    Task { await model.saveAll() }
                }
                #else
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { Task { await model.refresh() } }
                    if phase == .background { saveBeforeSuspending() }
                }
                #if DEBUG
                // -demoLandscape turns an iPad to landscape, since the simulator cannot be rotated from the shell.
                .task {
                    guard ProcessInfo.processInfo.arguments.contains("-demoLandscape") else { return }
                    try? await Task.sleep(for: .seconds(1))
                    let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
                    scene?.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight)) { print("demoLandscape: \($0)") }
                }
                #endif
                #endif
        }
        .commands {
            RepoListCommands()
            AddReposCommands(model: model)
            FindInBacklogCommands()
            BoardLayoutCommands()
            CommandGroup(replacing: .help) {
                Button(language.locale.text("Tabletop Help")) { model.showHelp = true }
            }
            #if os(iOS)
            // The Mac gets ⌘, from its Settings scene below; iPad opens the same sheet the gear opens.
            CommandGroup(replacing: .appSettings) {
                Button(language.locale.text("Settings…")) { model.showSettings = true }
                    .keyboardShortcut(",", modifiers: .command)
            }
            #endif
        }
        #if os(macOS)
        Settings {
            SettingsView()
                .environment(model)
        }
        .defaultSize(width: 760, height: 620)
        .windowResizability(.contentMinSize)
        #endif
    }

    #if os(iOS)
    /// iOS suspends the app soon after it leaves the screen; ask for the time a save needs.
    private func saveBeforeSuspending() {
        let task = UIApplication.shared.beginBackgroundTask(withName: "Save backlog")
        Task {
            await model.saveAll()
            UIApplication.shared.endBackgroundTask(task)
        }
    }
    #endif
}

/// ⌃⌘S shows or hides the repo list, as a menu command so it is listed in the Mac menu bar
/// and the iPad's menu and shortcut overlay. It flips the same `columns` the sidebar button flips.
struct RepoListCommands: Commands {
    @FocusedBinding(\.repoListColumns) private var columns
    /// Menus sit outside the window's views, so they read the language choice themselves.
    @AppStorage(AppLanguage.storageKey, store: .app) private var language = AppLanguage.system

    var body: some Commands {
        CommandGroup(replacing: .sidebar) {
            Button(columns == .detailOnly ? language.locale.text("Show Repo List") : language.locale.text("Hide Repo List")) {
                columns = columns == .detailOnly ? .all : .detailOnly
            }
            .keyboardShortcut("s", modifiers: [.control, .command])
            .disabled(columns == nil)
        }
    }
}

/// ⇧⌘N opens "Add repos", as the + above the repo list does.
struct AddReposCommands: Commands {
    let model: AppModel
    @AppStorage(AppLanguage.storageKey, store: .app) private var language = AppLanguage.system

    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button(language.locale.text("Add Repos…")) { model.showAddRepos = true }
                .keyboardShortcut("n", modifiers: [.command, .shift])
                .disabled(model.offersSetup)
        }
    }
}

/// ⌘F puts the cursor in the open backlog's search field, on the Mac and an iPad with a keyboard.
struct FindInBacklogCommands: Commands {
    @FocusedValue(\.findInBacklog) private var find
    @AppStorage(AppLanguage.storageKey, store: .app) private var language = AppLanguage.system

    var body: some Commands {
        CommandGroup(after: .textEditing) {
            Button(language.locale.text("Find in Backlog")) { find?.focus() }
                .keyboardShortcut("f", modifiers: .command)
                .disabled(find == nil)
        }
    }
}

struct FindInBacklog { let focus: () -> Void }

extension FocusedValues {
    @Entry var repoListColumns: Binding<NavigationSplitViewVisibility>?
    @Entry var findInBacklog: FindInBacklog?
    @Entry var boardLayout: Binding<BoardLayout>?
}
