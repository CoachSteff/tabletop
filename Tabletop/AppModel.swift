import Foundation
import Observation
import TabletopKit

extension UserDefaults {
    /// Where the app keeps its settings. A Debug demo run gets a suite of its own, so it never changes the real ones (B-072).
    static let app: UserDefaults = {
        #if DEBUG
        if isDemoRun, let demo = UserDefaults(suiteName: "be.csworkx.tabletop.demo") { return demo }
        #endif
        return .standard
    }()

    #if DEBUG
    static let isDemoRun = !Set(["-demo", "-demoStart", "-demoSample", "-demoSetup"]).isDisjoint(with: ProcessInfo.processInfo.arguments)
    #endif
}

/// What the app knows about one followed repo.
enum BacklogState {
    case loading
    /// Checked: no BACKLOG.md and no board in the other format. Only then does the app offer Create.
    case missing
    /// A readable BACKLOG.md, also when `AppModel.upstreamBoards` has a board in the other format for this repo.
    case loaded(EditSession)
    /// Could not be read, or could not tell which format is there.
    case failed(AppText)
    /// BACKLOG.md exists but Tabletop cannot edit it: no structure it knows (B-068), or a newer format (B-120).
    case unreadable(UnreadableBacklog)
    /// No BACKLOG.md, but a Backlog.md (MrLesk) board, which Tabletop leaves unchanged (B-098).
    case upstream(UpstreamBoard)
}

/// A save that ran into newer changes on GitHub for items Steff also edited.
struct PendingConflict: Identifiable {
    let id = UUID()
    let repo: RepoRef
    let remote: BacklogDocument
    let remoteSHA: String
    let items: [String]
}

@MainActor
@Observable
final class AppModel {
    var hasToken = Keychain.credentials.credential(for: .gitHub) != nil
    /// "Your name" in Settings (B-146). `waitingName` is what the lists look for.
    var ownerName = AppModel.startingName() {
        didSet {
            UserDefaults.app.set(ownerName, forKey: OwnerName.storageKey)
            #if os(macOS)
            NeedsYouNotifications.shared.nameChanged(from: oldValue, to: ownerName)
            #endif
        }
    }
    /// Services added in Settings besides github.com (B-054), as ids: their tokens stay in the Keychain.
    var connections = ConnectionList(ids: UserDefaults.app.stringArray(forKey: "connections") ?? []) {
        didSet { if !demo { UserDefaults.app.set(connections.ids, forKey: "connections") } }
    }
    /// How each board is shown (B-163). The sample's choices last as long as the sample does.
    var boardLayouts = AppModel.savedLayouts() {
        didSet { if !sample { UserDefaults.app.set(boardLayouts.stored, forKey: BoardLayouts.storageKey) } }
    }
    var startScreen: StartScreen { StartScreen(hasGitHubToken: hasToken, connections: connections) }
    /// The repo list offers the ways to connect. Sample repos are there to look around, so they hide it;
    /// repos still followed after the last connection was removed do not.
    var offersSetup: Bool { startScreen == .setup && (followed.isEmpty || !(sample || demo)) }
    var settingsRepo: RepoRef? = UserDefaults.app.string(forKey: "settingsRepo").flatMap(RepoRef.init(id:))
    /// Also kept on this device, so the list survives without a settings repo.
    var followed: [RepoRef] = (UserDefaults.app.stringArray(forKey: "followed") ?? []).compactMap(RepoRef.init(id:)) {
        didSet { if !sample, !demo { UserDefaults.app.set(followed.map(\.id), forKey: "followed") } }
    }
    /// Sample backlogs to look around without a GitHub token, also what App Review sees (B-044).
    /// Edits stay in memory: nothing is written to GitHub or to the followed list on this device.
    private(set) var sample = false
    var available: [RepoRef] = []
    /// Services that could not list their repos the last time, and why. "Add repos" shows it under the service.
    private(set) var listErrors: [Connection: AppText] = [:]
    /// Followed since the app opened: these show in the sidebar even when repos without a backlog are hidden.
    private(set) var justFollowed: Set<RepoRef> = []
    var backlogs: [RepoRef: BacklogState] = [:]
    /// Loaded backlogs that could not be read again, so "Waiting on me" does not speak for an old copy (B-104).
    private(set) var rechecks = Rechecks<AppText>()
    /// Boards in the other format, in repos that have a BACKLOG.md as well.
    private(set) var upstreamBoards: [RepoRef: UpstreamBoard] = [:]
    /// Which board each view with an open sheet keeps, so a refresh never takes the sheet and its typed text away.
    @ObservationIgnored private var boardsKept: [UUID: RepoRef] = [:]
    /// What a refresh found for a board that is kept: shown once its sheets are closed.
    @ObservationIgnored private var heldBack: [RepoRef: LoadedBacklog] = [:]
    /// What was read of boards in the other format that were opened, kept while the app is open (B-099).
    @ObservationIgnored private var upstreamTasks: [RepoRef: UpstreamTaskStore] = [:]
    var selection: RepoRef?
    /// The sidebar's "Waiting on me" entry is open instead of a repo.
    var showWaiting = false
    /// The sidebar's "Autopilot" entry is open (B-034).
    var showAutopilot = false
    /// An item a notification asked to open; the backlog showing its repo opens it (B-036).
    var openItem: ItemTarget?
    var message: AppText?
    var conflict: PendingConflict?
    var saving: Set<RepoRef> = []
    /// Why the last save of a repo failed, until a save succeeds. The backlog shows it with Retry.
    var saveErrors: [RepoRef: AppText] = [:]
    /// Applied edits save by themselves once a repo has been quiet for `AutoSave.quiet` seconds.
    private var autoSave: [RepoRef: AutoSave] = [:]
    private var saveTimers: [RepoRef: Task<Void, Never>] = [:]
    /// A save was asked for while one was running, so it goes again when that one ends.
    private var saveAgain: Set<RepoRef> = []
    /// How the settings repo stands, for Settings. While a follow or unfollow is not saved there it says so,
    /// instead of "In sync" or after why the file could not be read.
    var settingsStatus: AppText? {
        get {
            guard let unsavedNote, !sample, !demo,
                  SharedSettings.isUnsaved(followed.map(\.id), since: followedBase) else { return settingsReport }
            let name = unsavedNote.repo.fullName, report = unsavedNote.replaces ? nil : settingsReport
            let unsaved = AppText { $0.text("Changes to your followed repos are not saved to \(name) yet.") }
            return AppText { l in [report?(l), unsaved(l)].compactMap { $0 }.joined(separator: " ") }
        }
        set { settingsReport = newValue; unsavedNote = nil }
    }
    private var settingsReport: AppText?
    /// Set while the report does not itself say that changes are unsaved.
    private var unsavedNote: (repo: RepoRef, replaces: Bool)?
    /// GitHub turned the token down, so screens offer a way to Settings.
    var tokenRejected = false
    var showSettings = false
    /// The step-by-step GitHub setup (B-048). Offered on the first screen, never forced on a connected user.
    var showSetup = false
    /// "Use another service" on the first screen: Add a connection without going through Settings (B-060).
    var showAddConnection = false
    /// "Add repos", from the sidebar's + and the File menu (B-066).
    var showAddRepos = false
    /// Help: the agent commands lesson (B-049), from the Help menu and Settings.
    var showHelp = false
    private var settingsSHA: String?
    /// The file as last read, so a write keeps its other keys.
    private var sharedSettings = SharedSettings()
    /// Set when the file could not be parsed: nothing is written over it until it reads cleanly.
    private var settingsBlock: SharedSettingsError?
    /// The followed list as last read from or written to GitHub: the base of the three-way merge
    /// on a conflict, so an unfollow made here is not undone by another device's write.
    private var followedBase: [String] = UserDefaults.app.stringArray(forKey: "followedBase") ?? [] {
        didSet { UserDefaults.app.set(followedBase, forKey: "followedBase") }
    }
    /// The settings repo the last save of the followed list failed for, until one succeeds: a missing file is
    /// then created by the next refresh.
    private var followedFailed: String? = UserDefaults.app.string(forKey: "followedFailed") {
        didSet { UserDefaults.app.set(followedFailed, forKey: "followedFailed") }
    }
    /// Which settings reads are still current: one that a save overtook is dropped.
    private var settingsSaves = SettingsSaves()
    private(set) var demo = false
    #if DEBUG
    /// The in-memory service of `-demoFormat`; it stands in for every repo.
    private var demoProvider: DemoProvider?
    /// -demo never sends a write; only `-demoFormat` takes one, in memory.
    private var refusesWrites: Bool { demo && demoProvider == nil }
    /// The new BACKLOG.md format is written in -demo only, which reaches no real repo (B-120).
    private var format: BacklogFormat { BacklogFormat(writesNewFormat: demo && ProcessInfo.processInfo.arguments.contains("-demo")) }
    #else
    private var refusesWrites: Bool { demo }
    private var format: BacklogFormat { BacklogFormat() }
    #endif
    /// One write of the followed list at a time, so quick taps on Follow do not run into each other;
    /// a change made meanwhile is written when that one ends.
    private var writingFollowed = false
    private var writeFollowedAgain = false
    /// Launch already loads everything, so the first refresh can wait.
    private var lastRefresh = Date()

