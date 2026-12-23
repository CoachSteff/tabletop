import Foundation

/// Everything the Autopilot view shows, across the followed repos: what needs the user, what runs,
/// what just closed, and where each repo's autopilot stands. Read only; it never writes.
public struct AutopilotOverview: Equatable, Sendable {
    /// A Doing item a sprint is working on.
    public struct RunningItem: Equatable, Sendable, Identifiable {
        public var repo: RepoRef
        public var itemID: String
        public var title: String
        public var id: String { "\(repo.id)#\(itemID)" }
    }

    /// The Doing items that share one sprint id, possibly in more than one repo.
    public struct Sprint: Equatable, Sendable, Identifiable {
        public var id: String
        public var items: [RunningItem]
    }

    /// A Done item closed in the last `closedWindowDays` days.
    public struct ClosedItem: Equatable, Sendable, Identifiable {
        public var repo: RepoRef
        public var itemID: String
        public var title: String
        /// `yyyy-MM-dd`, from the `Done:` line.
        public var done: String
        public var id: String { "\(repo.id)#\(itemID)" }
    }

    /// Why the dispatcher would or would not start a sprint in a repo now, as far as the repo goes.
    /// Checked in this order; the first that holds is the state.
    public enum RepoState: Equatable, Sendable {
        /// No block, or `mode: manual`.
        case manual
        /// A block that is not valid, which counts as manual.
        case invalid([AutopilotProblem])
        case paused(reason: String)
        /// `budget_sprints_per_day: 0`.
        case budgetZero
        /// Now is outside `budget_hours`; starts resume at the window's start.
        case outsideHours(resumesAt: String)
        /// The sprints started today reached `budget_sprints_per_day`.
        case budgetReached
        case ready
    }

    public struct RepoStatus: Equatable, Sendable, Identifiable {
        public var repo: RepoRef
        public var state: RepoState
        /// Distinct sprint ids on items with `Started:` today.
        public var sprintsToday: Int
        /// `budget_sprints_per_day`, nil when the repo is manual or invalid.
        public var budget: Int?
        public var id: String { repo.id }
    }

    public static let closedWindowDays = 7

    public var needsYou: [WaitingQuestion]
    /// Newest sprint id first.
    public var running: [Sprint]
    /// Newest first; items closed the same day keep repo order, then file order.
    public var recentlyClosed: [ClosedItem]
    /// In the order of `backlogs`.
    public var repos: [RepoStatus]
    /// The shared settings' `autopilot` key: when it is missing, invalid or paused, nothing starts anywhere.
    public var global: GlobalAutopilotStatus

    public var runningCount: Int { running.reduce(0) { $0 + $1.items.count } }

    /// The time zone the dispatcher's day and `budget_hours` are read in (the spec: the runner's local time).
    public static let runnerTimeZone = TimeZone(identifier: "Europe/Brussels")!

