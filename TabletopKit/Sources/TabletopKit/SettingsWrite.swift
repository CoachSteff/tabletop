import Foundation

/// Saving the settings file was given up after a conflict; nothing of this device's change was written.
public struct SettingsWriteStopped: Error {
    /// `RepoError.conflict` when the file kept changing, else why the newer file could not be used.
    public let reason: any Error
}

/// Why the settings file is not written to a repo: it lists the followed repos, private ones included.
public enum SettingsRepoError: Error, Equatable, LocalizedError {
    case notPrivate(repo: String)
    case visibilityUnknown(repo: String)

    public var errorDescription: String? {
        switch self {
        case .notPrivate(let repo): return "\(repo) is not a private repo, so Tabletop does not write your list of followed repos there. Pick a private settings repo."
        case .visibilityUnknown(let repo): return "Tabletop could not tell whether \(repo) is private, so it did not write your list of followed repos there."
        }
    }
}

extension RepositoryProvider {
    /// A provider that cannot tell is never written to.
    public func isPrivate(_ repo: RepoRef) async throws -> Bool { throw SettingsRepoError.visibilityUnknown(repo: repo.fullName) }
}

extension SharedSettings {
    /// The settings repo picked on a device that has none yet.
    public static func defaultRepo(among repos: [RepoRef]) -> RepoRef? {
        repos.first { $0.name == "tabletop-settings" }
    }

    /// How often one save is tried before it is given up.
    public static let maxWrites = 3

    /// Writes nothing unless the service says the repo is private. A repo whose visibility cannot be asked
    /// (offline, rate limit) is not written either, and that error is thrown: offline the write would fail
    /// anyway, and the change stays on this device to be saved after the next read.
    ///
    /// Writes this to the settings file read at `revision`, and returns what was written with its new revision.
    /// After a conflict the newer file is read, `merge` puts this device's change on it (nil: the file is gone)
    /// and that is written instead, `maxWrites` writes in all. A newer file that cannot be read or parsed
    /// ends it at once. Those two throw `SettingsWriteStopped`; any other error of a write or of `merge` is thrown as it is.
    public func write(to repo: RepoRef, with provider: any RepositoryProvider, revision: String?, message: String,
                      merge: @Sendable (SharedSettings?) throws -> SharedSettings) async throws -> (settings: SharedSettings, revision: String) {
        guard try await provider.isPrivate(repo) else { throw SettingsRepoError.notPrivate(repo: repo.fullName) }
        var settings = self, revision = revision
        for attempt in 1...Self.maxWrites {
            do {
                return (settings, try await provider.writeFile(repo, path: Self.path, text: settings.json, revision: revision, message: message))
            } catch RepoError.conflict where attempt < Self.maxWrites {
                let newer: SharedSettings?
                do {
                    let file = try await provider.readFile(repo, path: Self.path)
                    newer = try file.map { try SharedSettings(json: $0.text) }
                    revision = file?.revision
                } catch {
                    throw SettingsWriteStopped(reason: error)
                }
                settings = try merge(newer)
            } catch RepoError.conflict {
                break
            }
        }
        throw SettingsWriteStopped(reason: RepoError.conflict)
    }

    /// Whether a read that found `file` is followed by one save of the followed list (B-107): `mine` holds a
    /// follow or unfollow the file does not. Without a file only a save that failed is tried again, so picking
    /// a settings repo without one writes nothing.
    public static func savesAgain(_ mine: [String], on file: SharedSettings?, saveFailed: Bool) -> Bool {
        (file != nil || saveFailed) && isUnsaved(mine, since: file?.repos ?? [])
    }

    /// The newer file with this device's follows and unfollows since `base` on it; its other keys stay.
    /// Without a file there is nothing to merge with, so this device's list stands.
    public static func following(_ mine: [String], since base: [String], on newer: SharedSettings?) -> SharedSettings {
        guard var settings = newer else { return SharedSettings(repos: mine) }
        settings.repos = merge(base: base, mine: mine, theirs: settings.repos)
        return settings
    }

    /// The newer file with the pause for every repo set on it; its repos and other keys stay.
    public static func pausing(_ pause: AutopilotPause, on newer: SharedSettings?) throws -> SharedSettings {
        var settings = newer ?? SharedSettings()
        try settings.setGlobalPause(pause)
        return settings
    }
}
