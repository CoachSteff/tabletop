import Foundation

// The backlog skill's autopilot configuration (SKILL.md, section "Autopilot"): the flat
// `autopilot:` block in BACKLOG.md's frontmatter, and the `autopilot` key of the shared
// settings.json. Tabletop shows and edits it; it never starts a sprint.

/// A field of the per-repo `autopilot:` block, by its name in the file.
public enum AutopilotField: String, CaseIterable, Sendable, Codable, Identifiable {
    case mode, runner, trigger, checks, merge, deploy
    case liveVersion = "live_version"
    case deployCheck = "deploy_check"
    case rollback
    case budgetSprintsPerDay = "budget_sprints_per_day"
    case budgetHours = "budget_hours"
    case model, promote, paused
    case pausedReason = "paused_reason"
    case pausedAt = "paused_at"
    case pausedBy = "paused_by"

    public var id: String { rawValue }
}

/// A field's value as the file holds it: a YAML string, integer, boolean or inline list of strings.
public enum AutopilotValue: Equatable, Hashable, Sendable {
    case string(String)
    case int(Int)
    case bool(Bool)
    case list([String])
}

extension AutopilotValue {
    /// The block holds one field per line.
    var onOneLine: AutopilotValue {
        switch self {
        case .string(let s): .string(BacklogText.oneLine(s))
        case .list(let items): .list(items.map(BacklogText.oneLine))
        case .int, .bool: self
        }
    }
}

public enum AutopilotMode: String, CaseIterable, Sendable { case auto, manual }
public enum AutopilotMerge: String, CaseIterable, Sendable { case checksPass = "checks-pass", branchOnly = "branch-only" }
public enum AutopilotPromote: String, CaseIterable, Sendable { case steff, groom }

/// `on-ready`, `daily HH:MM` or `min-ready N`.
public enum AutopilotTrigger: Equatable, Sendable {
    case onReady
    case daily(hour: Int, minute: Int)
    case minReady(Int)

    public init?(_ text: String) {
        if text == "on-ready" { self = .onReady; return }
        if text.hasPrefix("daily "), let (h, m) = Autopilot.clock(text.dropFirst(6)) { self = .daily(hour: h, minute: m); return }
        if text.hasPrefix("min-ready "), let n = Autopilot.digits(text.dropFirst(10)), n >= 1 { self = .minReady(n); return }
        return nil
    }

    public var text: String {
        switch self {
        case .onReady: return "on-ready"
        case let .daily(h, m): return String(format: "daily %02d:%02d", h, m)
        case let .minReady(n): return "min-ready \(n)"
        }
    }
}

/// Why a block, a field or the global key cannot be used. `field` names the field as written in
/// the file (also an unknown one, such as `pasued`), or `autopilot` for the block as a whole.
public struct AutopilotProblem: Equatable, Hashable, Sendable {
    public enum Kind: Error, Equatable, Hashable, Sendable {
        /// `autopilot:` holds a value, a list, or nothing, instead of a flat block of fields.
        case notAMapping
        /// A line in the block that is not `field: value` on one line.
        case notFlat
        case unknownField
        case duplicateField
        case wrongType(expected: AutopilotValueType)
        /// The value, as written, is outside the field's allowed values.
        case notAllowed(String)
        /// `live_version` or `rollback` is empty while `deploy` is set.
        case neededForDeploy
        /// `checks` is empty while `merge` is `checks-pass`.
        case neededForChecksPass
        /// The global settings define no such role.
        case unknownRunner(String)
    }

    public var field: String
    public var kind: Kind

    public init(field: String, kind: Kind) {
        self.field = field
        self.kind = kind
    }

    /// One line, the way the dispatcher reports it.
    public var description: String {
        switch kind {
        case .notAMapping: return "\(field): not a block of fields"
        case .notFlat: return "\(field): not written as one field per line"
        case .unknownField: return "\(field): not an autopilot field"
        case .duplicateField: return "\(field): set more than once"
        case .wrongType(let t): return "\(field): should be \(t.description)"
        case .notAllowed(let v): return "\(field): \(v) is not an allowed value"
        case .neededForDeploy: return "\(field): required when deploy is set"
        case .neededForChecksPass: return "\(field): required when merge is checks-pass"
        case .unknownRunner(let r): return "\(field): \(r) is not a role in the global settings"
        }
    }
}

public enum AutopilotValueType: String, Equatable, Hashable, Sendable {
    case string, integer, boolean, list

