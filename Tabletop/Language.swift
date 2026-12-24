import SwiftUI
import TabletopKit

/// The language chosen in Settings. System follows the device when it speaks one of ours.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system, en, nl, fr

    static let storageKey = "language"
    static let supported = ["en", "nl", "fr"]

    var id: String { rawValue }

    /// The language code the app speaks for this choice.
    var code: String {
        guard self == .system else { return rawValue }
        let device = Locale.preferredLanguages.first.flatMap { Locale(identifier: $0).language.languageCode?.identifier }
        return device.flatMap { Self.supported.contains($0) ? $0 : nil } ?? "en"
    }

    /// The chosen language with the device's region, so numbers keep their local look.
    var locale: Locale {
        Locale(identifier: Locale.current.region.map { "\(code)_\($0.identifier)" } ?? code)
    }
}

/// Speaks the chosen language to every view below it, and switches the moment it changes.
struct AppLanguageModifier: ViewModifier {
    @AppStorage(AppLanguage.storageKey, store: .app) private var language = AppLanguage.system

    func body(content: Content) -> some View {
        content.environment(\.locale, language.locale)
    }
}

extension View {
    func appLanguage() -> some View { modifier(AppLanguageModifier()) }
}

extension Locale {
    /// The app's compiled strings in this locale's language: text built in code looks itself up
    /// here, so it follows the choice in Settings instead of the device.
    var strings: Bundle {
        let code = language.languageCode?.identifier ?? "en"
        return Bundle.main.path(forResource: code, ofType: "lproj").flatMap(Bundle.init(path:)) ?? .main
    }

    func text(_ value: String.LocalizationValue) -> String {
        String(localized: value, bundle: strings, locale: self)
    }
}

/// Text the model makes now and a view shows later, worded in the language of the moment it is shown.
struct AppText {
    private let make: (Locale) -> String

    init(_ make: @escaping (Locale) -> String) { self.make = make }

    func callAsFunction(_ locale: Locale) -> String { make(locale) }

    /// Words from elsewhere, such as an answer from GitHub, shown as they came.
    static func verbatim(_ text: String) -> AppText { AppText { _ in text } }

