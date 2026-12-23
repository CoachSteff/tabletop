import SwiftUI
import TabletopKit

/// An item to open from outside its backlog, such as a notification (B-036).
struct ItemTarget: Equatable {
    var repo: RepoRef
    var itemID: String
}

extension AppModel {
    /// Shows that repo's backlog; its BacklogList opens the item when it sees `openItem`.
    func open(_ target: ItemTarget) {
        showWaiting = false
        showAutopilot = false
        selection = target.repo
        openItem = target
    }
}

#if os(macOS)
import UserNotifications

/// While the Mac app runs and the setting is on: one local notification per new "Needs you" question,
/// checked every five minutes. A click opens the item. The rules are in NeedsYouSwitch.
@MainActor
final class NeedsYouNotifications: NSObject, UNUserNotificationCenterDelegate, NeedsYouPoster {
    static let shared = NeedsYouNotifications()

    private weak var model: AppModel?
    private lazy var setting = NeedsYouSwitch(defaults: .app, poster: self)
    private var timer: Task<Void, Never>?
    private var center: UNUserNotificationCenter { .current() }

    /// At launch: listens for clicks, and starts checking when the setting was left on.
    func attach(_ model: AppModel) {
        self.model = model
        center.delegate = self
        if setting.isOn { startTimer() }
        #if DEBUG
        demoNotify()
        #endif
    }

    func setOn(_ on: Bool) {
        guard on != setting.isOn, let model else { return }
        if on {
            setting.switchOn(model.autopilotOverview().needsYou, checked: loaded(model), at: Date())
            Task { _ = try? await center.requestAuthorization(options: [.alert, .sound]) }
            startTimer()
        } else {
            timer?.cancel()
            timer = nil
            setting.switchOff()
        }
    }

    func nameChanged(from old: String, to new: String) {
        setting.nameChanged(from: old, to: new)
    }

    /// Whether macOS lets Tabletop show notifications: nil until Steff answered the system's question.
    func allowed() async -> Bool? {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: nil
        case .denied: false
        default: true
        }
    }

    private func loaded(_ model: AppModel) -> Set<RepoRef> {
        Set(model.followed.filter { model.session($0) != nil })
    }

    private func startTimer() {
        timer?.cancel()
        timer = Task { [weak self] in
            while let self, let next = self.setting.nextCheck(after: Date()) {
                try? await Task.sleep(for: .seconds(max(1, next.timeIntervalSinceNow)))
                guard !Task.isCancelled else { return }
                await self.check()
            }
        }
    }

    /// Reloads the backlogs as coming to the front does, then posts what is new.
    func check() async {
        guard let model, setting.isOn, !model.sample else { return }
        await model.refresh()
        setting.check(model.autopilotOverview().needsYou, checked: loaded(model), at: Date())
    }

    // MARK: NeedsYouPoster

    func post(_ question: WaitingQuestion) {
        let content = UNMutableNotificationContent()
        content.title = NeedsYouNotifier.title(question)
        let language = AppLanguage(rawValue: UserDefaults.app.string(forKey: AppLanguage.storageKey) ?? "") ?? .system
        content.body = question.question.isEmpty ? language.locale.text("Waiting on you") : question.question
        content.userInfo = NeedsYouNotifier.userInfo(question)
        content.threadIdentifier = question.repo.id
        content.sound = .default
        center.add(UNNotificationRequest(identifier: NeedsYouNotifier.identifier(question), content: content, trigger: nil))
    }

    func removeAll() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    // MARK: UNUserNotificationCenterDelegate

    /// Shown also while Tabletop is in front.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let target = NeedsYouNotifier.target(response.notification.request.content.userInfo) else { return }
        await MainActor.run {
            NSApp.activate()
            model?.open(ItemTarget(repo: target.repo, itemID: target.itemID))
        }
    }

    #if DEBUG
    /// With -demo, -demoNotify switches the setting on; once notifications are allowed (macOS reports
    /// "denied" while its question still waits), three seconds later the website's B-004 starts waiting on Steff and a check runs at once,
    /// as the five-minute timer would.
    private func demoNotify() {
        guard ProcessInfo.processInfo.arguments.contains("-demo"),
              ProcessInfo.processInfo.arguments.contains("-demoNotify"), let model else { return }
        setOn(true)
        Task {
            while await allowed() != true { try? await Task.sleep(for: .seconds(2)) }
            try? await Task.sleep(for: .seconds(3))
            let site = RepoRef(owner: "demo", name: "website")
            let text = AppModel.demoSiteBacklog.replacingOccurrences(
                of: "Waiting on: Hans, the signed approvals from the clients.",
                with: "Waiting on: Steff, may the logos go up before Hans has every approval?")
            model.backlogs[site] = .loaded(EditSession(base: BacklogDocument(parsing: text), sha: nil))
            await check()
        }
    }
    #endif
}

/// The Mac-only setting, off by default.
struct NotifySection: View {
    @AppStorage(NeedsYouSwitch.settingKey, store: .app) private var on = false
    @State private var allowed: Bool?

    var body: some View {
        SettingsCard("Needs you", caption: "A notification for each new question waiting on you.") {
        } rows: {
            Toggle("Notify me when something needs me", isOn: Binding(
                get: { on },
                set: { value in
                    NeedsYouNotifications.shared.setOn(value)
                    Task {
                        try? await Task.sleep(for: .seconds(1))
                        allowed = await NeedsYouNotifications.shared.allowed()
                    }
                }))
            Group {
                if on && allowed == false {
                    Text("macOS does not let Tabletop show notifications. Allow them in System Settings, Notifications, Tabletop.")
                } else {
                    Text("While Tabletop is open, it looks every five minutes for new questions waiting on you, and a click opens the item.")
                }
            }
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .task { allowed = await NeedsYouNotifications.shared.allowed() }
    }
}
#endif