    public var description: String {
        switch self {
        case .string: return "text"
        case .integer: return "a whole number"
        case .boolean: return "true or false"
        case .list: return "a list of commands"
        }
    }
}

/// Every field of a per-repo block, defaults filled in. Strings with a format (`trigger`,
/// `budget_hours`, `paused_at`) are kept as text so a form can hold a half-typed value;
/// `problems(roles:)` says what is wrong with them.
public struct AutopilotSettings: Equatable, Hashable, Sendable {
    public var mode: AutopilotMode = .manual
    public var runner = "dev-runner"
    public var trigger = "on-ready"
    public var checks: [String] = []
    public var merge: AutopilotMerge = .branchOnly
    public var deploy = ""
    public var liveVersion = ""
    public var deployCheck = ""
    public var rollback = ""
    public var budgetSprintsPerDay = 1
    public var budgetHours = "08:00-20:00"
    public var model = "default"
    public var promote: AutopilotPromote = .steff
    public var paused = false
    public var pausedReason = ""
    public var pausedAt = ""
    public var pausedBy = ""

    public init() {}

    public static let defaults = AutopilotSettings()

    public var parsedTrigger: AutopilotTrigger? { AutopilotTrigger(trigger) }

    public subscript(field: AutopilotField) -> AutopilotValue {
        switch field {
        case .mode: return .string(mode.rawValue)
        case .runner: return .string(runner)
        case .trigger: return .string(trigger)
        case .checks: return .list(checks)
        case .merge: return .string(merge.rawValue)
        case .deploy: return .string(deploy)
        case .liveVersion: return .string(liveVersion)
        case .deployCheck: return .string(deployCheck)
        case .rollback: return .string(rollback)
        case .budgetSprintsPerDay: return .int(budgetSprintsPerDay)
        case .budgetHours: return .string(budgetHours)
        case .model: return .string(model)
        case .promote: return .string(promote.rawValue)
        case .paused: return .bool(paused)
        case .pausedReason: return .string(pausedReason)
        case .pausedAt: return .string(pausedAt)
        case .pausedBy: return .string(pausedBy)
        }
    }

    /// Set a field from a value as read from the file. Returns the problem, and changes nothing,
    /// when the value has the wrong type or is not allowed. An empty string means "not set".
    @discardableResult
    public mutating func set(_ field: AutopilotField, _ value: AutopilotValue) -> AutopilotProblem.Kind? {
        if let problem = Self.check(field, value) { return problem }
        let text: String = if case .string(let s) = value { s } else { "" }
        let fallback = Self.defaults
        switch field {
        case .mode: mode = text.isEmpty ? fallback.mode : AutopilotMode(rawValue: text)!
        case .runner: runner = text.isEmpty ? fallback.runner : text
        case .trigger: trigger = text.isEmpty ? fallback.trigger : text
        case .checks: if case .list(let l) = value { checks = l }
        case .merge: merge = text.isEmpty ? fallback.merge : AutopilotMerge(rawValue: text)!
        case .deploy: deploy = text
        case .liveVersion: liveVersion = text
        case .deployCheck: deployCheck = text
        case .rollback: rollback = text
        case .budgetSprintsPerDay: if case .int(let n) = value { budgetSprintsPerDay = n }
        case .budgetHours: budgetHours = text.isEmpty ? fallback.budgetHours : text
        case .model: model = text.isEmpty ? fallback.model : text
        case .promote: promote = text.isEmpty ? fallback.promote : AutopilotPromote(rawValue: text)!
        case .paused: if case .bool(let b) = value { paused = b }
        case .pausedReason: pausedReason = text
        case .pausedAt: pausedAt = text
        case .pausedBy: pausedBy = text
        }
        return nil
    }

    /// Type and allowed values of one field, per the spec's table.
    public static func check(_ field: AutopilotField, _ value: AutopilotValue) -> AutopilotProblem.Kind? {
        switch field {
        case .checks:
            guard case .list = value else { return .wrongType(expected: .list) }
            return nil
        case .budgetSprintsPerDay:
            guard case .int(let n) = value else { return .wrongType(expected: .integer) }
            return (0...24).contains(n) ? nil : .notAllowed(String(n))
        case .paused:
            guard case .bool = value else { return .wrongType(expected: .boolean) }
            return nil
        default:
            guard case .string(let s) = value else { return .wrongType(expected: .string) }
            if s.isEmpty { return nil }
            let allowed: Bool
            switch field {
            case .mode: allowed = AutopilotMode(rawValue: s) != nil
            case .merge: allowed = AutopilotMerge(rawValue: s) != nil
            case .promote: allowed = AutopilotPromote(rawValue: s) != nil
            case .trigger: allowed = AutopilotTrigger(s) != nil
            case .budgetHours: allowed = Autopilot.hours(s)
            case .pausedAt: allowed = Autopilot.isoWithOffset(s)
            default: allowed = true
            }
            return allowed ? nil : .notAllowed(s)
        }
    }