    /// The rule a backlog edit broke or what went wrong with GitHub, in the app's language.
    /// Errors from a repo name the service it is on; github.com keeps the texts it always had.
    static func error(_ error: any Error, on connection: Connection = .gitHub) -> AppText {
        AppText { l in
            switch error {
            case let e as BacklogRuleError:
                switch e {
                case .noSuchItem(let id): l.text("\(id) is not in the backlog.")
                case .needsDoneWhen(let id): l.text("\(id) needs a 'Done when' or an acceptance criterion before it can be Ready or Doing.")
                case .needsWaitingOn(let id): l.text("\(id) needs a 'Waiting on' question before it can be Blocked.")
                case .needsEvidence(let id): l.text("\(id) can only be closed with evidence.")
                case .needsReason(let id): l.text("Dropping \(id) needs a reason.")
                case .needsAnswer(let id): l.text("Write an answer for \(id) first.")
                case .notBlocked(let id): l.text("\(id) is not waiting on an answer.")
                case .notWaitingOnYou(let id): l.text("\(id) is no longer waiting on you for an answer.")
                case .questionNotBlocked(let id): l.text("\(id) is no longer Blocked, so your question can no longer be saved.")
                case .useDoneOrDrop(let id): l.text("Use Done or Drop to close \(id).")
                case .itemClosed(let id): l.text("\(id) is closed and can no longer change.")
                case .inSprint(let id): l.text("\(id) is in a sprint: the sprint lead closes it.")
                case .emptyTitle: l.text("A title cannot be empty.")
                case .fileExists: l.text("This repo already has a backlog.")
                case .dependsOnItself(let id): l.text("\(id) cannot depend on itself.")
                case .useDependencies(let id): l.text("What \(id) depends on can only be set as a list of item IDs.")
                case .useChecklist(let id): l.text("The checklists of \(id) can only be changed line by line.")
                case .noSuchCriterion(let id, let text): l.text("The checklist line \"\(text)\" of \(id) has changed or is gone.")
                case .emptyCriterion(let id): l.text("A checklist line of \(id) cannot be empty. Remove the line instead.")
                case .needsFormatVersion: l.text("This backlog needs a format version before this can be added.")
                case .newerFormat: l.text("This backlog was made for a newer version of Tabletop, so it cannot be changed here. Update Tabletop.")
                case .newFormatOff: l.text("This version of Tabletop does not write the new backlog format yet.")
                }
            case let e as RepoError where connection.provider != .github:
                e.text(l, on: connection.service, host: connection.host)
            case let e as RepoError:
                switch e {
                case .noToken: l.text("Add a GitHub token in Settings first.")
                case .unauthorized: l.text("GitHub did not accept your token. It may have expired, been revoked or mistyped. Add a new one in Settings.")
                case .notFound: l.text("Not found on GitHub, or the token has no access to it.")
                case .conflict: l.text("The file changed on GitHub since it was loaded.")
                case .rateLimited: l.text("GitHub is asking the app to slow down. Wait a minute, then try again.")
                case .http(let code, let message): l.text("GitHub answered \(code): \(message)")
                case .badResponse: l.text("GitHub sent an answer the app could not read.")
                case .wrongHost: l.text("Tabletop refused to send a token to a server it does not belong to.")
                case .unsupported(let connection): l.text("This version of Tabletop cannot open repos on \(connection.host) yet.")
                case .untrustedCertificate(let host): l.text("The certificate of \(host) could not be verified, so Tabletop sent nothing to it.")
                case .tooLarge, .unsupportedVersion: e.text(l, on: "GitHub", host: "github.com")
                }
            case let e as ServerAddressError:
                switch e {
                case .invalid: l.text("That is not a server address Tabletop can use. Type it like https://codeberg.org.")
                case .notHTTPS: l.text("Tabletop only connects over https, so your token never travels unencrypted. Use the server's https address.")
                case .noHost: l.text("The address needs a server name after https://, such as codeberg.org.")
                case .credentials: l.text("Leave the user name and password out of the address: the token is all Tabletop needs.")
                case .query: l.text("Leave out the part from the ? onwards: the address ends at the server name or its subpath.")
                case .fragment: l.text("Leave out the part from the # onwards: the address ends at the server name or its subpath.")
                }
            case let e as SettingsRepoError:
                switch e {
                case .notPrivate(let repo): l.text("\(repo) is not a private repo, so Tabletop does not write your list of followed repos there. Pick a private settings repo.")
                case .visibilityUnknown(let repo): l.text("Tabletop could not tell whether \(repo) is private, so it did not write your list of followed repos there.")
                }
            case let e as SharedSettingsError:
                switch e {
                case .unreadable: l.text("The settings file is not valid JSON, so it was left as it is.")
                case .badRepos: l.text("The settings file has a 'repos' entry that is not a list of repo names, so it was left as it is.")
                }
            case let e as AutopilotError:
                switch e {
                case .invalidBlock(let problems):
                    l.text("The autopilot settings in BACKLOG.md are not valid, so they were left as they are: \(problems.map { $0.text(l) }.joined(separator: "; "))")
                case .noGlobalSettings: l.text("The shared settings have no autopilot settings, so autopilot is off everywhere.")
                }
            case let e where isDeviceOffline(e): l.text("This device has no internet connection. Connect it, then try again.")
            case let e where isServiceUnreachable(e): l.text("\(connection.service) could not be reached. It may be down or slow to answer. Try again in a moment.")
            default:
                error.localizedDescription
            }
        }
    }
}

extension RepoError {
    /// The texts for a repo on a service other than GitHub, naming that service.
    func text(_ l: Locale, on s: String, host: String) -> String {
        switch self {
        case .noToken: l.text("Add a \(s) token in Settings first.")
        case .unauthorized: l.text("\(s) did not accept your token. It may have expired, been revoked or mistyped. Add a new one in Settings.")
        case .notFound: l.text("Not found on \(s), or the token has no access to it.")
        case .conflict: l.text("The file changed on \(s) since it was loaded.")
        case .rateLimited: l.text("\(s) is asking the app to slow down. Wait a minute, then try again.")
        case .http(let code, let message): l.text("\(s) answered \(code): \(message)")
        case .badResponse: l.text("\(s) sent an answer the app could not read.")
        case .tooLarge: l.text("This file is too large to save on \(s). Your changes are still here.")
        case .wrongHost: l.text("Tabletop refused to send a token to a server it does not belong to.")
        case .unsupported(let connection): l.text("This version of Tabletop cannot open repos on \(connection.host) yet.")
        case .untrustedCertificate(let certificateHost): l.text("The certificate of \(certificateHost) could not be verified, so Tabletop sent nothing to it.")
        case .unsupportedVersion(let found, let minimum): l.text("\(host) runs version \(found). Tabletop needs Forgejo \(minimum) or newer.")
        }
    }
}

extension BacklogWarning {
    func text(_ l: Locale) -> String {
        switch self {
        case .tooManyP1(let n): l.text("\(n) items are P1. At most three: if everything is urgent, nothing is.")
        case .unchecked(let ids): l.text("\(ids.joined(separator: ", ")) in Open or Blocked without a Checked date.")
        }
    }
}

extension Density {
    var title: LocalizedStringKey {
        switch self {
        case .compact: "Compact"
        case .normal: "Normal"
        case .spacious: "Spacious"
        }
    }
}
