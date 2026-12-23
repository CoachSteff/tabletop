# Can SourceHut back Tabletop? Feasibility note (B-056)

Checked 2026-12-21 against the official SourceHut docs and the live git.sr.ht schema. No code, no account, no token were used; only public pages were read.

Sources (all official):

- GraphQL conventions: https://man.sr.ht/graphql.md
- OAuth 2.0 and tokens: https://man.sr.ht/meta.sr.ht/oauth.md and https://man.sr.ht/meta.sr.ht/ (section "Personal Access Tokens")
- git.sr.ht manual: https://man.sr.ht/git.sr.ht/ , install guide https://man.sr.ht/git.sr.ht/installation.md , GraphQL pointer https://man.sr.ht/git.sr.ht/graphql.md
- git.sr.ht schema (the file the pointer page links to): https://git.sr.ht/~sircmpwn/git.sr.ht/blob/master/api/graph/schema.graphqls
- SSH-only push: https://man.sr.ht/tutorials/set-up-account-and-git.md
- Instance metadata: https://git.sr.ht/query/api-meta.json

The legacy REST API is gone: `https://git.sr.ht/api/version` answers 404 and man.sr.ht has no REST page for git.sr.ht. GraphQL is the only API.

Tabletop's contract is `RepositoryProvider` in `TabletopKit/Sources/TabletopKit/Repository.swift:153`: `listRepos()`, `readFile(_:path:) -> RemoteFile?` (text + revision), `writeFile(_:path:text:revision:message:) -> String` that throws `RepoError.conflict` when the service has a newer version.

## Short answers

| | Question | Answer |
|---|---|---|
| Q1 | Discover repos with pagination | **Partial** (owned repos only, cursor paging works) |
| Q2 | Tokens, scopes, lifetime | **Partial** (scopes exist; the personal-token docs contradict each other; OAuth is unusable for a native app) |
| Q3 | Read `BACKLOG.md` at HEAD with a revision | **Yes** |
| Q4 | Revision-safe write | **No** (no write API; push is SSH only) |

## Q1. Repository discovery: partial