    /// Everything that makes these settings an invalid block. `roles` are the runner roles the
    /// global settings define; nil when they are unknown, and then `runner` is not checked.
    public func problems(roles: Set<String>?) -> [AutopilotProblem] {
        var found = AutopilotField.allCases.compactMap { f in Self.check(f, self[f]).map { AutopilotProblem(field: f.rawValue, kind: $0) } }
        if !deploy.isEmpty {
            if liveVersion.isEmpty { found.append(AutopilotProblem(field: AutopilotField.liveVersion.rawValue, kind: .neededForDeploy)) }
            if rollback.isEmpty { found.append(AutopilotProblem(field: AutopilotField.rollback.rawValue, kind: .neededForDeploy)) }
        }
        if merge == .checksPass, checks.isEmpty {
            found.append(AutopilotProblem(field: AutopilotField.checks.rawValue, kind: .neededForChecksPass))
        }
        if let roles, !roles.contains(runner) {
            found.append(AutopilotProblem(field: AutopilotField.runner.rawValue, kind: .unknownRunner(runner)))
        }
        return found
    }

    /// The fields whose values differ from `other`, in the file's order.
    public func changes(from other: AutopilotSettings) -> [AutopilotChange] {
        AutopilotField.allCases.filter { self[$0] != other[$0] }.map { AutopilotChange(field: $0, value: self[$0]) }
    }
}

/// One field to set in the block: what an edit from the app carries, so after a conflict only the
/// fields Steff changed are replayed on the newer file.
public struct AutopilotChange: Equatable, Hashable, Sendable {
    public var field: AutopilotField
    public var value: AutopilotValue

    public init(field: AutopilotField, value: AutopilotValue) {
        self.field = field
        self.value = value
    }
}

/// The user's own pause and unpause, per repo or everywhere. A pause sets all four `paused*` fields
/// in one commit; going back sets only `paused: false` and leaves the other three as the record.
public enum AutopilotPause: Equatable, Sendable {
    case pause(reason: String, at: String, by: String)
    case resume

    /// Taking a repo off autopilot to work by hand. `device` is `Mac`, `iPhone` or `iPad`;
    /// `name` is the user's own.
    public static func byHand(on device: String, by name: String, at date: Date = Date()) -> AutopilotPause {
        .pause(reason: "working by hand on \(device)", at: timestamp(date), by: author(name))
    }

    /// Pausing every repo at once.
    public static func everywhere(on device: String, by name: String, at date: Date = Date()) -> AutopilotPause {
        .pause(reason: "paused everywhere from \(device)", at: timestamp(date), by: author(name))
    }

    /// The name as `paused_by` records it: lowercase, like a machine name.
    private static func author(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// ISO 8601 with the offset of Europe/Brussels, the runner's time zone: `2026-12-21T20:37:14+01:00`.
    public static func timestamp(_ date: Date) -> String {
        let f = ISO8601DateFormatter()
        f.timeZone = TimeZone(identifier: "Europe/Brussels")!
        f.formatOptions = [.withInternetDateTime]
        return f.string(from: date)
    }

    public var changes: [AutopilotChange] {
        switch self {
        case let .pause(reason, at, by):
            return [AutopilotChange(field: .paused, value: .bool(true)),
                    AutopilotChange(field: .pausedReason, value: .string(reason)),
                    AutopilotChange(field: .pausedAt, value: .string(at)),
                    AutopilotChange(field: .pausedBy, value: .string(by))]
        case .resume:
            return [AutopilotChange(field: .paused, value: .bool(false))]
        }
    }
}

/// Why, when and by whom autopilot was paused, as the file records it.
public struct AutopilotPauseRecord: Equatable, Sendable {
    public var reason: String
    /// As written; `date` is nil when it is empty.
    public var at: String
    public var by: String

