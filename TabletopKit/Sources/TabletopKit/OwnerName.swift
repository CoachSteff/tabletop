import Foundation

/// The user's own name from Settings: what `Waiting on:` is matched against (B-146).
public enum OwnerName {
    /// The key in UserDefaults.
    public static let storageKey = "ownerName"
    /// The name the app used before it could be set, and the one in the demo backlogs.
    public static let original = "Steff"

    /// The name to start with. A saved one stays, also when it was emptied. Without one, the Mac takes the first
    /// word of the account's full name, whether or not the app was used there before. iPhone and iPad give no
    /// account name: an install that already follows a repo or holds a token is from before the setting and
    /// keeps the old name, and a fresh one starts empty.
    public static func starting(saved: String?, onMac: Bool, hasRepos: Bool, hasToken: Bool, accountName: String) -> String {
        if let saved { return saved }
        if onMac { return accountName.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? "" }
        return hasRepos || hasToken ? original : ""
    }

    /// The `source:` of an item added in the app.
    public static func source(_ name: String) -> String {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Tabletop" : "\(name) (Tabletop)"
    }
}