    /// Every connection with its own credential: github.com and the ones added in Settings.
    private var registry: ProviderRegistry { ProviderRegistry(credentials: Keychain.credentials, list: connections) }

    /// The services repos can be picked from: github.com first, then the added ones.
    var connected: [Connection] { (hasToken ? [.gitHub] : []) + connections.connections }

    /// The adapter for a connection, with that connection's own credential and no other.
    private func provider(for connection: Connection) throws -> any RepositoryProvider {
        let provider = try registry.provider(for: connection)
        #if DEBUG
        // A demo run can be walked on to real repos with a pasted token: it reads them and writes nothing (B-116).
        if UserDefaults.isDemoRun { return ReadOnlyProvider(base: provider) }
        #endif
        return provider
    }

    private func provider(for repo: RepoRef) throws -> any RepositoryProvider {
        #if DEBUG
        if let demoProvider { return demoProvider }
        #endif
        return try provider(for: repo.connection)
    }

    /// Saved on the first launch that has the setting, before anything is followed or connected,
    /// so a fresh install is never taken for an older one later.
    private static func startingName() -> String {
        let defaults = UserDefaults.app
        let saved = defaults.string(forKey: OwnerName.storageKey)
        #if os(macOS)
        let onMac = true, account = NSFullUserName()
        #else
        let onMac = false, account = ""
        #endif
        let name = OwnerName.starting(
            saved: saved,
            onMac: onMac,
            hasRepos: !(defaults.stringArray(forKey: "followed") ?? []).isEmpty,
            hasToken: Keychain.credentials.credential(for: .gitHub) != nil
                || !(defaults.stringArray(forKey: "connections") ?? []).isEmpty,
            accountName: account)
        if saved == nil { defaults.set(name, forKey: OwnerName.storageKey) }
        return name
    }

    private static func savedLayouts() -> BoardLayouts {
        BoardLayouts(stored: UserDefaults.app.dictionary(forKey: BoardLayouts.storageKey), offered: BoardLayout.offered)
    }

    static var today: String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    /// Every error becomes text here, so a rejected token always reads the same and opens the way to Settings.
    func describe(_ error: Error, on connection: Connection = .gitHub) -> AppText {
        if connection.provider == .github, (error as? RepoError) == .unauthorized { tokenRejected = true }
        return .error(error, on: connection)
    }

    // MARK: Setup