    /// Whether `name`, the user's own, made this pause. A blank name made none.
    public func isBy(_ name: String) -> Bool {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !name.isEmpty && by.caseInsensitiveCompare(name) == .orderedSame
    }

    public var date: Date? {
        let f = ISO8601DateFormatter()
        if let d = f.date(from: at) { return d }
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.date(from: at)
    }
}

extension AutopilotSettings {
    /// The pause, when the repo is paused.
    public var pause: AutopilotPauseRecord? {
        paused ? AutopilotPauseRecord(reason: pausedReason, at: pausedAt, by: pausedBy) : nil
    }
}

/// What a repo's BACKLOG.md says about autopilot.
public enum AutopilotStatus: Equatable, Sendable {
    /// No `autopilot:` block: manual.
    case none
    /// A valid block. `runnerChecked` is false when the global settings were not available to
    /// check `runner` against.
    case valid(AutopilotSettings, runnerChecked: Bool)
    /// Treated as manual and reported, never repaired.
    case invalid([AutopilotProblem])

    /// Whether the dispatcher may start sprints here, as far as this block goes.
    public var isAuto: Bool {
        if case .valid(let s, _) = self { return s.mode == .auto }
        return false
    }
}

public enum AutopilotError: Error, Equatable, LocalizedError, Sendable {
    /// The block in the file is invalid; it is shown, never rewritten.
    case invalidBlock([AutopilotProblem])
    /// The shared settings have no `autopilot` key, so autopilot is off everywhere already.
    case noGlobalSettings

    public var errorDescription: String? {
        switch self {
        case .invalidBlock(let p):
            return "The autopilot settings in BACKLOG.md are not valid, so they were left as they are: "
                + p.map(\.description).joined(separator: "; ")
        case .noGlobalSettings:
            return "The shared settings have no autopilot settings, so autopilot is off everywhere."
        }
    }
}

// MARK: - The block in the frontmatter

/// Where the block sits in the frontmatter's raw lines, and its field lines as written.
struct AutopilotBlock {
    struct Entry {
        var line: Int
        var key: String
        /// The value's characters in the line, so a rewrite keeps the indent, key and any comment.
        var valueRange: Range<String.Index>
        var scalar: YAMLScalar
    }

    /// Index of the `autopilot:` line.
    var header: Int
    /// One past the block's last non-blank line.
    var end: Int
    var indent = "  "
    var entries: [Entry] = []
    var structural: [AutopilotProblem] = []

    static func find(in lines: [String]) -> AutopilotBlock? {
        let headers = lines.indices.filter { lines[$0].hasPrefix("autopilot:") }
        guard let header = headers.first else { return nil }
        var block = AutopilotBlock(header: header, end: header + 1)
        if headers.count > 1 { block.structural.append(AutopilotProblem(field: "autopilot", kind: .duplicateField)) }
        let rest = YAMLScalar.stripComment(lines[header].dropFirst("autopilot:".count))
        if !rest.trimmingCharacters(in: .whitespaces).isEmpty {
            block.structural.append(AutopilotProblem(field: "autopilot", kind: .notAMapping))
        }
        var i = header + 1
        var fieldIndent: String?
        var previous = "autopilot"
        while i < lines.count {
            let line = lines[i]
            if Autopilot.isBlank(line) { i += 1; continue }
            guard line.first == " " || line.first == "\t" else { break }
            block.end = i + 1
            defer { i += 1 }
            let indent = String(line.prefix { $0 == " " || $0 == "\t" })
            let body = line.dropFirst(indent.count)
            if body.hasPrefix("#") { continue }
            if fieldIndent == nil { fieldIndent = indent }
            guard indent == fieldIndent, let colon = body.firstIndex(of: ":"),
                  case let key = String(body[..<colon]), Autopilot.isKey(key) else {
                block.structural.append(AutopilotProblem(field: previous, kind: .notFlat))
                continue
            }
            let afterColon = line.index(after: colon)
            guard afterColon == line.endIndex || line[afterColon] == " " || line[afterColon] == "\t" else {
                block.structural.append(AutopilotProblem(field: previous, kind: .notFlat))
                continue
            }
            previous = key
            let (scalar, range) = YAMLScalar.parse(line, from: afterColon)
            block.entries.append(Entry(line: i, key: key, valueRange: range, scalar: scalar))
        }
        if let fieldIndent { block.indent = fieldIndent }
        if block.entries.isEmpty, block.structural.isEmpty {
            block.structural.append(AutopilotProblem(field: "autopilot", kind: .notAMapping))
        }
        return block
    }

