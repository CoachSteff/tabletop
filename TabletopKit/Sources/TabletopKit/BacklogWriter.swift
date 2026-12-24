/// Writes a board's edits, and tells a file that changed from one that is gone (B-136)
/// and from a repo the token can no longer see (B-181).
public struct BacklogWriter: Sendable {
    public enum Outcome: Sendable {
        /// Written; the file's new revision.
        case saved(String)
        /// Nothing was written: the file holds something else now, to merge with.
        case changed(RemoteFile)
        /// Nothing was written: there is no file.
        case gone
        /// Nothing was written: the token cannot see the repo.
        case hidden
    }

    let provider: any RepositoryProvider

    public init(_ provider: any RepositoryProvider) { self.provider = provider }

    /// An ordinary save, over the version the edits started from. It never goes out for a file known to be gone.
    public func save(_ session: EditSession, to repo: RepoRef) async throws -> Outcome {
        guard !session.fileIsGone else { return session.repoIsHidden ? .hidden : .gone }
        do {
            return .saved(try await provider.writeFile(repo, path: BacklogLoader.path, text: session.current.text,
                                                       revision: session.baseSHA, message: session.commitMessage))
        } catch RepoError.conflict {
            guard session.baseSHA != nil else {
                if let file = try await provider.readFile(repo, path: BacklogLoader.path) { return .changed(file) }
                throw RepoError.conflict
            }
            switch try await BacklogLoader(provider).reread(repo) {
            case .file(let file): return .changed(file)
            case .gone: return .gone
            case .hidden: return .hidden
            }
        } catch let error as RepoError where session.baseSHA != nil && Self.mayMeanGone(error) {
            // Services differ in what they answer for a file that is not there, so the file itself decides.
            let file: RemoteFile?
            do {
                file = try await provider.readFile(repo, path: BacklogLoader.path)
            } catch RepoError.notFound {
                file = nil
            } catch _ {
                throw error
            }
            guard file == nil else { throw error }
            return try await BacklogLoader(provider).repoIsHidden(repo) ? .hidden : .gone
        }
    }

    /// Writes the board as shown, unsaved edits included, as a new file. Never over a file that came back meanwhile:
    /// without a revision a service only creates.
    public func putBack(_ session: EditSession, in repo: RepoRef) async throws -> Outcome {
        do {
            return .saved(try await provider.writeFile(repo, path: BacklogLoader.path, text: session.current.text,
                                                       revision: nil, message: session.putBackMessage))
        } catch RepoError.conflict {
            guard let file = try await provider.readFile(repo, path: BacklogLoader.path) else { throw RepoError.conflict }
            return .changed(file)
        } catch RepoError.notFound {
            guard try await BacklogLoader(provider).repoIsHidden(repo) else { throw RepoError.notFound }
            return .hidden
        }
    }

    private static func mayMeanGone(_ error: RepoError) -> Bool {
        switch error {
        case .notFound, .badResponse, .http: true
        default: false
        }
    }
}