Query `repositories(cursor: Cursor, filter: Filter): RepositoryCursor` on `Query`, scope `REPOSITORIES:RO`. It returns `results: [Repository!]!` and `cursor: Cursor`; pass the cursor back until it is null. Default page is 25 (https://man.sr.ht/graphql.md, "Cursors"); `Filter { count: Int = 20, search: String }` changes the page size, bounded by the complexity cap of 200 and a 3 s time cap ("Query complexity limits").

The limit: the schema says "in this version of the API, only repositories owned by the authenticated user are returned", and that ACL or group-shared repos are planned, not delivered. Other people's repos are reachable one at a time: `user(username: String!): User` then `User.repositories(cursor, filter)` or `User.repository(name:)`, or `repository(rid: ID!)`. Visibility follows `Repository.access: AccessMode!` (RO / RW) and `visibility` (PUBLIC, UNLISTED, PRIVATE). So "repos I own" lists; "repos shared with me" needs the user to type `~owner/name`.

Identity: a repo is `~username/name` (`User.canonicalName` is `~` plus username), so a `RepoRef` would be `namespace: ["~username"]`, `name: name`, which fits the `provider:host/ns/name` id.

## Q2. Credentials: partial

- **Personal access token**: generated at https://meta.sr.ht/oauth2; used as `Authorization: Bearer <token>` against `POST https://git.sr.ht/query` (https://man.sr.ht/graphql.md, "Authentication strategies" and "Performing GraphQL Queries").
- **Lifetime**: "All personal access tokens expire in 1 year" (https://man.sr.ht/meta.sr.ht/, "Personal Access Tokens"). Tabletop would see `401` after a year with no refresh path.
- **Scopes**: `enum AccessScope { PROFILE, REPOSITORIES, OBJECTS, ACLS }` and `AccessKind { RO, RW }`, written `git.sr.ht/OBJECTS:RO` (https://man.sr.ht/meta.sr.ht/oauth.md, "Access scopes"). Reads need `git.sr.ht/REPOSITORIES:RO` (list) and `git.sr.ht/OBJECTS:RO` (`path`, `HEAD`, blob). `PROFILE:RO` is also needed for `me` and for `Repository.owner`. Limiting to git.sr.ht is therefore expressible in the grant string. Writing, if it ever existed, would be `OBJECTS:RW`.
- **Contradiction I could not settle without an account**: oauth.md says a native app "should ask the user to provide a personal access token" and "inform the user of the grant string which supports only the minimum access level", and graphql.md says users can limit a token's scope. But the meta.sr.ht page says personal tokens "have complete access to your sr.ht account across the sr.ht network". If the second is true, Tabletop would ask users to paste a full-account token into the Keychain. This needs one human look at https://meta.sr.ht/oauth2 (pending access).
- **OAuth 2.0 grants**: "Only confidential clients are supported; public clients are not allowed"; implicit, password and client-credentials grants are not supported (oauth.md, "Constraints"). The doc names the native-app options: a web server component that completes the exchange, or ask for a personal token. Tabletop has no server, and a client secret cannot ship inside an app. OAuth is out. Endpoints for reference: `https://meta.sr.ht/oauth2/authorize`, `https://meta.sr.ht/oauth2/access-token`; `redirect_uri` is prohibited.
- **Token host**: tokens are issued by meta.sr.ht but sent to git.sr.ht. Tabletop's rule "only to the connection's own API base" works if the connection host is `git.sr.ht`, and `CredentialGuard` must allow only that origin.

## Q3. File reads: yes

One query, scope `OBJECTS:RO`:

```graphql
query($name: String!) {
  me {                                   # or user(username:) { ... }
    repository(name: $name) {
      HEAD { name target }               # Reference: refs/heads/..., commit id
      path(revspec: "HEAD", path: "BACKLOG.md") {
        id                               # TreeEntry id
        object { id type ... on TextBlob { text size content } }
      }
    }
  }
}
```

`Repository.path(revspec: String = "HEAD", path: String!): TreeEntry` returns null when the file does not exist, which maps to `readFile -> nil`. The blob `id` (`Object.id`, the git blob sha) is the same kind of revision as GitHub's blob sha, so `RemoteFile.revision` fits. `TextBlob.text` returns "up to 128 KiB"; larger files need `TextBlob.content: URL!`, which must be fetched with the same Authorization header and may point elsewhere, so the host guard must check it. A BACKLOG.md of 128 KiB is far above typical use. A binary file would be a `BinaryBlob` (error case).

## Q4. Revision-safe writes: no

The `Mutation` type has only: `createRepository`, `updateRepository`, `deleteRepository`, `updateACL`, `deleteACL`, `createDeployKey`, `deleteDeployKey`, `uploadArtifact`, `deleteArtifact`, webhook create/delete, and internal `deleteUser` / `deliverGitHook`. There is no create-commit, no put-file, no update-ref mutation, so no compare-and-swap on a branch tip through the API. `uploadArtifact` attaches a file to a tag; it does not change the tree.

Writing is therefore only `git push`:

- HTTPS push is not offered. The install guide's web-server config routes only `HEAD|info/refs|objects/info/.*|git-upload-pack` to `git.sr.ht-http-clone`, i.e. fetch/clone only (installation.md, "HTTP(S) Cloning"). The tutorial states it directly: "sr.ht does not support pushing to git repositories over HTTPS with a username+password — SSH keys are mandatory" (set-up-account-and-git.md). No document describes token-authenticated HTTPS push.
- So a write needs the full git stack inside the app: clone or fetch, make a commit, push over SSH to `git@git.sr.ht`. That means an embedded git client plus SSH transport (for example libgit2 with libssh2: a new native dependency on both macOS and iOS, none exists today), an SSH key pair generated or imported and stored in the Keychain, the public key uploaded by the user (account SSH key on meta.sr.ht, or a per-repo deploy key through `createDeployKey(repo: ID!, mode: AccessMode!, key: String!)` which needs `ACLS:RW`), and host key pinning (git.sr.ht publishes ed25519/ecdsa/rsa keys in its manual). On iOS there is no `git` binary to shell out to, and the macOS sandbox would need network client entitlements plus its own key handling.
- Conflict semantics would come from git itself: a push that is not a fast-forward is rejected, which maps to `RepoError.conflict`. But the blob id of `BACKLOG.md` can be unchanged while the branch tip moved, so the adapter would fetch, compare the blob id with the revision it was read at, rebase, then push, and retry on rejection. That is a git workflow with local state, not a single request.
- Etiquette limit: "limit your git operations to once per minute" for automated use and set `GIT_HTTP_USER_AGENT` (git.sr.ht manual, "Automated use to git operations"). A save-on-edit app can break that. This is a request, not an enforced limit, but it signals intent.

## What Tabletop would lose against `RepositoryProvider`

| Method / behaviour | On SourceHut |
|---|---|
| `connection` / `RepoRef` ids | Fine: `sourcehut`, host `git.sr.ht`, namespace `~user`. Two hosts per instance (meta for tokens, git for API) |
| `listRepos()` | Owned repos only; shared and collaborator repos need manual `~owner/name` entry; paged 25 at a time |
| `readFile(_:path:)` | Full: `path(revspec:"HEAD", path:)`, blob id as revision; large file needs the `content` URL |
| `writeFile(...)` | Missing: no API; SSH push via embedded git only |
| `RepoError.conflict` | Only via rejected non-fast-forward push |
| `RepoError.unauthorized` | Token expires after 1 year, no refresh |
| `RepoError.rateLimited` | No documented HTTP rate limit for GraphQL; complexity 200 and 3 s caps; once-per-minute git etiquette |
| Token hygiene | Possibly full-account personal token (unverified); OAuth unusable |
| Error text | none: since B-054 `RepoError` texts name the connection's own service |

## Self-hosted sr.ht differences

- Instance metadata is `GET <git host>/query/api-meta.json` (returns `scopes` and `webhook-pubkey`); GraphQL `version { features { artifacts codeSearch } settings { sshUser } }` exposes optional features and the SSH user, which is not always `git`.
- Each service has its own origin (`meta.example.org`, `git.example.org`), so the `Connection.host` for git and the token host differ; the "connection host + optional subpath" form in `Repository.swift` assumes one.
- HTTP clone is optional on self-hosted installs (the operator must add the fcgi block), so read via git cannot be assumed; the GraphQL read path (Q3) does not depend on it.
- Operators may change complexity and time caps ("some services permit more"), set closed registration, and run a different API version (`version { major minor patch deprecationDate }`).
- Self-signed or private-CA certificates are common; an https-only rule must not be loosened to cope.

## Recommendation

**Do not build.**

Reason: Tabletop's core job is saving `BACKLOG.md`, and SourceHut offers no API write and no HTTPS push, so supporting it means embedding a git client with SSH keys on both platforms (plus a possibly full-account personal token), far beyond one adapter's scope.

Revisit only if git.sr.ht's GraphQL `Mutation` gains a commit or put-file operation (watch `api/graph/schema.graphqls`).

## Decision

Do not build a SourceHut adapter (Steff, 21 Dec 2026, B-056). Revisit only if SourceHut adds a way to save files over its API.