    /// The settings the block describes, or every problem it has (`runner` aside, see `status`).
    func settings() -> (AutopilotSettings, [AutopilotProblem]) {
        var settings = AutopilotSettings()
        var problems = structural
        var seen = Set<String>()
        for entry in entries {
            guard seen.insert(entry.key).inserted else {
                problems.append(AutopilotProblem(field: entry.key, kind: .duplicateField))
                continue
            }
            guard let field = AutopilotField(rawValue: entry.key) else {
                problems.append(AutopilotProblem(field: entry.key, kind: .unknownField))
                continue
            }
            switch entry.scalar.value(for: field) {
            case .none: continue
            case .some(.failure(let kind)): problems.append(AutopilotProblem(field: entry.key, kind: kind))
            case .some(.success(let value)):
                if let kind = settings.set(field, value) { problems.append(AutopilotProblem(field: entry.key, kind: kind)) }
            }
        }
        if problems.isEmpty { problems = settings.problems(roles: nil) }
        return (settings, problems)
    }
}

extension BacklogDocument {
    /// The repo's autopilot settings. `global` is the shared settings' `autopilot` key; the
    /// block's `runner` is checked against it only when it is there and valid.
    public func autopilot(global: GlobalAutopilotStatus = .missing) -> AutopilotStatus {
        guard let block = frontmatter.flatMap(AutopilotBlock.find) else { return .none }
        let (settings, problems) = block.settings()
        if !problems.isEmpty { return .invalid(problems) }
        guard let roles = global.roles else { return .valid(settings, runnerChecked: false) }
        let runner = settings.problems(roles: roles)
        return runner.isEmpty ? .valid(settings, runnerChecked: true) : .invalid(runner)
    }

    /// The `autopilot:` block's raw lines, header included, for showing an invalid block as it is.
    public var autopilotLines: [String] {
        guard let fm = frontmatter, let block = AutopilotBlock.find(in: fm) else { return [] }
        return Array(fm[block.header..<block.end])
    }

    /// Set fields in the block, touching only their lines: a field whose value is unchanged keeps
    /// its line as written, a missing field gets a line at the end of the block, and a file
    /// without a block gets a complete one at the end of the frontmatter, or, when the changes
    /// only pause or unpause, a minimal one with just those fields (still manual). An invalid
    /// block, or a change that would make it invalid, throws and changes nothing.
    public mutating func setAutopilot(_ changes: [AutopilotChange]) throws {
        var fm = frontmatter ?? []
        guard let block = AutopilotBlock.find(in: fm) else {
            var settings = AutopilotSettings()
            for change in changes {
                if let kind = settings.set(change.field, change.value.onOneLine) {
                    throw AutopilotError.invalidBlock([AutopilotProblem(field: change.field.rawValue, kind: kind)])
                }
            }
            let problems = settings.problems(roles: nil)
            guard problems.isEmpty else { throw AutopilotError.invalidBlock(problems) }
            let pauseFields: Set<AutopilotField> = [.paused, .pausedReason, .pausedAt, .pausedBy]
            let written = !changes.isEmpty && changes.allSatisfy { pauseFields.contains($0.field) }
                ? AutopilotField.allCases.filter { f in changes.contains { $0.field == f } }
                : AutopilotField.allCases
            let lines = ["autopilot:"] + written.map { "  \($0.rawValue): \(YAMLScalar.format(settings[$0]))" }
            let at = fm.lastIndex(where: { !Autopilot.isBlank($0) }).map { $0 + 1 } ?? 0
            fm.insert(contentsOf: lines, at: at)
            frontmatter = fm
            return
        }
        var (settings, problems) = block.settings()
        guard problems.isEmpty else { throw AutopilotError.invalidBlock(problems) }
        var appended: [String] = []
        for change in changes {
            let old = settings
            if let kind = settings.set(change.field, change.value.onOneLine) {
                throw AutopilotError.invalidBlock([AutopilotProblem(field: change.field.rawValue, kind: kind)])
            }
            guard settings[change.field] != old[change.field] else { continue }
            let text = YAMLScalar.format(settings[change.field])
            if let entry = block.entries.last(where: { $0.key == change.field.rawValue }) {
                var line = fm[entry.line]
                line.replaceSubrange(entry.valueRange, with: (entry.valueRange.isEmpty ? " " : "") + text)
                fm[entry.line] = line
            } else {
                appended.removeAll { $0.hasPrefix("\(block.indent)\(change.field.rawValue):") }
                appended.append("\(block.indent)\(change.field.rawValue): \(text)")
            }
        }
        problems = settings.problems(roles: nil)
        guard problems.isEmpty else { throw AutopilotError.invalidBlock(problems) }
        let last = block.entries.last?.line ?? block.header
        fm.insert(contentsOf: appended, at: last + 1)
        frontmatter = fm
    }
}

// MARK: - Global: the `autopilot` key of settings.json

/// The `autopilot` key of the shared settings, defaults filled in.
public struct GlobalAutopilot: Equatable, Sendable {
    public var devRunner: String?
    public var devRunnerUUID: String?
    public var maxParallelSprints = 3
    public var paused = false
    public var pausedReason = ""
    public var pausedAt = ""
    public var pausedBy = ""

