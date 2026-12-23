import Foundation

/// Which "Needs you" questions deserve a notification (B-036): only the ones that were not waiting
/// at the last check. The questions seen are kept by repo id and item id, so a relaunch remembers them.
public struct NeedsYouNotifier: Equatable, Sendable {
    /// How often the app checks the followed repos while the setting is on.
    public static let interval: TimeInterval = 5 * 60
    /// The key of the seen set in UserDefaults. It is removed when notifications are switched off.
    public static let seenKey = "needsYouSeen"

    /// `repo id#item id` of every question waiting at the last check.
    public private(set) var seen: Set<String>
    /// Ids of the repos checked at least once since switching on. A repo checked for the first time,
    /// newly followed or slow to load, counts what waits in it as seen, as switching on does.
    public private(set) var known: Set<String>
    /// When the last check ran; nil until the first one.
    public private(set) var lastCheck: Date?

    public init(seen: Set<String> = [], known: Set<String> = [], lastCheck: Date? = nil) {
        self.seen = seen
        self.known = known
        self.lastCheck = lastCheck
    }

    /// Switching on: everything already waiting in the checked repos counts as seen, so nothing floods in.
    public static func baseline(_ current: [WaitingQuestion], checked: Set<RepoRef>, at now: Date) -> NeedsYouNotifier {
        var n = NeedsYouNotifier()
        _ = n.update(current, checked: checked, at: now)
        return n
    }

    /// Whether a check is due at `now`: the first one at once, then every `interval`.
    public func isDue(at now: Date, interval: TimeInterval = interval) -> Bool {
        guard let lastCheck else { return true }
        return now.timeIntervalSince(lastCheck) >= interval
    }

    /// When the next check is due.
    public func nextCheck(after now: Date, interval: TimeInterval = interval) -> Date {
        guard let lastCheck else { return now }
        return max(now, lastCheck.addingTimeInterval(interval))
    }

    /// Takes in what waits now and returns the questions to notify, in the order given.
    /// - Parameter checked: the repos whose backlog was read. A repo that failed to load keeps
    ///   what was seen in it, so its questions do not come back as new once it loads again.
    ///   A question that left "Needs you" is forgotten, so it notifies again when it returns.
    public mutating func update(_ current: [WaitingQuestion], checked: Set<RepoRef>, at now: Date) -> [WaitingQuestion] {
        let checkedIDs = Set(checked.map(\.id))
        let inChecked = current.filter { checkedIDs.contains($0.repo.id) }
        let fresh = inChecked.filter { known.contains($0.repo.id) && !seen.contains($0.id) }
        let kept = seen.filter { key in
            guard let hash = key.lastIndex(of: "#") else { return false }
            return !checkedIDs.contains(String(key[..<hash]))
        }
        seen = kept.union(inChecked.map(\.id))
        known.formUnion(checkedIDs)
        lastCheck = now
        return fresh
    }

    /// Forgets which repos were checked, so the next check counts what waits in them as seen (B-151).
    public mutating func rebaseline() {
        known = []
    }

    // MARK: Kept on this device

    /// The seen set as last saved, or nil when notifications are off (nothing saved).
    public static func load(from defaults: UserDefaults) -> NeedsYouNotifier? {
        guard let keys = defaults.stringArray(forKey: seenKey) else { return nil }
        // One list: repo ids, then question keys, which are the ones with a `#`.
        return NeedsYouNotifier(seen: Set(keys.filter { $0.contains("#") }), known: Set(keys.filter { !$0.contains("#") }))
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(known.sorted() + seen.sorted(), forKey: Self.seenKey)
    }

    /// Switching off leaves nothing behind.
    public static func forget(in defaults: UserDefaults) {
        defaults.removeObject(forKey: seenKey)
    }

    // MARK: Notification content

    /// The notification's identifier, also how it is found again to remove it.
    public static func identifier(_ q: WaitingQuestion) -> String { "needs-you:\(q.id)" }