    /// - Parameters:
    ///   - now: the moment to judge "today" and `budget_hours` against, in `timeZone`.
    ///   - name: whose `Waiting on:` counts as "Needs you".
    public init(_ backlogs: [(repo: RepoRef, document: BacklogDocument)],
                global: GlobalAutopilotStatus = .missing,
                now: Date,
                timeZone: TimeZone = runnerTimeZone,
                name: String) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: now)
        let today = String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
        let minute = c.hour! * 60 + c.minute!

        self.global = global
        needsYou = WaitingOnMe.gather(backlogs, name: name)

        var sprints: [Sprint] = []
        for (repo, document) in backlogs {
            for item in document.items(in: .doing) {
                guard let sprint = Self.sprintID(item) else { continue }
                let row = RunningItem(repo: repo, itemID: item.id, title: item.title)
                if let i = sprints.firstIndex(where: { $0.id == sprint }) { sprints[i].items.append(row) }
                else { sprints.append(Sprint(id: sprint, items: [row])) }
            }
        }
        running = sprints.enumerated().sorted { a, b in
            a.element.id != b.element.id ? a.element.id > b.element.id : a.offset < b.offset
        }.map(\.element)

        var closed: [ClosedItem] = []
        let todayDate = CheckAge.date(today)!
        for (repo, document) in backlogs {
            for item in document.items(in: .done) {
                guard let date = BacklogDocument.leadingDate(item.field("Done")),
                      let age = BacklogDocument.days(from: date, to: todayDate),
                      (0..<Self.closedWindowDays).contains(age) else { continue }
                let text = String(item.field("Done")!.trimmingCharacters(in: .whitespaces).prefix(10))
                closed.append(ClosedItem(repo: repo, itemID: item.id, title: item.title, done: text))
            }
        }
        recentlyClosed = closed.enumerated().sorted { a, b in
            a.element.done != b.element.done ? a.element.done > b.element.done : a.offset < b.offset
        }.map(\.element)

        repos = backlogs.map { repo, document in
            let today = Self.sprintsStarted(on: today, in: document)
            switch document.autopilot(global: global) {
            case .none:
                return RepoStatus(repo: repo, state: .manual, sprintsToday: today, budget: nil)
            case .invalid(let problems):
                return RepoStatus(repo: repo, state: .invalid(problems), sprintsToday: today, budget: nil)
            case .valid(let s, _):
                return RepoStatus(repo: repo, state: Self.state(s, minute: minute, sprintsToday: today),
                                  sprintsToday: today, budget: s.mode == .auto ? s.budgetSprintsPerDay : nil)
            }
        }
    }

    static func state(_ s: AutopilotSettings, minute: Int, sprintsToday: Int) -> RepoState {
        if s.mode == .manual { return .manual }
        if s.paused { return .paused(reason: s.pausedReason) }
        if s.budgetSprintsPerDay == 0 { return .budgetZero }
        if let window = Self.window(s.budgetHours), !window.contains(minute) {
            return .outsideHours(resumesAt: window.startText)
        }
        if sprintsToday >= s.budgetSprintsPerDay { return .budgetReached }
        return .ready
    }

    /// The sprint id: the first word of the item's last `Sprint:` line (a retry adds a line).
    /// A lane sprint writes `lead <id> · sprint session <id> (<lane>) · …`; its id is the lead's.
    /// A note after the id, such as `<id> (round 11)`, is not part of it.
    static func sprintID(_ item: BacklogItem) -> String? {
        guard let value = item.fields.last(where: { $0.key == "Sprint" })?.value else { return nil }
        var words = value.components(separatedBy: "·")[0].split(separator: " ")
        if words.first == "lead" { words.removeFirst() }
        return words.first.map(String.init)
    }

    /// Distinct sprint ids on items, in any section, whose `Started:` date is `day`.
    static func sprintsStarted(on day: String, in document: BacklogDocument) -> Int {
        var ids = Set<String>()
        for section in document.sections {
            for item in section.items where item.field("Started").map({ $0.trimmingCharacters(in: .whitespaces).hasPrefix(day) }) == true {
                if let id = sprintID(item) { ids.insert(id) }
            }
        }
        return ids.count
    }

    struct Window {
        var start: Int
        var end: Int
        var startText: String
        /// A window whose end is before its start runs past midnight. The end itself is outside.
        func contains(_ minute: Int) -> Bool {
            start <= end ? (start..<end).contains(minute) : (minute >= start || minute < end)
        }
    }

    /// `HH:MM-HH:MM`, quotes allowed; nil when it does not read as one.
    static func window(_ text: String) -> Window? {
        let parts = text.trimmingCharacters(in: CharacterSet(charactersIn: "\"' ")).split(separator: "-")
        guard parts.count == 2, let a = minutes(parts[0]), let b = minutes(parts[1]) else { return nil }
        return Window(start: a, end: b, startText: parts[0].trimmingCharacters(in: .whitespaces))
    }

    static func minutes(_ text: Substring) -> Int? {
        let hm = text.trimmingCharacters(in: .whitespaces).split(separator: ":")
        guard hm.count == 2, let h = Int(hm[0]), let m = Int(hm[1]), (0...24).contains(h), (0..<60).contains(m) else { return nil }
        return h * 60 + m
    }
}