    public init() {}

    /// The runner roles these settings define. `dev-runner` is the only one, held by `dev_runner`.
    public var roles: Set<String> { (devRunner ?? "").isEmpty ? [] : ["dev-runner"] }

    public static let fields = ["dev_runner", "dev_runner_uuid", "max_parallel_sprints", "paused", "paused_reason", "paused_at", "paused_by"]
}

public enum GlobalAutopilotStatus: Equatable, Sendable {
    /// No `autopilot` key (or no settings file): autopilot is off everywhere.
    case missing
    case valid(GlobalAutopilot)
    /// Autopilot is off everywhere and the problem is reported.
    case invalid([AutopilotProblem])

    /// The roles a repo's `runner` may name; nil when they cannot be known.
    public var roles: Set<String>? {
        if case .valid(let g) = self { return g.roles }
        return nil
    }

    init(_ json: JSONValue?) {
        guard let json else { self = .missing; return }
        guard case .object(let object) = json else {
            self = .invalid([AutopilotProblem(field: "autopilot", kind: .notAMapping)])
            return
        }
        var g = GlobalAutopilot()
        var problems: [AutopilotProblem] = []
        for key in object.keys.sorted() {
            let value = object[key]!
            func text() -> String? {
                switch value {
                case .null: return ""
                case .string(let s): return s
                default:
                    problems.append(AutopilotProblem(field: key, kind: .wrongType(expected: .string)))
                    return nil
                }
            }
            switch key {
            case "dev_runner": g.devRunner = text()
            case "dev_runner_uuid":
                guard let s = text() else { continue }
                if !s.isEmpty, UUID(uuidString: s) == nil { problems.append(AutopilotProblem(field: key, kind: .notAllowed(s))) }
                g.devRunnerUUID = s
            case "max_parallel_sprints":
                switch value {
                case .null: continue
                case .int(let n) where (1...3).contains(n): g.maxParallelSprints = n
                case .int(let n): problems.append(AutopilotProblem(field: key, kind: .notAllowed(String(n))))
                default: problems.append(AutopilotProblem(field: key, kind: .wrongType(expected: .integer)))
                }
            case "paused":
                switch value {
                case .null: continue
                case .bool(let b): g.paused = b
                default: problems.append(AutopilotProblem(field: key, kind: .wrongType(expected: .boolean)))
                }
            case "paused_reason": g.pausedReason = text() ?? ""
            case "paused_at":
                guard let s = text() else { continue }
                if !s.isEmpty, !Autopilot.isoWithOffset(s) { problems.append(AutopilotProblem(field: key, kind: .notAllowed(s))) }
                g.pausedAt = s
            case "paused_by": g.pausedBy = text() ?? ""
            default: problems.append(AutopilotProblem(field: key, kind: .unknownField))
            }
        }
        self = problems.isEmpty ? .valid(g) : .invalid(problems)
    }
}

extension GlobalAutopilot {
    /// The pause, when every repo is paused.
    public var pause: AutopilotPauseRecord? {
        paused ? AutopilotPauseRecord(reason: pausedReason, at: pausedAt, by: pausedBy) : nil
    }
}

extension SharedSettings {
    /// The `autopilot` key. Tabletop writes it back as it was read; only `setGlobalPause` changes it.
    public var autopilot: GlobalAutopilotStatus { GlobalAutopilotStatus(others["autopilot"]) }