    func start() async {
        #if DEBUG
        // -demoSetup <step> opens the GitHub walkthrough at that step, with sample repos to pick from (SetupView.forLaunch).
        if ProcessInfo.processInfo.arguments.contains("-demoSetup") {
            available = SetupView.demoRepos
            showSetup = true
        }
        // -demoHelp opens Help, also together with -demoSample or -demo.
        if ProcessInfo.processInfo.arguments.contains("-demoHelp") { showHelp = true }
        // -demoSample opens the sample mode as if its button was tapped; add -demoEdit to watch an edit save locally.
        if ProcessInfo.processInfo.arguments.contains("-demoSample") {
            startSample()
            if ProcessInfo.processInfo.arguments.contains("-demoEdit"), let repo = selection {
                perform(.setPriority(id: "B-006", priority: .p1), in: repo)
            }
            return
        }
        // -demoStart setup|codeberg|codebergNew shows the app without a GitHub token: nothing connected, Codeberg
        // with followed repos, or Codeberg just added. Add -demoAddConnection to open that sheet, -demoSettings for Settings.
        // Connect accepts any token there and sends nothing, so the way to "Add repos" can be walked.
        if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-demoStart"), i + 1 < ProcessInfo.processInfo.arguments.count {
            demo = true
            hasToken = false
            loadDemoStart(ProcessInfo.processInfo.arguments[i + 1])
            if ProcessInfo.processInfo.arguments.contains("-demoAddConnection") { showAddConnection = true }
            if ProcessInfo.processInfo.arguments.contains("-demoSettings") { showSettings = true }
            if ProcessInfo.processInfo.arguments.contains("-demoAddRepos") { showAddRepos = true }
            return
        }
        // Launch with -demo to see the backlog screens without GitHub. Saving then fails on purpose.
        if ProcessInfo.processInfo.arguments.contains("-demo") {
            demo = true
            let repo = loadDemoBacklogs()
            // -demoFormat unreadable|newer|upstream|workspace|large|both|inconclusive|neither|changed|outgrown|gone|deleted|returned|cutoff|hidden opens a repo that holds that,
            // through the real loader, from memory. "large" is a board of 294 tasks; -demoOpen TASK-14 opens a task on such a
            // board. "changed" is readable at first and unreadable by the time an edit is saved; combine it with -demoEdit.
            // "newer" has a format_version this app does not know, "outgrown" gets one by the time an edit is saved.
            // "gone" loses its BACKLOG.md, and a refresh noticed; "deleted" lost it unnoticed, so a save finds out. "returned"
            // is "gone" with a changed file back right after, "cutoff" is "gone" without a connection from then on (B-136).
            // "hidden" loses the whole repo, as for a token without access (B-181).
            // -demoConfirm opens the question before the text is kept, -demoOther shows the other format of "both".
            if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-demoFormat"), i + 1 < ProcessInfo.processInfo.arguments.count {
                let kind = ProcessInfo.processInfo.arguments[i + 1]
                demoProvider = DemoProvider(kind)
                await loadBacklog(repo)
                // As a refresh does it, before the edit of -demoEdit.
                if ["gone", "returned", "cutoff", "hidden"].contains(kind) { await refreshBacklog(repo) }
            }
            // -demoList starts on the repo list instead of a backlog, which matters on iPhone.
            if !ProcessInfo.processInfo.arguments.contains("-demoList") { selection = repo }
            // -demoWaiting starts on the "Waiting on me" list.
            if ProcessInfo.processInfo.arguments.contains("-demoWaiting") { selection = nil; showWaiting = true }
            // -demoFail <repo names, with commas> makes the first load of those repos fail; Try again then brings their demo backlog.
            if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-demoFail"), i + 1 < ProcessInfo.processInfo.arguments.count {
                let names = ProcessInfo.processInfo.arguments[i + 1].split(separator: ",").map(String.init)
                for repo in followed where names.contains(repo.name) {
                    demoRetry[repo] = backlogs[repo]
                    backlogs[repo] = .failed(describe(RepoError.rateLimited))
                }
            }
            // -demoAutopilotOverview starts on the Autopilot view.
            if ProcessInfo.processInfo.arguments.contains("-demoAutopilotOverview") { selection = nil; showAutopilot = true }
            // -demoAutopilot <repo name> opens that repo's autopilot settings (BacklogList opens the sheet).
            if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-demoAutopilot"), i + 1 < ProcessInfo.processInfo.arguments.count,
               let named = followed.first(where: { $0.name == ProcessInfo.processInfo.arguments[i + 1] }) { selection = named }
            // -demoAddRepos opens "Add repos", with repos on every kind of service.
            if ProcessInfo.processInfo.arguments.contains("-demoAddRepos") { showAddRepos = true }
            // -demoSettings opens Settings over the backlog.
            if ProcessInfo.processInfo.arguments.contains("-demoSettings") { showSettings = true }
            // -demoEdit applies one change as if tapped, to watch it save by itself (and fail).
            if ProcessInfo.processInfo.arguments.contains("-demoEdit") {
                perform(.setPriority(id: "B-006", priority: .p1), in: repo)
            }
            // -demoLockMerge edits B-006, then merges a GitHub version where a sprint picked it up.
            if ProcessInfo.processInfo.arguments.contains("-demoLockMerge"), let base = session(repo)?.base {
                perform(.setPriority(id: "B-006", priority: .p1), in: repo)
                perform(.editTitle(id: "B-007", title: "Look into offline mode, first pass"), in: repo)
                if let moved = try? base.applying(.move(id: "B-006", to: .doing, index: nil, date: Self.today)) {
                    let remote = BacklogDocument(parsing: moved.text.replacingOccurrences(
                        of: "- Started: \(Self.today)", with: "- Started: \(Self.today)\n- Sprint: 261206-demo · attempt: 1"))
                    resolve(repo: repo, remote: remote, sha: "demo", keepTheirs: [])
                }
            }
            return
        }
        #endif
        guard startScreen == .repos else { return }
        await loadAvailableRepos()
        // The spec's default settings repo. Whether it is private is checked before each write.
        if settingsRepo == nil, let own = SharedSettings.defaultRepo(among: available) {
            settingsRepo = own
            UserDefaults.app.set(own.id, forKey: "settingsRepo")
        }
        // Loaded here and not by loadSharedSettings, which stops early without a settings repo or when it cannot be read.
        await loadSharedSettings(loadingNew: false)
        loadBacklogs(followed.filter { backlogs[$0] == nil })
    }

    #if DEBUG
    private func loadDemoStart(_ state: String) {
        let repos = Self.demoRepos(on: .codeberg)
        connections = ConnectionList(ids: state == "setup" ? [] : ["forgejo:codeberg.org"])
        available = state == "setup" ? [] : repos
        followed = state == "codeberg" ? repos : []
        backlogs[repos[0]] = .loaded(EditSession(base: BacklogDocument(parsing: Self.demoBacklog), sha: nil))
        backlogs[repos[1]] = .loaded(EditSession(base: BacklogDocument(parsing: Self.demoSiteBacklog), sha: nil))
        backlogs[repos[2]] = .missing
    }

    private static func demoRepos(on connection: Connection) -> [RepoRef] {
        ["tabletop-demo", "website", "notes"].map { RepoRef(connection: connection, namespace: ["demo"], name: $0) }
    }
    #endif

    /// The demo backlogs, shared by -demo and the sample mode. Returns the first repo.
    private func loadDemoBacklogs() -> RepoRef {
        let repo = RepoRef(owner: "demo", name: "tabletop-demo")
        let site = RepoRef(owner: "demo", name: "website")
        let notes = RepoRef(owner: "demo-org", name: "notes")
        let handbook = RepoRef(owner: "demo-org", name: "handbook")
        followed = [repo, site, notes, handbook]
        backlogs[handbook] = .loaded(EditSession(base: BacklogDocument(parsing: Self.demoHandbookBacklog), sha: nil, format: format))
        backlogs[repo] = .loaded(EditSession(base: BacklogDocument(parsing: Self.demoBacklog), sha: nil, format: format))
        backlogs[site] = .loaded(EditSession(base: BacklogDocument(parsing: Self.demoSiteBacklog), sha: nil, format: format))
        backlogs[notes] = .missing
        // Not followed, so "Add repos" and the search have something to offer.
        let more = ["demo/recipes", "demo-org/newsletter"].compactMap(RepoRef.init(id:))
        available = (followed + more).sorted()
        for repo in more { backlogs[repo] = .missing }
        // Only -demo gets sample shared settings: the sample mode's would be written to the real settings repo after it.
        guard demo else { return repo }
        sharedSettings = try! SharedSettings(json: Self.demoSettings)
        #if DEBUG
        hasToken = true
        connections = ConnectionList(ids: ["forgejo:codeberg.org", "gitlab:gitlab.com", "forgejo:git.example.org"])
        let elsewhere = connections.connections.flatMap(Self.demoRepos)
        available += elsewhere
        for repo in elsewhere { backlogs[repo] = .missing }
        // -demoPause commits|deploy|hand|everywhere shows a pause as the dispatcher, Steff or the global switch wrote it.
        if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-demoPause"), i + 1 < ProcessInfo.processInfo.arguments.count {
            let kind = ProcessInfo.processInfo.arguments[i + 1]
            if kind == "everywhere" {
                try? sharedSettings.setGlobalPause(.pause(reason: "paused everywhere from Mac", at: "2026-12-21T08:15:00+01:00", by: "steff"))
            } else {
                backlogs[repo] = .loaded(EditSession(base: BacklogDocument(parsing: Self.demoPaused(kind)), sha: nil, format: format))
            }
        }
        // -demoFlow cycle|none|large opens a backlog whose items depend on each other in a circle, not at all, or 120
        // of them at length. Add -boardLayouts '{"demo/tabletop-demo"=flow;}' to start in Flow.
        if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-demoFlow"), i + 1 < ProcessInfo.processInfo.arguments.count {
            backlogs[repo] = .loaded(EditSession(base: BacklogDocument(parsing: Self.demoFlow(ProcessInfo.processInfo.arguments[i + 1])), sha: nil, format: format))
        }
        #endif
        return repo
    }

    func startSample() {
        sample = true
        selection = loadDemoBacklogs()
    }

    /// Back to this device's own list, as if the sample was never opened.
    func leaveSample() {
        guard sample else { return }
        saveTimers.values.forEach { $0.cancel() }
        saveTimers = [:]
        autoSave = [:]
        saveErrors = [:]
        backlogs = [:]
        upstreamBoards = [:]
        selection = nil
        showWaiting = false
        showAutopilot = false
        sample = false
        boardLayouts = Self.savedLayouts()
        available = []
        justFollowed = []
        followed = (UserDefaults.app.stringArray(forKey: "followed") ?? []).compactMap(RepoRef.init(id:))
    }

    func setToken(_ token: String) async {
        leaveSample()
        Keychain.credentials.setCredential(token, for: .gitHub)
        hasToken = Keychain.credentials.credential(for: .gitHub) != nil
        tokenRejected = false
        await start()
    }

    /// A token pasted in Settings is a new connection when no GitHub repo is followed yet, not a renewed token.
    var offersFirstGitHubRepos: Bool { hasToken && !tokenRejected && !followed.contains { $0.connection == .gitHub } }

    /// Keeps a token that `GitHubClient.checkToken()` found valid, then loads as a launch does.
    func connect(token: String, repos: [RepoRef]) async {
        await setToken(token)
        if available.isEmpty { available = repos }
    }

    /// Follow the repo the user picked in the setup and show its backlog behind the last step.
    func openFirst(_ repo: RepoRef) async {
        selection = repo
        await setFollowed(repo, true)
    }

    func setSettingsRepo(_ repo: RepoRef?) async {
        settingsRepo = repo
        UserDefaults.app.set(repo?.id, forKey: "settingsRepo")
        settingsSHA = nil
        await loadSharedSettings()
    }

    /// Repos from every connection with a credential. A connection that fails keeps the repos it had.
    /// "Add repos" shows failures in its list, so it asks for no alert.
    func loadAvailableRepos(alert: Bool = true) async {
        guard !demo, !sample else { return }
        let (repos, failures) = await registry.availableRepos()
        let failed = Set(failures.map(\.connection))
        available = (repos + available.filter { failed.contains($0.connection) }).sorted()
        listErrors = Dictionary(failures.map { ($0.connection, describe($0.error, on: $0.connection)) }, uniquingKeysWith: { a, _ in a })
        if alert, let failure = failures.first { message = listErrors[failure.connection] }
    }

    /// Keeps a connection that `checkToken()` accepted, with its token in the Keychain, and lists its repos.
    func addConnection(_ connection: Connection, token: String) async {
        #if DEBUG
        // A demo run keeps no token and asks no service for its repos.
        if demo {
            connections = ConnectionList(ids: connections.ids + [connection.id])
            let repos = Self.demoRepos(on: connection)
            available = Set(available).union(repos).sorted()
            for repo in repos where backlogs[repo] == nil { backlogs[repo] = .missing }
            return
        }
        #endif
        leaveSample()
        let first = startScreen == .setup
        connections.add(connection, credential: token, in: Keychain.credentials)
        // The first connection of all loads as a launch does.
        if first { await start() } else { await loadAvailableRepos(alert: false) }
    }

    /// Forgets a connection and its own token; repos followed on it stay followed until unfollowed.
    func removeConnection(_ connection: Connection) {
        connections.remove(connection, in: Keychain.credentials)
        available.removeAll { $0.connection == connection }
        listErrors[connection] = nil
        // Nothing connected any more: back to the first screen.
        if startScreen == .setup, !sample {
            selection = nil
            showWaiting = false
            showAutopilot = false
        }
    }

    /// Reads the followed-repos list from the settings repo on GitHub, then loads backlogs
    /// not loaded yet, unless the caller (refresh) loads them itself.
    func loadSharedSettings(loadingNew: Bool = true) async {
        guard let settingsRepo else {
            settingsStatus = AppText { $0.text("Your list is kept on this device only. Pick a settings repo to share it with your other devices.") }
            return
        }
        // The list as last synced when the read starts: a follow or unfollow not saved by then, or made
        // while the file is on its way, keeps that choice.
        let base = followedBase, mark = settingsSaves.mark(settingsRepo)
        do {
            let file = try await provider(for: settingsRepo).readFile(settingsRepo, path: SharedSettings.path)
            guard settingsSaves.isCurrent(mark, of: settingsRepo) else { return }
            if let file {
                let settings = try SharedSettings(json: file.text)
                sharedSettings = settings
                settingsBlock = nil
                settingsSHA = file.revision
                followedBase = settings.repos
                followed = SharedSettings.refreshed(followed.map(\.id), since: base, on: settings.repos).compactMap(RepoRef.init(id:))
                settingsStatus = AppText { $0.text("In sync with \(settingsRepo.fullName).") }
                unsavedNote = (settingsRepo, replaces: true)
            } else {
                sharedSettings = SharedSettings()
                settingsBlock = nil
                settingsSHA = nil
                followedBase = []
                settingsStatus = AppText { $0.text("No settings file yet in \(settingsRepo.fullName); it is created when you follow a repo.") }
                unsavedNote = (settingsRepo, replaces: false)
            }
            if loadingNew { loadBacklogs(followed.filter { backlogs[$0] == nil }) }
            // A change that could not be saved goes out on the file just read, once; a save under way carries it.
            if !writingFollowed, SharedSettings.savesAgain(followed.map(\.id), on: settingsSHA == nil ? nil : sharedSettings,
                                                           saveFailed: followedFailed == settingsRepo.id) {
                await writeSharedSettings()
            }
        } catch {
            guard settingsSaves.isCurrent(mark, of: settingsRepo) else { return }
            settingsBlock = error as? SharedSettingsError
            let reason = describe(error, on: settingsRepo.connection)
            settingsStatus = AppText { $0.text("Could not read settings: \(reason($0))") }
            unsavedNote = (settingsRepo, replaces: false)
            if settingsBlock != nil { message = reason }
        }
    }

    func setFollowed(_ repo: RepoRef, _ on: Bool) async {
        await setFollowed([repo], on)
    }

    /// Follow or unfollow several repos at once, written to the settings repo in one commit.
    func setFollowed(_ repos: [RepoRef], _ on: Bool) async {
        if on {
            let new = repos.filter { !followed.contains($0) }
            guard !new.isEmpty else { return }
            followed = (followed + new).sorted()
            justFollowed.formUnion(new)
            loadBacklogs(new)
        } else {
            let gone = Set(repos)
            guard followed.contains(where: gone.contains) else { return }
            // Only followed repos are saved when the app goes away, so edits still waiting are saved now.
            for repo in gone where session(repo)?.hasChanges == true { Task { await save(repo) } }
            justFollowed.subtract(gone)
            followed.removeAll(where: gone.contains)
            if let selection, gone.contains(selection) { self.selection = nil }
        }
        await writeSharedSettings()
    }

    private func writeSharedSettings() async {
        guard !writingFollowed else { writeFollowedAgain = true; return }
        writingFollowed = true
        repeat {
            writeFollowedAgain = false
            await writeFollowed()
        } while writeFollowedAgain
        writingFollowed = false
    }

    private func writeFollowed() async {
        // -demo holds sample shared settings, never written over the real file.
        guard !sample, !demo, let settingsRepo else { return }
        if let settingsBlock {
            followedFailed = settingsRepo.id
            message = describe(settingsBlock)
            return
        }
        let base = followedBase, mine = followed.map(\.id)
        var settings = sharedSettings
        settings.repos = mine
        do {
            // Another device may have changed the list: theirs is merged with what changed here since the
            // last sync, so follows and unfollows on both sides survive.
            let saved = try await settings.write(to: settingsRepo, with: provider(for: settingsRepo), revision: settingsSHA,
                                                 message: "tabletop: update followed repos") {
                SharedSettings.following(mine, since: base, on: $0)
            }
            adopt(saved.settings, revision: saved.revision, from: settingsRepo, since: mine)
        } catch let stopped as SettingsWriteStopped {
            followedFailed = settingsRepo.id
            let reason = blockSettings(stopped.reason, on: settingsRepo)
            settingsStatus = AppText { $0.text("Saving your list has stopped: \(reason($0)) Your list is kept on this device.") }
        } catch {
            followedFailed = settingsRepo.id
            let reason = describe(error, on: settingsRepo.connection)
            settingsStatus = AppText { $0.text("Could not save settings: \(reason($0))") }
        }
    }

    /// Takes over the settings file as just written. When another device's repos came in with it, the list here
    /// follows; a repo followed or unfollowed here after `since` keeps that choice.
    private func adopt(_ saved: SharedSettings, revision: String, from repo: RepoRef, since: [String]) {
        sharedSettings = saved
        settingsSHA = revision
        followedBase = saved.repos
        followedFailed = nil
        settingsSaves.finished(repo)
        if saved.repos != since {
            followed = SharedSettings.merge(base: since, mine: followed.map(\.id), theirs: saved.repos).compactMap(RepoRef.init(id:))
            loadBacklogs(followed.filter { backlogs[$0] == nil })
        }
        settingsStatus = AppText { $0.text("In sync with \(repo.fullName).") }
        unsavedNote = (repo, replaces: true)
    }

    /// Why the settings file could not be used. One that does not parse is also shown, and blocks writing until it reads cleanly.
    private func blockSettings(_ error: any Error, on repo: RepoRef) -> AppText {
        let reason = describe(error, on: repo.connection)
        if let block = error as? SharedSettingsError {
            settingsBlock = block
            message = reason
        }
        return reason
    }

    // MARK: Backlogs

    /// Loads in the background, at most six at a time: firing a request per followed repo
    /// at once trips GitHub's secondary rate limit. A repo opened meanwhile loads right away.
    private func loadBacklogs(_ repos: [RepoRef]) {
        Task {
            await loads.forEach(repos) { @MainActor repo in
                if self.backlogs[repo] == nil { await self.loadBacklog(repo) }
            }
        }
    }

    static let maxLoads = 6
    private let loads = SharedLimit(maxLoads)

    /// Loads these repos again, as if they had not started yet. A loaded backlog keeps its board and its edits meanwhile.
    func retryBacklogs(_ repos: [RepoRef]) {
        let loaded = repos.filter { session($0) != nil }
        for repo in repos {
            if loaded.contains(repo) { rechecks.started(repo) } else {
                backlogs[repo] = nil
                latestLoad[repo] = nil // A quiet load still on its way is older than this.
            }
        }
        loadBacklogs(repos)
        Task { await loads.forEach(loaded) { @MainActor repo in await self.refreshBacklog(repo) } }
    }

    #if DEBUG
    private var demoRetry: [RepoRef: BacklogState] = [:]
    #endif

    /// The load of each repo that started last. The answer of an earlier one is dropped.
    private var latestLoad: [RepoRef: UUID] = [:]

    /// A board that is open keeps its copy when the file turns out to be gone, unless the user let that go (B-136).
    /// Quietly, a repo that could not be loaded keeps its warning until the answer is in, and when the load is cancelled (B-169).
    func loadBacklog(_ repo: RepoRef, keepingCopy: Bool = true, quietly: Bool = false) async {
        guard !sample else { return }
        #if DEBUG
        if let state = demoRetry.removeValue(forKey: repo) {
            backlogs[repo] = .loading
            try? await Task.sleep(for: .seconds(1))
            backlogs[repo] = state
            return
        }
        #endif
        if case .loaded(let session) = backlogs[repo], session.hasChanges { return }
        let copy = keepingCopy ? session(repo).flatMap { $0.baseSHA == nil ? nil : $0 } : nil
        let load = UUID()
        latestLoad[repo] = load
        if !quietly { backlogs[repo] = .loading }
        rechecks.succeeded(repo) // From here on the state itself says how the load went.
        do {
            let result = try await BacklogLoader(provider(for: repo)).load(repo) { @MainActor document, revision in
                guard self.latestLoad[repo] == load else { return }
                self.backlogs[repo] = .loaded(EditSession(base: document, sha: revision, format: self.format))
            }
            guard latestLoad[repo] == load else { return }
            switch result {
            case .native(_, _, let upstream):
                // The board opened above, and may have edits by now.
                upstreamBoards[repo] = upstream
            case .unreadable(let backlog, let upstream):
                backlogs[repo] = .unreadable(backlog)
                upstreamBoards[repo] = upstream
            case .upstream(let board):
                backlogs[repo] = copy.map(BacklogState.loaded) ?? .upstream(board)
                upstreamBoards[repo] = copy == nil ? nil : board
                await fileNotFound(repo)
            case .missing:
                backlogs[repo] = copy.map(BacklogState.loaded) ?? .missing
                await fileNotFound(repo)
            }
        } catch let error as UndeterminedBacklog {
            guard latestLoad[repo] == load, !(quietly && isCancellation(error.reason)) else { return }
            if let copy {
                backlogs[repo] = .loaded(copy)
                await fileNotFound(repo)
                return
            }
            let reason = describe(error.reason, on: repo.connection)
            backlogs[repo] = .failed(AppText { $0.text("This repo has no BACKLOG.md, but Tabletop could not check whether it keeps its backlog in another format. \(reason($0))") })
        } catch {
            guard latestLoad[repo] == load, !(quietly && isCancellation(error)) else { return }
            // GitLab says "not found" for the project before it gets to the file.
            if let copy, error as? RepoError == .notFound {
                backlogs[repo] = .loaded(copy)
                await fileNotFound(repo)
                return
            }
            backlogs[repo] = .failed(describe(error, on: repo.connection))
        }
    }

    private func isCancellation(_ error: any Error) -> Bool {
        error is CancellationError || (error as? URLError)?.code == .cancelled
    }

    /// The tasks of a board in the other format, empty until `loadUpstreamTasks`. Another folder or config starts afresh.
    func upstreamTasks(_ repo: RepoRef, _ board: UpstreamBoard) -> UpstreamTaskStore {
        if let store = upstreamTasks[repo], store.found == board { return store }
        let store = UpstreamTaskStore(board)
        upstreamTasks[repo] = store
        return store
    }

    /// Only the open board asks for this: a background load never reads task files.
    func loadUpstreamTasks(_ store: UpstreamTaskStore, of repo: RepoRef) async {
        await store.load(repo, from: try provider(for: repo), through: loads)
    }

    /// Called when the app comes to the front: re-read the followed list and every backlog.
    /// Quiet: a backlog keeps showing until its new version arrives, and one with unsaved edits is only checked.
    /// Asked for by hand it always runs, however short ago the last one was.
    func refresh(byHand: Bool = false) async {
        guard startScreen == .repos, !demo, !sample, byHand || Date().timeIntervalSince(lastRefresh) > 20 else { return }
        lastRefresh = Date()
        await loadSharedSettings(loadingNew: false)
        await loads.forEach(followed) { @MainActor repo in
            switch self.backlogs[repo] {
            case .loaded where !self.saving.contains(repo):
                await self.refreshBacklog(repo)
            case .failed:
                await self.loadBacklog(repo, quietly: true)
            case nil:
                await self.loadBacklog(repo)
            case .unreadable where !self.saving.contains(repo):
                await self.refreshBacklog(repo)
            case .missing, .upstream:
                await self.recheckBacklog(repo)
            default:
                break
            }
        }
    }

    private func hasNoBacklogFile(_ repo: RepoRef) -> Bool {
        switch backlogs[repo] {
        case .missing, .upstream: true
        default: false
        }
    }

    /// Looks whether a repo without a BACKLOG.md has one by now. Until it is found, and when the check fails,
    /// the repo keeps what it shows (B-135).
    private func recheckBacklog(_ repo: RepoRef) async {
        let found: LoadedBacklog?
        do { found = try await BacklogLoader(provider(for: repo)).recheck(repo) } catch { return }
        // Created or loaded while this was on its way: that is newer than this answer.
        guard hasNoBacklogFile(repo) else { return }
        heldBack[repo] = nil
        guard let found else { return }
        if boardsKept.values.contains(repo) { heldBack[repo] = found } else { show(found, in: repo) }
    }

    /// Shows the BACKLOG.md a refresh found.
    private func show(_ found: LoadedBacklog, in repo: RepoRef) {
        switch found {
        case .native(let document, let revision, let upstream):
            backlogs[repo] = .loaded(EditSession(base: document, sha: revision, format: format))
            upstreamBoards[repo] = upstream
        case .unreadable(let backlog, let upstream):
            backlogs[repo] = .unreadable(backlog)
            upstreamBoards[repo] = upstream
        case .upstream, .missing:
            break
        }
    }

    /// The BACKLOG.md of an open board was not found: asks whether the file or the whole repo is out of reach (B-181).
    /// When the service does not say, neither is claimed: the board stays as it is, with the reason.
    private func fileNotFound(_ repo: RepoRef) async {
        guard let base = session(repo)?.baseSHA else { return }
        let found: Result<Bool, any Error>
        do { found = .success(try await BacklogLoader(provider(for: repo)).repoIsHidden(repo)) } catch { found = .failure(error) }
        // Saved or loaded while this was on its way: that is newer than this answer.
        guard session(repo)?.baseSHA == base else { return }
        switch found {
        case .success(let hidden): fileIsGone(repo, hidden: hidden)
        case .failure(let error): rechecks.failed(repo, describe(error, on: repo.connection))
        }
    }

    /// No BACKLOG.md to be had where a board is open, because the file is gone or the repo is out of sight: the board
    /// stays, says so and stops saving. "Waiting on me" says it too.
    private func fileIsGone(_ repo: RepoRef, hidden: Bool) {
        guard var s = session(repo) else { return }
        s.fileWentMissing(repoHidden: hidden)
        backlogs[repo] = .loaded(s)
        heldBack[repo] = nil
        rechecks.failed(repo, hidden
            ? AppText { $0.text("Tabletop can no longer see this repo. You still see the copy from before.") }
            : AppText { $0.text("BACKLOG.md is no longer in this repo. You still see the copy from before.") })
        guard s.fileIsGone else { return }
        saveTimers.removeValue(forKey: repo)?.cancel()
        saveErrors[repo] = nil
    }

    /// Looks once more for a file that is gone or a repo out of sight. Back again, its text shows, or an ordinary save
    /// merges the edits with it. False when the file is still not to be had; nil, with a message, when the repo could not be read.
    func checkAgain(_ repo: RepoRef) async -> Bool? {
        guard session(repo)?.fileIsGone == true, !saving.contains(repo) else { return nil }
        if let error = await refreshBacklog(repo) {
            message = describe(error, on: repo.connection)
            return nil
        }
        guard session(repo)?.fileIsGone != true else { return false }
        await save(repo)
        return true
    }

    /// After the user confirmed it: writes the board as shown, unsaved edits included, as a new file.
    func putBack(_ repo: RepoRef) async {
        guard session(repo)?.fileIsGone == true, !saving.contains(repo) else { return }
        saving.insert(repo)
        await write(repo, asNewFile: true)
        saving.remove(repo)
        // Edits made while the write was on its way got no timer.
        if session(repo)?.canSave == true, saveErrors[repo] == nil, conflict?.repo != repo { scheduleSave(repo) }
    }

    /// Gives up the copy of a file that is gone, and its edits, for what the repo holds now.
    func letCopyGo(_ repo: RepoRef) async {
        guard session(repo)?.fileIsGone == true, !saving.contains(repo) else { return }
        discard(repo)
        backlogs[repo] = .loading // Also when an undone edit was still to be taken out of the file.
        await loadBacklog(repo, keepingCopy: false)
    }

    /// Why the edits of a repo are not saved. For a file that is gone the board's note has the ways on.
    func saveError(_ repo: RepoRef) -> AppText? {
        guard session(repo)?.fileIsGone == true else { return saveErrors[repo] }
        if session(repo)?.repoIsHidden == true {
            return AppText { $0.text("Tabletop can no longer see this repo, so your edits are not saved. They are still here. The note above the board shows what you can do.") }
        }
        return AppText { $0.text("BACKLOG.md is no longer in this repo, so your edits are not saved. They are still here. The note above the board shows what you can do.") }
    }

    /// Returns why the file could not be read, if so.
    @discardableResult
    private func refreshBacklog(_ repo: RepoRef) async -> (any Error)? {
        let base = session(repo)?.baseSHA, wasGone = session(repo)?.fileIsGone
        let read: Result<BacklogLoader.Reread, any Error>
        do { read = .success(try await BacklogLoader(provider(for: repo)).reread(repo)) } catch { read = .failure(error) }
        // Saved or loaded while this was on its way: that is newer than this answer.
        guard session(repo)?.baseSHA == base, session(repo)?.fileIsGone == wasGone else { return nil }
        let file: RemoteFile
        switch read {
        case .success(.file(let found)):
            file = found
        case .success(.gone):
            fileIsGone(repo, hidden: false)
            return nil
        case .success(.hidden):
            // Without a board there is no note to say it.
            if session(repo) == nil { rechecks.failed(repo, describe(RepoError.notFound, on: repo.connection)) }
            fileIsGone(repo, hidden: true)
            return nil
        case .failure(let error):
            if isCancellation(error) { rechecks.cancelled(repo) }
            else { rechecks.failed(repo, describe(error, on: repo.connection)) }
            return error
        }
        heldBack[repo] = nil
        if wasGone == true, var s = session(repo) {
            // Being put back right now: that write says how the file stands.
            guard !saving.contains(repo) else { return nil }
            s.fileIsBack()
            backlogs[repo] = .loaded(s)
            if s.hasChanges { scheduleSave(repo) }
        }
        if let s = session(repo), s.hasChanges, s.baseSHA != file.revision {
            rechecks.failed(repo, AppText { $0.text("BACKLOG.md has newer changes. They come in once your edits are saved.") })
            return nil
        }
        rechecks.succeeded(repo)
        // Edits made while the file was on its way win over the refresh.
        switch backlogs[repo] {
        case .loaded(let s) where !s.hasChanges && !saving.contains(repo) && s.baseSHA != file.revision: break
        case .unreadable(let old) where !saving.contains(repo) && old.revision != file.revision: break
        default: return nil
        }
        switch NativeBacklog(file) {
        case .readable(let document): backlogs[repo] = .loaded(EditSession(base: document, sha: file.revision, format: format))
        case .unreadable(let backlog):
            if session(repo) != nil, boardsKept.values.contains(repo) {
                heldBack[repo] = .unreadable(backlog, upstream: upstreamBoards[repo])
                rechecks.failed(repo, AppText { $0.text("Tabletop can't read this backlog") })
            } else {
                backlogs[repo] = .unreadable(backlog)
            }
        }
        return nil
    }

    /// A view opened a sheet on a repo's board, or closed its last one (nil). With the last sheet gone, what a refresh
    /// found meanwhile is shown, unless there are edits to keep: their save meets the same file and is refused.
    func keepBoard(of repo: RepoRef?, for view: UUID) {
        let before = boardsKept[view]
        boardsKept[view] = repo
        guard let before, !boardsKept.values.contains(before), let found = heldBack.removeValue(forKey: before),
              session(before)?.hasChanges == false || hasNoBacklogFile(before) else { return }
        show(found, in: before)
    }

    /// The one way an unreadable BACKLOG.md is written to, after the user confirmed it: its text stays,
    /// with Tabletop's header above it and the six sections below. Until the write is accepted it stays unreadable here.
    func keepText(_ repo: RepoRef) async {
        guard case .unreadable(let backlog) = backlogs[repo], !saving.contains(repo) else { return }
        saving.insert(repo)
        defer { saving.remove(repo) }
        do {
            let document = try backlog.keepingText(project: repo.name, date: Self.today, format: format)
            if refusesWrites { throw RepoError.noToken }
            let sha = try await provider(for: repo).writeFile(repo, path: BacklogLoader.path, text: document.text, revision: backlog.revision,
                                                              message: "backlog: keep the text, add the sections")
            backlogs[repo] = .loaded(EditSession(base: document, sha: sha, format: format))
            rechecks.succeeded(repo)
        } catch {
            message = describe(error, on: repo.connection)
            if (error as? RepoError) == .conflict { await loadBacklog(repo) }
        }
    }

    func createBacklog(_ repo: RepoRef) async {
        guard case .missing = backlogs[repo] else { return }
        var session = EditSession(base: BacklogDocument(parsing: ""), sha: nil, format: format)
        do {
            try session.perform(.createFile(project: repo.name, date: Self.today))
            backlogs[repo] = .loaded(session)
            await save(repo)
        } catch {
            message = describe(error)
        }
    }

    func session(_ repo: RepoRef) -> EditSession? {
        if case .loaded(let s) = backlogs[repo] { return s }
        return nil
    }

    /// Apply an edit. Returns false and shows why when it breaks a backlog rule.
    @discardableResult
    func perform(_ op: BacklogOp, in repo: RepoRef) -> Bool { perform([op], in: repo) }

    /// Apply edits that belong together: all or none.
    @discardableResult
    func perform(_ ops: [BacklogOp], in repo: RepoRef) -> Bool {
        guard var s = session(repo) else { return false }
        guard !ops.isEmpty else { return true }
        do {
            try s.perform(s.current.upgradingIfNeeded(ops))
            backlogs[repo] = .loaded(s)
            scheduleSave(repo)
            return true
        } catch {
            message = describe(error)
            return false
        }
    }

    /// The `autopilot` key of the shared settings, to check a repo's `runner` against.
    var globalAutopilot: GlobalAutopilotStatus { sharedSettings.autopilot }

    /// Pause or unpause autopilot in every repo (B-033): only the `autopilot` key's pause fields
    /// change in the settings file. After a conflict the pause is set again on the newer file, a few times at most.
    func setGlobalPause(_ pause: AutopilotPause) async {
        do {
            if demo || sample {
                try sharedSettings.setGlobalPause(pause)
                return
            }
            guard let settingsRepo else { return }
            if let settingsBlock { throw settingsBlock }
            var settings = sharedSettings
            try settings.setGlobalPause(pause)
            let commit = pause == .resume ? "tabletop: autopilot back on everywhere" : "tabletop: pause autopilot everywhere"
            let base = followedBase
            let saved = try await settings.write(to: settingsRepo, with: provider(for: settingsRepo), revision: settingsSHA, message: commit) {
                try SharedSettings.pausing(pause, on: $0)
            }
            adopt(saved.settings, revision: saved.revision, from: settingsRepo, since: base)
        } catch let stopped as SettingsWriteStopped {
            guard let settingsRepo else { return }
            let reason = blockSettings(stopped.reason, on: settingsRepo)
            message = AppText { $0.text("The pause for every repo was not saved: \(reason($0))") }
        } catch {
            message = describe(error, on: settingsRepo?.connection ?? .gitHub)
        }
    }

    /// Write the autopilot panel's changes as one edit, saved through the usual write path.
    @discardableResult
    func setAutopilot(_ changes: [AutopilotChange], in repo: RepoRef) -> Bool {
        guard !changes.isEmpty, perform(.setAutopilot(changes), in: repo) else { return false }
        Task { await save(repo) }
        return true
    }

    /// Before an answer goes out: save the edits already waiting. False, with a message, when they could not be saved.
    func saveEarlierEdits(_ repo: RepoRef) async -> Bool {
        saveTimers.removeValue(forKey: repo)?.cancel()
        if session(repo)?.hasChanges == true { await save(repo) }
        // No file to save them to: the answer joins them here.
        if session(repo)?.fileIsGone == true { return true }
        guard session(repo)?.hasChanges != true, !saving.contains(repo) else {
            message = AppText { $0.text("Your other edits are not saved yet. Try again in a moment.") }
            return false
        }
        return true
    }

    func undo(_ repo: RepoRef) {
        guard var s = session(repo) else { return }
        s.undo()
        backlogs[repo] = .loaded(s)
        scheduleSave(repo)
    }

    func discard(_ repo: RepoRef) {
        guard var s = session(repo) else { return }
        s.discard()
        backlogs[repo] = .loaded(s)
        saveTimers.removeValue(forKey: repo)?.cancel()
        autoSave[repo] = nil
        saveErrors[repo] = nil
        // What a save has written, or is writing, still has to come out of the file.
        if s.canSave { scheduleSave(repo) }
    }

    /// Start, or push back, the quiet-time countdown to this repo's save.
    private func scheduleSave(_ repo: RepoRef) {
        guard session(repo)?.fileIsGone != true else { return }
        var auto = autoSave[repo] ?? AutoSave()
        auto.edited(at: Date())
        autoSave[repo] = auto
        saveTimers[repo]?.cancel()
        guard let due = auto.dueAt else { return }
        saveTimers[repo] = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, due.timeIntervalSinceNow)))
            guard !Task.isCancelled, let self, self.autoSave[repo]?.isDue(at: Date()) == true else { return }
            // Drop the timer before saving: cancelling it later would cancel the write itself.
            self.saveTimers[repo] = nil
            await self.save(repo)
        }
    }

    /// Save every backlog with applied edits now, without waiting: the app is going away.
    func saveAll() async {
        await withTaskGroup(of: Void.self) { group in
            for repo in followed where session(repo)?.hasChanges == true {
                group.addTask { await self.save(repo) }
            }
        }
    }

    func save(_ repo: RepoRef) async {
        guard let s = session(repo), s.canSave, conflict?.repo != repo else { return }
        guard !saving.contains(repo) else { saveAgain.insert(repo); return }
        saveTimers.removeValue(forKey: repo)?.cancel()
        autoSave[repo]?.saving()
        saving.insert(repo)
        saveErrors[repo] = nil
        await write(repo)
        saving.remove(repo)
        if saveAgain.remove(repo) != nil, saveErrors[repo] == nil {
            await save(repo)
        }
    }

    /// The write itself, so a save that first merges newer changes from GitHub can retry
    /// without tripping over its own "already saving" guard. `asNewFile` puts a missing file back.
    private func write(_ repo: RepoRef, asNewFile: Bool = false) async {
        guard var s = session(repo), s.canSave || asNewFile else { return }
        if sample {
            s.saved(sha: "sample")
            backlogs[repo] = .loaded(s)
            return
        }
        s.startSave()
        backlogs[repo] = .loaded(s)
        do {
            if refusesWrites { throw RepoError.noToken } // -demo never sends a write, even with a real token in the Keychain.
            let writer = BacklogWriter(try provider(for: repo))
            switch asNewFile ? try await writer.putBack(s, in: repo) : try await writer.save(s, to: repo) {
            case .saved(let sha):
                if var latest = session(repo), latest.isSaving {
                    // Edits made or undone while the write was on its way stay unsaved; their own timer saves them.
                    latest.saved(sha: sha)
                    backlogs[repo] = .loaded(latest)
                    rechecks.succeeded(repo)
                }
            case .changed(let file):
                saveStopped(repo)
                await merge(file, into: repo)
            case .gone:
                saveStopped(repo)
                fileIsGone(repo, hidden: false)
            case .hidden:
                saveStopped(repo)
                fileIsGone(repo, hidden: true)
            }
        } catch {
            saveStopped(repo)
            let reason = describe(error, on: repo.connection)
            if asNewFile { message = reason } else { saveErrors[repo] = reason }
        }
    }

    private func saveStopped(_ repo: RepoRef) {
        guard var s = session(repo) else { return }
        s.saveStopped()
        backlogs[repo] = .loaded(s)
    }

    /// The file holds something else than the edits started from: they go on top of it, or the user chooses.
    private func merge(_ file: RemoteFile, into repo: RepoRef) async {
        guard var s = session(repo) else { return }
        if s.fileIsGone {
            s.fileIsBack()
            backlogs[repo] = .loaded(s)
        }
        // Merging onto text that is no backlog would write the edits on top of it: refuse, and keep them here.
        let remote: BacklogDocument
        switch NativeBacklog(file) {
        case .readable(let document): remote = document
        case .unreadable(let backlog) where !s.hasEditsToKeep:
            backlogs[repo] = .unreadable(backlog)
            rechecks.succeeded(repo)
            return
        case .unreadable(let backlog) where backlog.reason == .newerFormat:
            let service = repo.connection.service
            saveErrors[repo] = AppText { $0.text("BACKLOG.md on \(service) was changed by a newer version of Tabletop, so nothing was written. Your edits are still here until you close the app: copy what you need, then update Tabletop.") }
            return
        case .unreadable:
            let service = repo.connection.service
            saveErrors[repo] = AppText { $0.text("BACKLOG.md on \(service) can no longer be read as a backlog. Nothing was written, and your edits are still here. Repair the file on \(service), then try again.") }
            return
        }
        let clashes = s.conflicts(with: remote)
        if clashes.isEmpty {
            resolve(repo: repo, remote: remote, sha: file.revision, keepTheirs: [])
            await write(repo)
        } else {
            conflict = PendingConflict(repo: repo, remote: remote, remoteSHA: file.revision, items: clashes)
        }
    }

    func resolveConflict(_ pending: PendingConflict, keepTheirs: Set<String>) async {
        conflict = nil
        resolve(repo: pending.repo, remote: pending.remote, sha: pending.remoteSHA, keepTheirs: keepTheirs)
        await save(pending.repo)
    }

    private func resolve(repo: RepoRef, remote: BacklogDocument, sha: String, keepTheirs: Set<String>) {
        guard var s = session(repo) else { return }
        let skipped = s.rebaseReportingErrors(onto: remote, sha: sha, keepTheirs: keepTheirs)
        backlogs[repo] = .loaded(s)
        rechecks.succeeded(repo)
        switch EditSession.RebaseNotice(skipped: skipped) {
        case nil: break
        case .fileExists: message = .error(BacklogRuleError.fileExists)
        case .leftOut(let errors):
            let reasons = errors.map { AppText.error($0) }
            message = AppText { l in
                ([l.text("Merged with the newer version on GitHub. Some edits no longer fit and were left out:")] + reasons.map { $0(l) })
                    .joined(separator: "\n")
            }
        }
    }
}