    /// The keys a click hands back to open the item.
    public static let repoInfoKey = "repo"
    public static let itemInfoKey = "item"

    public static func userInfo(_ q: WaitingQuestion) -> [String: String] {
        [repoInfoKey: q.repo.id, itemInfoKey: q.itemID]
    }

    /// The repo and item a notification's userInfo points at, or nil when it is not ours.
    public static func target(_ userInfo: [AnyHashable: Any]) -> (repo: RepoRef, itemID: String)? {
        guard let id = userInfo[repoInfoKey] as? String, let repo = RepoRef(id: id),
              let item = userInfo[itemInfoKey] as? String, !item.isEmpty else { return nil }
        return (repo, item)
    }

    /// Title: the repo and the item; body: the question.
    public static func title(_ q: WaitingQuestion) -> String { "\(q.repo.name): \(q.itemID) \(q.title)" }
}

/// Where notifications go: the system's notification center in the app, a recorder in tests.
@MainActor
public protocol NeedsYouPoster: AnyObject {
    func post(_ question: WaitingQuestion)
    /// Removes every pending and delivered Tabletop notification.
    func removeAll()
}

/// The setting "Notify me when something needs me" and what it switches (B-036): on, it takes
/// the baseline and checks every `interval`; off, it removes the notifications and every key it kept.
@MainActor
public final class NeedsYouSwitch {
    /// The setting's key in UserDefaults; it is removed, not set to false, when switched off.
    public static let settingKey = "notifyNeedsYou"

    private let defaults: UserDefaults
    private let poster: NeedsYouPoster
    private let interval: TimeInterval
    public private(set) var notifier: NeedsYouNotifier?

    public init(defaults: UserDefaults, poster: NeedsYouPoster, interval: TimeInterval = NeedsYouNotifier.interval) {
        self.defaults = defaults
        self.poster = poster
        self.interval = interval
        if defaults.bool(forKey: Self.settingKey) {
            notifier = NeedsYouNotifier.load(from: defaults) ?? NeedsYouNotifier()
        }
    }

    public var isOn: Bool { notifier != nil }

    /// Everything waiting in `checked` now counts as seen.
    public func switchOn(_ current: [WaitingQuestion], checked: Set<RepoRef>, at now: Date) {
        let n = NeedsYouNotifier.baseline(current, checked: checked, at: now)
        notifier = n
        defaults.set(true, forKey: Self.settingKey)
        n.save(to: defaults)
    }

    public func switchOff() {
        notifier = nil
        defaults.removeObject(forKey: Self.settingKey)
        NeedsYouNotifier.forget(in: defaults)
        poster.removeAll()
    }

    /// "Your name" changed, so other questions wait on it: the next check counts them as seen instead of
    /// notifying each one (B-151). Matching ignores case and outer spaces, so a change of only those is none.
    public func nameChanged(from old: String, to new: String) {
        let old = old.trimmingCharacters(in: .whitespacesAndNewlines)
        let new = new.trimmingCharacters(in: .whitespacesAndNewlines)
        guard old.caseInsensitiveCompare(new) != .orderedSame, var n = notifier else { return }
        n.rebaseline()
        notifier = n
        n.save(to: defaults)
    }

    /// When the next check is due, or nil when switched off: the app's timer stops on nil.
    public func nextCheck(after now: Date) -> Date? {
        notifier?.nextCheck(after: now, interval: interval)
    }

    /// Posts one notification per new question and keeps the seen set. Returns what it posted.
    @discardableResult
    public func check(_ current: [WaitingQuestion], checked: Set<RepoRef>, at now: Date) -> [WaitingQuestion] {
        guard var n = notifier else { return [] }
        let fresh = n.update(current, checked: checked, at: now)
        notifier = n
        n.save(to: defaults)
        fresh.forEach(poster.post)
        return fresh
    }
}