    /// Pause or unpause autopilot everywhere: sets the `autopilot` key's pause fields (only
    /// `paused` to go back) and keeps every other key as read. Without a valid `autopilot` key
    /// autopilot is already off everywhere, so this throws and changes nothing.
    public mutating func setGlobalPause(_ pause: AutopilotPause) throws {
        switch autopilot {
        case .missing: throw AutopilotError.noGlobalSettings
        case .invalid(let problems): throw AutopilotError.invalidBlock(problems)
        case .valid: break
        }
        guard case .object(var object)? = others["autopilot"] else { return }
        switch pause {
        case let .pause(reason, at, by):
            object["paused"] = .bool(true)
            object["paused_reason"] = .string(reason)
            object["paused_at"] = .string(at)
            object["paused_by"] = .string(by)
        case .resume:
            object["paused"] = .bool(false)
        }
        others["autopilot"] = .object(object)
    }
}

// MARK: - YAML, as far as the flat block needs it

/// One value in a flat YAML line: a plain or quoted scalar, or an inline list of scalars.
enum YAMLScalar: Equatable {
    case null
    case string(String)
    case int(Int)
    case bool(Bool)
    case list([YAMLScalar])
    /// Anything else YAML could mean here (a float, a flow mapping, an unclosed quote, …).
    case other

    /// The field's value, nil for "not set", or the type problem.
    func value(for field: AutopilotField) -> Result<AutopilotValue, AutopilotProblem.Kind>? {
        let expected: AutopilotValueType = switch field {
        case .checks: .list
        case .budgetSprintsPerDay: .integer
        case .paused: .boolean
        default: .string
        }
        switch (self, expected) {
        case (.null, _): return nil
        case (.string(let s), .string): return .success(.string(s))
        case (.int(let n), .integer): return .success(.int(n))
        case (.bool(let b), .boolean): return .success(.bool(b))
        case (.list(let items), .list):
            var strings: [String] = []
            for item in items {
                guard case .string(let s) = item else { return .failure(.wrongType(expected: .list)) }
                strings.append(s)
            }
            return .success(.list(strings))
        default: return .failure(.wrongType(expected: expected))
        }
    }

    /// Everything from `start` up to a ` #` comment, trimmed.
    static func stripComment(_ s: Substring) -> Substring {
        var previous: Character = " "
        for i in s.indices {
            if s[i] == "#", previous == " " || previous == "\t" { return s[..<i] }
            previous = s[i]
        }
        return s
    }

    /// The value after the colon in `line`, and the range it takes there (empty, just after the
    /// colon, when there is no value).
    static func parse(_ line: String, from start: String.Index) -> (YAMLScalar, Range<String.Index>) {
        var i = start
        while i < line.endIndex, line[i] == " " || line[i] == "\t" { i = line.index(after: i) }
        guard i < line.endIndex, line[i] != "#" else { return (.null, start..<start) }
        let begin = i
        var end: String.Index
        let scalar: YAMLScalar
        switch line[i] {
        case "\"", "'":
            guard let (s, after) = quoted(line, at: i) else { return (.other, begin..<line.endIndex) }
            scalar = .string(s)
            end = after
        case "[":
            guard let (items, after) = list(line, at: i) else { return (.other, begin..<line.endIndex) }
            scalar = .list(items)
            end = after
        default:
            let text = stripComment(line[i...])
            let trimmed = text.trimmingCharacters(in: .whitespaces)
            end = line.index(i, offsetBy: trimmed.count)
            scalar = plain(trimmed)
        }
        // After a quoted value or a list, only a comment may follow.
        let tail = line[end...]
        if !stripComment(tail).trimmingCharacters(in: .whitespaces).isEmpty { return (.other, begin..<line.endIndex) }
        return (scalar, begin..<end)
    }

    private static func plain(_ s: String) -> YAMLScalar {
        if s.isEmpty || ["~", "null", "Null", "NULL"].contains(s) { return .null }
        if ["true", "True", "TRUE"].contains(s) { return .bool(true) }
        if ["false", "False", "FALSE"].contains(s) { return .bool(false) }
        let unsigned = s.hasPrefix("-") || s.hasPrefix("+") ? s.dropFirst() : Substring(s)
        if !unsigned.isEmpty, unsigned.allSatisfy(\.isASCIIDigit), let n = Int(s) { return .int(n) }
        if Double(s) != nil { return .other }
        if let first = s.first, "{}[]&*!|>%@`\"'".contains(first) { return .other }
        return .string(s)
    }

    /// A quoted scalar at `i`: its text, and the index just after the closing quote.
    private static func quoted(_ line: String, at i: String.Index) -> (String, String.Index)? {
        let quote = line[i]
        var out = ""
        var j = line.index(after: i)
        while j < line.endIndex {
            let c = line[j]
            if quote == "'" {
                if c == "'" {
                    let next = line.index(after: j)
                    if next < line.endIndex, line[next] == "'" { out.append("'"); j = line.index(after: next); continue }
                    return (out, next)
                }
            } else if c == "\\" {
                let next = line.index(after: j)
                guard next < line.endIndex else { return nil }
                switch line[next] {
                case "n": out.append("\n")
                case "t": out.append("\t")
                case "\"": out.append("\"")
                case "\\": out.append("\\")
                case "/": out.append("/")
                default: return nil
                }
                j = line.index(after: next)
                continue
            } else if c == "\"" {
                return (out, line.index(after: j))
            }
            out.append(c)
            j = line.index(after: j)
        }
        return nil
    }

    /// An inline list `[a, "b c"]` at `i`: its items, and the index just after `]`.
    private static func list(_ line: String, at i: String.Index) -> ([YAMLScalar], String.Index)? {
        var items: [YAMLScalar] = []
        var j = line.index(after: i)
        func skipSpace() { while j < line.endIndex, line[j] == " " || line[j] == "\t" { j = line.index(after: j) } }
        skipSpace()
        if j < line.endIndex, line[j] == "]" { return ([], line.index(after: j)) }
        while j < line.endIndex {
            skipSpace()
            guard j < line.endIndex else { return nil }
            if line[j] == "\"" || line[j] == "'" {
                guard let (s, after) = quoted(line, at: j) else { return nil }
                items.append(.string(s))
                j = after
            } else {
                let start = j
                while j < line.endIndex, line[j] != ",", line[j] != "]" { j = line.index(after: j) }
                let text = line[start..<j].trimmingCharacters(in: .whitespaces)
                guard !text.isEmpty, !text.contains("[") else { return nil }
                items.append(plain(text))
            }
            skipSpace()
            guard j < line.endIndex else { return nil }
            if line[j] == "]" { return (items, line.index(after: j)) }
            guard line[j] == "," else { return nil }
            j = line.index(after: j)
        }
        return nil
    }

    /// How a new value is written: plain when it is one simple word YAML cannot misread, double
    /// quoted otherwise; lists inline as `["a", "b"]`.
    static func format(_ value: AutopilotValue) -> String {
        switch value {
        case .int(let n): return String(n)
        case .bool(let b): return b ? "true" : "false"
        case .list(let items): return "[" + items.map(quote).joined(separator: ", ") + "]"
        case .string(let s):
            let safe = s.first.map { $0.isLetter || $0.isNumber } == true
                && s.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "-_./".contains($0)) }
                && plain(s) == .string(s)
            return safe ? s : quote(s)
        }
    }

    private static func quote(_ s: String) -> String {
        var out = "\""
        for c in s {
            switch c {
            case "\\": out += "\\\\"
            case "\"": out += "\\\""
            case "\n": out += "\\n"
            case "\t": out += "\\t"
            default: out.append(c)
            }
        }
        return out + "\""
    }
}

enum Autopilot {
    static func isBlank(_ line: String) -> Bool { line.trimmingCharacters(in: .whitespaces).isEmpty }

    static func isKey(_ s: String) -> Bool {
        guard let first = s.first, first.isLetter || first == "_" else { return false }
        return s.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_" || $0 == "-") }
    }

    static func digits(_ s: Substring) -> Int? {
        guard !s.isEmpty, s.allSatisfy(\.isASCIIDigit) else { return nil }
        return Int(s)
    }

    /// `HH:MM`, 24-hour.
    static func clock(_ s: Substring) -> (Int, Int)? {
        let parts = s.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, parts[0].count == 2, parts[1].count == 2,
              let h = digits(parts[0]), let m = digits(parts[1]), h < 24, m < 60 else { return nil }
        return (h, m)
    }

    /// `HH:MM-HH:MM`.
    static func hours(_ s: String) -> Bool {
        let parts = s.split(separator: "-", omittingEmptySubsequences: false)
        return parts.count == 2 && clock(parts[0]) != nil && clock(parts[1]) != nil
    }

    /// ISO 8601 date and time with an offset (`Z` or `±HH:MM`).
    static func isoWithOffset(_ s: String) -> Bool {
        s.range(of: #"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}:\d{2})$"#, options: .regularExpression) != nil
    }
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
