---
title: Backlog — tabletop
project: tabletop
next_id: 60
last_groomed: 2026-12-21
---

## Doing
### B-054 Connect Codeberg repositories  `P2`
- Added: 2026-12-21 · source: Steff (session 261221-ready-beaver)
- Done when: a user can connect to Codeberg with scoped credentials, list accessible repos, follow one and create, open and save BACKLOG.md on its default branch from Mac and iPhone/iPad; fixtures and a disposable Codeberg repo verify missing file, denied writes and stale-revision conflict behaviour.
- Checked: 2026-12-21, waits on B-052; Codeberg docs: https://docs.codeberg.org/.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane B): owns the shared seam (Settings "Add a connection" flow, provider registry in AppModel). `ForgejoClient` (provider `forgejo`, Codeberg = forgejo:codeberg.org, API /api/v1, token only via CredentialGuard, blob sha as revision); ForgejoTests with a named test each for 3+ page pagination, missing file, denied write 403, stale revision -> conflict with no second write, credential never sent to another host incl. redirects, non-https or hostless URL refused, untrusted certificate -> readable error; `grep -rn "serverTrust\|didReceive challenge" TabletopKit Tabletop` empty; error texts name the host, github.com texts unchanged (test); token stored under `token:forgejo:codeberg.org`, github-token untouched, removing a connection removes only its credential (test); followed Codeberg repo stored as `forgejo:codeberg.org/<owner>/<name>` in followed and otherRepos (test); GitHub-only `-demo` screens match main apart from the new Settings section; minimum scopes read:user, write:repository named with doc link; screenshots Mac and iPhone (empty, filled, bad URL; EN plus one NL), NL/FR strings; builds with warning count 1; live: create, open, save and a stale-revision conflict on a disposable Codeberg repo from Mac and iPhone/iPad.
- Started: 2026-12-21
- Sprint: lead 261221-awake-wave · sprint session 261221-strong-ravine (lane B) · worker: 261221-neat-zenith · attempt: 1 · model: claude-opus-5-5 · branch b-054

### B-053 Connect GitLab.com and self-managed GitLab  `P2`
- Added: 2026-12-21 · source: Steff (session 261221-ready-beaver)
- Done when: a user can connect GitLab.com and a supported self-managed HTTPS instance, list accessible projects including nested groups, follow a repo, and create, open and save BACKLOG.md on its default branch from Mac and iPhone/iPad; tests against fixtures and disposable repos cover pagination, missing file, denied writes and a remote change that must not be overwritten.
- Checked: 2026-12-21, waits on B-052; API reference: https://docs.gitlab.com/api/repository_files/.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane B): adapter in TabletopKit in parallel, UI only after B-054 is on main. `GitLabClient` (provider `gitlab`, /api/v4 with optional subpath, Bearer via CredentialGuard, /projects?membership=true to the last page, nested groups -> RepoRef.namespace round-trip, URL-encoded project path; read on default_branch, POST create, PUT update with last_commit_id, changed-file answer -> conflict); GitLabTests with a named test each for pagination 3+ pages, nested groups, missing file, denied write 403, stale write -> conflict with no second write, credential never sent to another host incl. redirects, self-managed subpath, http refused, untrusted certificate -> readable error; lowest supported self-managed version and scope `api` in Settings help with doc link; GitLab kind in the add-connection flow (gitlab.com default or self-managed HTTPS), screenshots Mac and iPhone, NL/FR strings; tests and builds pass, warning count 1; live: create, open, save on gitlab.com from Mac and iPhone/iPad (self-managed live check not possible on this Mac: no container runtime, stays on fixtures).
- Started: 2026-12-21
- Sprint: lead 261221-awake-wave · sprint session 261221-strong-ravine (lane B) · worker: 261221-cool-stag · attempt: 1 · model: claude-opus-5-5 · branch b-053 (phase 1 adapter only, UI after B-054 merges)

### B-056 Check that SourceHut can back Tabletop  `P2`
- Added: 2026-12-21 · source: Steff (session 261221-ready-beaver)
- Done when: SourceHut's official API docs (https://sourcehut.org/, git.sr.ht) are checked and a documented feasibility note confirms repository discovery, credential support, file reads and revision-safe writes (or names the missing capability) before an adapter is scoped.
- Checked: 2026-12-21, Steff confirmed the service is SourceHut (session 261221-agile-moor); waits on B-052 for the adapter itself.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane B): docs/sourcehut-feasibility.md answers repository discovery, credentials (personal access tokens, OAuth2 grants on meta.sr.ht, scopes), reading a file at the default branch, and a revision-safe write (API compare-and-swap or only git push), each yes/partial/no with the official doc link (man.sr.ht, git.sr.ht GraphQL schema) and the exact query or mutation; names what is lost against RepositoryProvider; ends with one recommendation (build, build with limits and which, or do not build); `git diff main --stat` shows only that file.
- Started: 2026-12-21
- Sprint: lead 261221-awake-wave · sprint session 261221-strong-ravine (lane B) · worker: 261221-refined-marsh · attempt: 1 · model: claude-sonnet-5-5 · branch b-056

### B-033 Pause a repo to work by hand, and resume autopilot  `P2`
- Added: 2026-12-11 · source: Steff, autopilot design (session 261211-snug-meadow)
- Done when: a "Work by hand" button per repo writes `paused: manual` with time and device into the frontmatter, a "Back to autopilot" button clears it; a pause written by the dispatcher shows its reason; a global pause switch writes to the settings repo; screenshots Mac and iPhone; `swift test` and builds pass.
- Checked: 2026-12-21, waits on B-032.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane C): after B-032. Follows the spec, not the old wording: `paused` is boolean. "Work by hand" writes in one commit `paused: true`, `paused_reason: "working by hand on <Mac|iPhone|iPad>"`, `paused_at` ISO 8601 with offset, `paused_by: steff`, only those four lines (stub diff); "Back to autopilot" sets `paused: false`, one-line diff, keeps reason/at/by; a dispatcher pause (fixtures) shows reason, time and who in the panel and on the repo row; a global switch writes `autopilot.paused` plus reason/at/by into settings.json with every other key surviving (decoded JSON equal except those fields, stub), disabled with "Autopilot is off everywhere" when there is no `autopilot` key; screenshots Mac and iPhone (-demo) of a hand pause, a dispatcher pause and the global switch; `swift test` and both builds pass.
- Started: 2026-12-21
- Sprint: lead 261221-awake-wave · sprint session 261221-golden-clay (lane C) · worker: 261221-fleet-quasar · attempt: 1 · model: claude-opus-5-5 · branch b-033 (also: the autopilot panel opens with no field focused)

### B-034 Add an Autopilot view across all followed repos  `P2`
- Added: 2026-12-11 · source: Steff, autopilot design (session 261211-snug-meadow)
- Done when: one view lists, across followed repos, "Needs you" first (Blocked items waiting on Steff), then running sprints (Doing items with a `Sprint:` line), recently closed, and each repo's budget state ("budget reached, resumes tomorrow"); counts match the BACKLOG.md files on GitHub for a test set of three repos; the iPhone tab shows the "Needs you" count as a badge; screenshots Mac and iPhone; `swift test` and builds pass.
- Checked: 2026-12-21, waits on B-032.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane C): after B-032. One view: "Needs you" (reuses WaitingOnMe.gather), "Running" (Doing items with a `Sprint:` line, grouped by sprint id), "Recently closed" (Done within 7 days), and per repo its state: manual, paused (reason), budget 0, outside budget_hours ("resumes at 08:00"), or "budget reached, resumes tomorrow"; counts computed in TabletopKit and tested against three real BACKLOG.md files fetched read-only into fixtures (CoachSteff/tabletop plus two other followed repos), each asserted against an independent grep/awk count; Needs-you badge on the Autopilot entry on iPhone and Mac; screenshots Mac and iPhone in -demo with every section filled; `swift test` and both builds pass.
- Started: 2026-12-21
- Sprint: lead 261221-awake-wave · sprint session 261221-golden-clay (lane C) · worker: 261221-ready-harbor · attempt: 1 · model: claude-opus-5-5 · branch b-034

## Ready
### B-055 Connect self-hosted Forgejo repositories  `P2`
- Added: 2026-12-21 · source: Steff, self-hosted providers (session 261221-ready-beaver)
- Done when: a user can enter a trusted HTTPS base URL for a supported Forgejo release, including a deployment under a subpath, and follow, open and save BACKLOG.md independently of Codeberg; tests verify overlapping repo names stay distinct, invalid URLs or untrusted certificates show a useful error without bypassing certificate checks, and stale saves do not overwrite newer commits.
- Checked: 2026-12-21, waits on the Forgejo-compatible adapter from B-054; API reference: https://forgejo.org/docs/latest/user/api-usage/.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane B): starts after B-054 merges, reuses ForgejoClient. Base URL parser: https only, normalised host/port/subpath, distinct messages for http, missing host, query, fragment (tests); subpath API at https://host/sub/api/v1, id `forgejo:host%2Fsub/owner/name`, round trip and request URLs tested; same owner/name on codeberg.org and a self-hosted host keep distinct ids and Keychain accounts, both followable (test); GET /api/v1/version checked on add, below the stated minimum refused (test), minimum and doc link in Settings help; untrusted certificate gives a useful error and the no-bypass grep stays empty; stale saves never overwrite (test); screenshots of subpath URL, http error and certificate error on Mac and iPhone, NL/FR strings; tests and builds pass; live: against a local Forgejo 17.0.4 (Homebrew `forgejo`, 127.0.0.1 ports 4170-4172, approved by Steff 2026-12-21), removed after the sprint.

### B-035 Answer a blocked question from Tabletop  `P2`
- Added: 2026-12-11 · source: Steff, autopilot design (session 261211-snug-meadow)
- Done when: on a Blocked item waiting on Steff, an answer field writes `Answer: <date> <text>` under the item and moves it to Ready in one commit; the item's other lines are unchanged (git diff); `swift test` and builds pass.
- Checked: 2026-12-21, waits on B-034.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane C): after B-034. On a Blocked item waiting on Steff (item view and Needs-you list) an answer field adds `- Answer: <YYYY-MM-DD> <text>` right after `Waiting on:` and moves the item to the top of Ready in one commit "backlog: answer <ID>"; a test shows only the moved block and the added line differ, Waiting on kept, no Promoted marker; revision-checked save, a remote change in between takes the conflict path (stub); empty answer refused; `swift test` and both builds pass.

### B-036 Notify Steff on the Mac when something needs her  `P3`
- Added: 2026-12-11 · source: Steff, autopilot design (session 261211-snug-meadow)
- Done when: while the Mac app runs it checks followed repos every 5 minutes and posts one macOS notification per newly blocked item (no repeats for the same item), clicking it opens that item; no paid-account entitlement needed; verified with a test repo; builds pass.
- Checked: 2026-12-21, waits on B-034. iPhone gets the badge only (free account, no remote push).
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane C): after B-034. Mac-only setting "Notify me when something needs me", off by default; while on, checks followed repos every 5 minutes and posts one local UNUserNotificationCenter notification per newly blocked Needs-you item, no paid entitlement or push capability; seen set keyed by repo id + item id, persisted, items already waiting at switch-on count as seen; kit tests with injected clock: notifies once, never again, again after leaving and re-entering Blocked; switching off stops the timer and removes pending and delivered notifications and the seen set (test and prefs check); clicking opens that repo and item, verified live with a Debug-only hook (no real write); the permission dialog is answered by Steff, never by CGEvent; Mac and iOS builds pass, iOS unchanged.

## Open
## Blocked
### B-041 Make the iOS and Mac builds App Store ready  `P1`
- Added: 2026-12-21 · source: Steff, release readiness (session 261215-rapid-gold)
- Done when: the app declares `ITSAppUsesNonExemptEncryption = NO` and ships a PrivacyInfo.xcprivacy (no tracking, UserDefaults reason CA92.1); one script archives iOS and macOS and exports both with method app-store-connect, signed "Apple Distribution: CS Workx (BE)"; build number rises per upload; the same script uploads with `--upload` once the App Store Connect record exists.
- Notes: 2026-12-21 checked: `bash scripts/release-app-store.sh` exports Tabletop.pkg (macOS) and Tabletop.ipa (iOS), both signed "Apple Distribution: CS Workx (BE)", ITSAppUsesNonExemptEncryption false, PrivacyInfo.xcprivacy in the bundle, build number a timestamp (202612210836). Left: `--upload`, which needs the App Store Connect record (B-042).

- Waiting on: Steff, holding off on the App Store until she is fully satisfied with the functionality (21 Dec 2026); then the App Store Connect record.
- Checked: 2026-12-21, sprint 261221-wide-cove groom.

### B-042 Put Tabletop on TestFlight for iPhone and Mac  `P1`
- Added: 2026-12-21 · source: Steff, release readiness (session 261215-rapid-gold)
- Done when: an iOS and a macOS build of Tabletop show as processed in TestFlight in App Store Connect, and Steff installs the iPhone build through the TestFlight app.
- Waiting on: Steff, holding off on the App Store until she is fully satisfied with the functionality (21 Dec 2026); then the App Store Connect record.
- Checked: 2026-12-21, waits on B-041.

### B-043 Submit Tabletop to the App Store and the Mac App Store  `P2`
- Added: 2026-12-21 · source: Steff, release readiness (session 261215-rapid-gold)
- Done when: both platforms are submitted for review in App Store Connect with description, keywords, screenshots (iPhone 6.9", iPad 13", Mac), a reachable privacy policy URL, support URL and age rating filled in.
- Waiting on: Steff, holding off on the App Store until she is fully satisfied with the functionality (21 Dec 2026); then the App Store Connect record.
- Notes: prepared 2026-12-21: listing text, privacy answers and age rating in appstore/metadata.md; privacy and support pages live on tabletop.coachsteff.live since B-045; draft screenshots in appstore/screenshots/ (iPhone 6.9" x2, iPad 13" x3, from -demo); Mac screenshots still to make.
- Checked: 2026-12-21, waits on B-042.

## Done
### B-032 Show and edit a repo's autopilot settings  `P2`
- Added: 2026-12-11 · source: Steff, autopilot design (session 261211-snug-meadow)
- Done when: a per-repo settings panel shows and edits every `autopilot:` field defined in the backlog skill (mode, trigger, checks, merge, deploy, rollback, budget, paused); a save changes only the frontmatter (git diff); a repo without the block shows "manual"; `swift test` and Mac and iOS builds pass.
- Checked: 2026-12-21, waits on B-031 and on the format being written into the backlog skill.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane C): ships the kit seam first. One TabletopKit autopilot model parses the flat `autopilot:` block (all 16 fields of the backlog skill's Autopilot table, defaults, types, allowed values) and the `autopilot` key of .tabletop/settings.json (7 fields); unit tests per field, defaults and each listed invalid case (unknown field, bad value, wrong type, deploy without live_version and rollback, checks-pass with empty checks, unknown runner, block not a mapping); writes are line-surgical: no-edit round trip byte-identical on fixtures incl. the spec's example, a one-field edit is a one-line diff; per-repo panel on Mac and iOS edits every field, no block shows "Manual (no autopilot settings)", an invalid block is read-only with field and problem named; a panel save via the provider write path is stub-proven to change only autopilot lines; Mac screenshots (block set, no block) in -demo; `swift test` 104+new, both builds, warning count 1.
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: TabletopKit Autopilot.swift parses all 17 spec fields (the sharpened text said 16; the spec wins) and the 7 global fields, AutopilotTests cover each invalid case; no-edit round trip byte-identical on the spec example and 3 fixtures, one-field edits are one-line diffs; panel (More menu, "Autopilot settings") binds all 17 fields, no block shows "Manual (no autopilot settings)", invalid blocks read-only with field and problem; stub-proven PUT changes only autopilot lines; lead reviewed Mac -demo screenshots (block set, no block); `swift test` 138/138, Mac and iOS builds with warning count 1 on merged main · commits bbe90d6, 0e0ce9b, merge d795669
- Notes: the Runner field opens focused with its text selected (cosmetic, seen in the screenshot).
- Released: v0.4.0

### B-052 Separate repository connections from the GitHub implementation  `P2`
- Added: 2026-12-21 · source: Steff and provider review (session 261221-ready-beaver)
- Done when: provider adapters expose repository listing, file read and revision-checked writes; repo identity distinguishes provider, host and namespace (including nested namespaces), and credentials stay isolated per connection in Keychain; tests cover identical repo names across hosts, existing GitHub settings and followed-repo migration without data loss, unknown sync keys (B-038), conflict handling and credentials never being sent to a different host; macOS and iOS continue to list, open and save existing GitHub backlogs.
- Notes: `RepoRef` keys by owner/name and `AppModel` constructs a single GitHub client. Decide how mixed-provider followed repos sync without syncing credentials; keep BACKLOG.md and its rules provider-independent.
- Promoted: 2026-12-21 · by: 261221-ready-beaver
- Sharpened: 2026-12-21 (sprint 261221-fine-carbon): runs after B-048 merges (both touch AppModel and Keychain); the GitHub adapter and migration logic live in TabletopKit, `swift test` names a test per listed case; evidence also includes a real-GitHub list and open of this repo's own backlog on the Mac with credentials migrated from the existing Keychain entry; saves are proven against a stub, never by writing to GitHub.
- Started: 2026-12-21
- Review: 2026-12-21 · merged as ecebd8a after lead review (`swift test` 104/104, Mac and iOS builds, demo list and open on Mac and iPhone, saves against a stub); still open: the live list and open of real GitHub repos on the Mac, which needs Steff to answer one keychain password prompt.
- Done: 2026-12-21 · evidence: earlier lead review (merge ecebd8a: `swift test` 104/104, Mac and iOS builds, demo list and open on Mac and iPhone, saves against a stub) plus the live check by lead 261221-awake-wave at 20:35: a Debug build of main 4906a67 read the existing `github-token` Keychain entry after Steff allowed it, listed her real GitHub repos (CoachSteff and CS-Workx) and opened CoachSteff/tabletop's BACKLOG.md from GitHub (Doing 7, matching origin), read only; screenshot lead session data/b-052/mac-real-github-tabletop.png · commit 918b62c, merge ecebd8a
- Released: v0.3.0

### B-037 Mark items an agent added or promoted  `P3`
- Added: 2026-12-11 · source: Steff, autopilot design (session 261211-snug-meadow)
- Done when: items whose `source:` is a session or sprint, or that an agent promoted to Ready, show a small "by agent" marker; items from Steff do not; screenshot; `swift test` and builds pass.
- Checked: 2026-12-21, waits on the promotion marker being defined in the backlog skill.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane C): parallel from the start. TabletopKit decides "by agent": a `Promoted:` line, or a `source:` not starting with "Steff" that names a session, sprint, worker or Claude; tests over every distinct source form in BACKLOG.md at 7d930e1 ("Steff, ... (session ...)", "Steff (Tabletop)", "first build", "SPEC.md, ..." are not agent); rows show a small "by agent" marker with an accessibility label, an unconfirmed `Promoted:` also reads "awaiting your confirmation", Steff's items show nothing; Mac and iPhone screenshots in -demo of an agent item, an unconfirmed promotion and a Steff item side by side; EN/NL/FR strings; `swift test` and both builds pass.
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: rule in TabletopKit AgentMarker.swift, AgentMarkerTests over every distinct source form at 7d930e1 plus confirmed/unconfirmed promotions; lead reviewed Mac and iPhone -demo screenshots (B-011 "By agent", B-012 "By agent, awaiting your confirmation", B-006 Steff's with nothing; NL "Door een agent, wacht op je bevestiging"), strings EN/NL/FR; on Done and Dropped an unconfirmed promotion reads plain "By agent"; `swift test` 115/115, Mac and iOS builds with warning count 1 on merged main; screenshots in worker session 261221-windy-coral data/ · commit 50e619f, merge 4906a67
- Released: v0.4.0

### B-059 Give the iPhone save status the same inset as its toolbar buttons  `P3`
- Added: 2026-12-21 · source: sprint 261221-vast-clover (B-057 review)
- Done when: on iPhone 17 Pro in demo mode, "3 niet bewaard", "Bewaard" and "Bewaren…" each sit inside their toolbar capsule with a margin matching the neighbouring buttons (screenshots NL and FR, before and after); Mac unchanged (screenshot); builds succeed with no new warnings.
- Notes: B-057 worker saw the tight right edge on iPhone "3 niet bewaard"; evidence in sprint 261221-vast-clover data/b-057/iphone-after-nl-unsaved.png. The Mac fix is `toolbarTextInset()` in BacklogView.swift.
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: lead reviewed before/after toolbar montages and full screens on iPhone 17 Pro, NL and FR: Bewaard, 3 niet bewaard, Bewaren…, Enregistré, 3 non enregistrés, Enregistrement… now sit inside the capsule with a button-like inset, and Saving… is no longer cut to "Be…"/"Enr…"; the Not saved state shows no toolbar text (overflow button, crop identical); Mac code path untouched in the diff, Mac Saved screenshot as after B-057; iPad shares the path (screenshots); `swift test` 104/104, Mac and iOS builds with warning count 1 on merged main; screenshots in lead session 261221-awake-wave data/b-059/ · commit 6a54f29, merge f92841e
- Released: v0.4.0

### B-049 Teach the backlog and sprint skills during onboarding  `P2`
- Added: 2026-12-21 · source: Steff (session 261221-ready-beaver)
- Done when: onboarding and Help show `/backlog`, `/sprint` and `/sprint-lead`, explain where each runs and what it does, and offer a verified link to official skill setup instructions plus one copyable example each; the lesson can be skipped independently of connecting a repo and works in sample mode; a new user can identify which command captures work, runs one sprint and leads the sprint without assuming Tabletop runs those commands itself.
- Notes: Coordinate placement with B-048; verify the examples against the maintained SKILL.md files and document harness-specific invocation where it differs.
- Promoted: 2026-12-21 · by: 261221-ready-beaver
- Sharpened: 2026-12-21 (sprint 261221-fine-carbon): runs after B-048 merges; every link is checked to resolve by the lead; Help shows the three examples in sample mode on Mac and iPhone (screenshots in EN, NL and FR).
- Started: 2026-12-21
- Sprint: 261221-fine-carbon · worker: 261221-nimble-ocean · attempt: 1 · model: claude-opus-5-5 (never started: the brief held a literal skill mention, rejected as an unknown skill)
- Sprint: 261221-vast-clover · worker: 261221-smooth-fox · attempt: 1 · model: claude-opus-5-5
- Done: 2026-12-21 · evidence: reviewed by session 261221-bold-carbon after the lead's turn failed on the hand-back; both doc links return 200 (Skills | Craft Agents; Extend Claude with skills); 12 screenshots (Mac and iPhone lesson and Help in EN, NL, FR) in sprint 261221-vast-clover data/b-049/; Copy buttons checked byte-exact by the worker; 23 new strings translated NL/FR; `swift test` 104/104, Mac and iOS builds clean on merged main · commit 6b565d4, merge 132a7d2
- Open: the three skills live in a private repo, so a new user cannot get them yet; how to distribute them is Steff's call.
- Released: v0.3.0

### B-058 Keep the French sample-backlogs button whole in the Mac sidebar  `P3`
- Added: 2026-12-21 · source: sprint 261221-fine-carbon (B-048 review)
- Done when: at the Mac sidebar's minimum width in FR, NL and EN, the sidebar's "Try with sample backlogs" button shows its full label (wraps or shortens, never "…"), screenshots in all three; iPhone and iPad unchanged (screenshot); builds succeed with no new warnings.
- Notes: reported by the B-048 worker: "Essayer avec des backlogs d'e…" at minimum sidebar width.
- Sharpened: 2026-12-21 (sprint 261221-vast-clover): minimum width set exactly via the AX splitter; FR before shot from main; the welcome and other empty-state copies of the button checked in FR.
- Started: 2026-12-21
- Sprint: 261221-vast-clover · worker: 261221-silver-aurora · attempt: 1 · model: claude-opus-5-5
- Done: 2026-12-21 · evidence: lead re-checked FR before ("Essayer avec des backl…") and FR/NL/EN after at minimum sidebar width plus FR at default, all whole; iPhone and iPad FR byte-identical main vs branch; welcome-screen code untouched; `swift test` 104/104, Mac and iOS builds clean on merged main · commit 182e3e1, merge 4b2b151
- Released: v0.3.0

### B-057 Keep the Mac save status clear of the window edge  `P3`
- Added: 2026-12-21 · source: sprint 261221-fine-carbon (B-030 review)
- Done when: on the Mac in demo mode the toolbar save status ("Saved", "Bewaard", "Enregistré") sits fully inside its glass capsule with the same right margin as the other toolbar buttons, at the default and the minimum window width (screenshots in EN, NL, FR); iPhone unchanged (screenshot); Mac and iOS builds succeed with no new warnings.
- Notes: sprint 261221-fine-carbon data/b-030/mac-before-nl.png shows "Beward" clipped at the right edge on main, before the B-030 change.
- Sharpened: 2026-12-21 (sprint 261221-vast-clover): covers all four save states (Saving…, Not saved + Retry, <n> unsaved, Saved), NL before/after at minimum width, iPhone compared with the toolbar-band crop method.
- Started: 2026-12-21
- Sprint: 261221-vast-clover · worker: 261221-grand-obsidian · attempt: 1 · model: claude-opus-5-5
- Done: 2026-12-21 · evidence: lead re-checked Mac screenshots of all four save states in NL/FR (EN for Saved) at default and narrowest in-toolbar widths, NL before/after pair, iPhone NL Saved and unsaved byte-identical main vs branch, `swift test` 104/104, Mac and iOS builds clean on merged main · commit bc4926e, merge 7712550
- Released: v0.3.0

### B-048 Guide first-time users from GitHub token to first backlog  `P2`
- Added: 2026-12-21 · source: Steff and first-launch review (session 261221-ready-beaver)
- Done when: on a clean Mac, iPhone and iPad install in EN/NL/FR, a user can choose samples or follow a dismissible, re-openable walkthrough that explains the supported token type, permissions, expiry and relevant organisation approval, opens GitHub’s token page, accepts a masked paste, verifies the credential, then lets the user pick and open a first repo; invalid, insufficient-permission and offline responses offer distinct recovery without exposing the token; the token is kept in Keychain only; sample mode is credential-free, has a visible exit and never writes remotely; existing connected users are not forced back through setup.
- Notes: B-044 already provides the sample data; B-010 already handles a rejected token. The current path sends users to general Settings for the link and repo controls. Document only credential types actually supported by the app.
- Promoted: 2026-12-21 · by: 261221-ready-beaver
- Sharpened: 2026-12-21 (sprint 261221-fine-carbon): response classification (valid, invalid, insufficient permission, offline) lives in TabletopKit with a `swift test` case per class; the walkthrough names only the fine-grained token (Contents read and write on chosen repos) unless the app is shown to work with a classic one; evidence is a screenshot of every walkthrough step in EN on Mac, iPhone and iPad plus the first step in NL and FR, the three error states, and a connected-user launch that opens straight on the repo list; a `grep` shows the token is written nowhere but Keychain.
- Done: 2026-12-21 · evidence: 4-step walkthrough (Tabletop/SetupView.swift) with screenshots of every step on Mac, iPhone and iPad in EN, first screen and step 1 in NL and FR, five error states per platform, connected launch skips setup (sprint data b-048/, 48 files); TokenCheckTests cover valid, invalid, insufficient (scope, access, SSO), offline and token-never-in-outcome; grep finds the token only in Keychain.setToken; `swift test` 95/95 and Mac and iOS builds on merged main. Classic `repo` token documented, as SPEC.md decides; a real request confirmed 401 for a bad token and X-OAuth-Scopes for a classic one. Reopen from Settings was not driven live · commits 7691058, ad5f145 (merge eea04a5)
- Sprint: 261221-fine-carbon · worker: 261221-smart-thistle · attempt: 1 · model: claude-opus-5-5
- Released: v0.3.0

### B-050 Find an item within the current backlog  `P3`
- Added: 2026-12-21 · source: Mac UI review (session 261221-ready-beaver)
- Done when: on Mac (via a visible search control and ⌘F) and iPhone/iPad, case-insensitive ID/title search finds items even in collapsed sections; results show their original section, open the correct detail, distinguish no matches, and clearing restores the prior collapse state; reordering is disabled while filtered so hidden rows cannot be moved accidentally; tests cover ID, title and no-match queries.
- Notes: The visible search only filters repositories today, not the selected backlog.
- Sharpened: 2026-12-21 (sprint 261221-fine-carbon): matching lives in TabletopKit (`swift test` covers ID, title, case and no-match); evidence is screenshots on Mac (search field and ⌘F, match inside a collapsed section, no-match, cleared state) and iPhone/iPad (same states), plus a demonstrated disabled reorder while filtered.
- Promoted: 2026-12-21 · by: 261221-ready-beaver
- Done: 2026-12-21 · evidence: `swift test` 88/88 incl. BacklogSearchTests (ID, title, case, no-match); Mac ⌘F focus via AX, match in collapsed Done, no-match, cleared keeps collapse, filtered drag refused; iPhone and iPad match/ID/no-match (sprint data b-050/); Mac and iOS builds succeed on merged main · commit cadf9fd (merge 38b4e2b)
- Sprint: 261221-fine-carbon · worker: 261221-polished-bluff · attempt: 1 · model: claude-opus-5-5
- Released: v0.3.0

### B-030 Keep the save status readable in Dutch and French on the iPhone  `P3`
- Added: 2026-12-07 · source: sprint 261207-strong-aurora (B-029 review)
- Done when: on the iPhone in demo mode the toolbar save status reads in full in EN, NL and FR ("Saved", "Bewaard", "Enregistré"), or shows only its checkmark with the word as VoiceOver label, never a cut-off "B…" (screenshots in all three); Mac unchanged (screenshot); Mac and iOS builds succeed with no new warnings.
- Notes: session 261207-still-carbon data/iphone-nl-backlog.png shows "B…" beside the checkmark.
- Done: 2026-12-21 · evidence: iPhone 17 Pro demo shows Saved/Bewaard/Enregistré in full (sprint data b-030/iphone-after-*.png); Mac NL before/after bmp cmp identical; `swift test` 82/82; Mac build succeeds · commit 20704bf (merge 7dc21c8)
- Sprint: 261221-fine-carbon · worker: 261221-strong-halo · attempt: 1 · model: claude-opus-5-5
- Released: v0.3.0

### B-038 Keep unknown keys in .tabletop/settings.json  `P1`
- Added: 2026-12-11 · source: sprint 261211-fleet-badger (CS-Workx skills repo, B-003 review)
- Done when: following or unfollowing a repo writes `.tabletop/settings.json` with every top-level key it had before, including a nested `autopilot` object, with JSON-equal values (git diff of a file Tabletop wrote before, pretty-printed with sorted keys, touches only `repos`); an existing file that is not valid JSON or whose `repos` is not a string array is never overwritten and the user sees an error; the preserving logic lives in TabletopKit and `swift test` cases cover unknown keys, nested autopilot, a missing file and an unreadable file; `swift test` passes; Mac and iOS Debug builds pass with no new warnings.
- Notes: at db95ed5 `writeSharedSettings` (`Tabletop/AppModel.swift:191-195`) writes `SharedSettings(repos:)` only, so the global `autopilot` key the backlog skill defines is dropped. The skill fails safe (no key means autopilot off), so this blocks autopilot rather than endangering it.
- Sharpened: 2026-12-21, sprint 261221-wide-cove: added the corrupt-file rule and the test list.
- Started: 2026-12-21
- Sprint: 261221-wide-cove · worker: 261221-proud-pearl · attempt: 1 · model: claude-sonnet-5-5
- Done: 2026-12-21 · evidence: 6e3afae; `SharedSettings` keeps every key other than `repos` as a JSON value and writes back pretty, sorted keys (TabletopKit/Sources/TabletopKit/GitHubClient.swift:147-241); `AppModel.writeSharedSettings` starts from the file as last read; an unreadable file or a non-string-array `repos` throws `SharedSettingsError`, blocks writing and shows the error (EN/NL/FR); tests in SharedSettingsPreserveTests.swift: a nested `autopilot` round-trips byte-identical and a follow changes only repo lines, unfollow keeps autopilot JSON-equal, missing file gives just `repos`, empty/garbage/truncated/array/string/number files and bad `repos` throw. A file without `repos` reads as no repos (worker choice, lead agrees). Lead read the diff and re-ran on merged main: `swift test` 82 pass, Mac and iOS Debug builds pass with no new warnings, Localizable.xcstrings parses after the auto-merge.
- Released: v0.2.0

### B-047 Give Mac backlog sections and items a clearer hierarchy  `P2`
- Added: 2026-12-21 · source: Steff and Mac UI review (session 261221-ready-beaver)
- Done when: Mac Normal has more space between groups than between rows; headers, item titles and secondary previews are visibly distinct (size or weight and colour), and a long preview is cut to at most two lines in the list but readable in full in item detail; before/after Mac window screenshots (`screencapture -l <windowid>`, `-demo`) at narrow and default window widths in light and dark cover an empty section, a wrapped title and priority badges; collapsing, drag between sections, keyboard navigation and the AX tree (VoiceOver labels for headers and items) still work, checked live; iPhone and iPad backlog screenshots are pixel-identical below the toolbar band to `main`; Mac and iOS builds pass with no new warnings.
- Notes: The live Mac window showed adjacent empty headers and dense acceptance text with little separation; use the reference’s separation of group headings, titles and metadata.
- Promoted: 2026-12-21 · by: 261221-ready-beaver
- Sharpened: 2026-12-21, sprint 261221-wide-cove: preview line cap, capture method, iOS-unchanged proof.
- Started: 2026-12-21
- Sprint: 261221-wide-cove · worker: 261221-keen-owl · attempt: 1 · model: claude-opus-5-5
- Done: 2026-12-21 · evidence: 6ec1096; Mac headers title3 semibold with a density gap above (Density.sectionGap 8/14/20), empty section names secondary, items indented, previews .callout capped at density.secondaryLineLimit, detail Done when uses .lineLimit(2...) (Tabletop/BacklogView.swift:143-166, :302-339; ItemViews.swift:57-58); AX frames at Normal: row gap 12-13 pt, group gap 8-10 pt before and 22-24 pt after; light and dark captures at narrow and default width before and after show empty Ready, a wrapped B-011 title, P1-P3 badges and a two-line cut B-005 preview, full in detail (session 261221-wide-cove data/B-047/, lead looked at dark default and light narrow); live: collapse via headers, Tab focus order as before, AX labels "Doing, 2" etc., drag B-008 above B-006 within Open and B-006 into empty Ready (ax-rows-after-drags.txt, mac-light-default-after-drag.png, looked at by the lead); iPhone 17 Pro and iPad Pro 13 captures byte-identical below row 400 to the dd64ed0 build. Merge conflict in Density.swift with B-046 resolved by keeping both properties; lead re-ran on merged main: `swift test` 75 pass, Mac and iOS Debug builds pass with no new warnings.
- Released: v0.2.0

### B-046 Give the Mac repo sidebar room to scan  `P2`
- Added: 2026-12-21 · source: Steff and Mac UI review (session 261221-ready-beaver)
- Done when: Mac Normal has taller rows than the current Normal at the same window size, clear separation between search/filter, Waiting on me and repositories, native selection/focus, and aligned status counts; before/after Mac window screenshots (`screencapture -l <windowid>`, `-demo`) in light and dark at the minimum supported sidebar width and at the default width show no overlap or clipped controls with a long repo name and a two-digit count; the AX tree shows each repo row with its name and status count, and arrow keys move the selection; all three Spacing choices produce three different row heights (screenshot each); iPhone and iPad sidebar screenshots are pixel-identical below the toolbar band to `main`; Mac and iOS builds pass with no new warnings.
- Notes: Use Steff’s Craft Agents screenshot in 261221-ready-beaver for hierarchy, insets and rhythm, not as a colour spec. Builds on B-006 and preserves the B-005/B-017 count semantics.
- Promoted: 2026-12-21 · by: 261221-ready-beaver
- Sharpened: 2026-12-21, sprint 261221-wide-cove: named the capture method, the AX check and the iOS-unchanged proof.
- Started: 2026-12-21
- Sprint: 261221-wide-cove · worker: 261221-bright-cobble · attempt: 1 · model: claude-opus-5-5
- Done: 2026-12-21 · evidence: b8cc090; Mac sidebar now has the filter, Waiting on me and a "Repositories" section, each apart (Tabletop/ContentView.swift:101-140), counts right-aligned in a two-digit column (:195-216, :262-269), per-density padding in TabletopKit Density.macSidebarRowPadding; AX frames at 1000x700, sidebar 240: Normal row 39 to 51 pt, Compact/Normal/Spacious 41/51/61 pt (were 33/39/57); light and dark captures at sidebar 200 and 240, before and after, show a long name truncated with tooltip and "12" unclipped (session 261221-wide-cove data/B-046/, lead looked at dark w200 and light w240); AX reads each row as "name, owner, Doing n, Ready n, Blocked n" and Down/Up arrows move the selection (mac-ax-keys.txt); iPhone 17 Pro and iPad mini sidebar captures byte-identical to the dd64ed0 build. Lead re-ran on merged main: `swift test` 74 pass, Mac and iOS Debug builds pass with no new warnings.
- Released: v0.2.0

### B-051 Open one native Settings window on the Mac  `P3`
- Added: 2026-12-21 · source: Mac UI code review (session 261221-ready-beaver)
- Done when: on the Mac the toolbar gear, Command-comma, the app menu item and the invalid-token recovery action each bring forward the one standard Settings window: after triggering all four in a row the AX tree lists exactly one Settings window and no sheet on the main window; the iPhone and iPad Settings sheet still opens from the gear and closes with Done (simulator screenshots); Mac and iOS builds pass with no new warnings.
- Notes: `TabletopApp` has a Settings scene, but the gear and credential recovery in `ContentView` currently set a flag that presents a separate sheet.
- Promoted: 2026-12-21 · by: 261221-ready-beaver
- Sharpened: 2026-12-21, sprint 261221-wide-cove: made "one window, no sheet" checkable in the AX tree.
- Started: 2026-12-21
- Sprint: 261221-wide-cove · worker: 261221-windy-puma · attempt: 1 · model: claude-opus-5-5
- Done: 2026-12-21 · evidence: 414fdbc; on macOS `showSettings` now calls `openSettings()` (Tabletop/ContentView.swift:59-65) and the sheet is iOS-only; AX dump after invalid-token Open Settings, toolbar gear, Command-comma (key code 46) and app menu Settings… lists exactly one "Settings" AXStandardWindow and sheets=0 on the main window each time (session 261221-wide-cove data/B-051/ax-criterion1.txt); window title localised, "Instellingen" in NL (mac-settings-nl.png); iPhone 17 Pro and iPad Pro 13 sheet open and closed (iphone-/ipad-settings-open/closed.png). Lead re-ran on merged main: `swift test` 73 pass, Mac and iOS Debug builds pass with no new warnings.
- Released: v0.2.0

### B-031 Keep unknown frontmatter fields when saving a backlog  `P1`
- Added: 2026-12-11 · source: Steff, autopilot design (session 261211-snug-meadow)
- Done when: a BACKLOG.md whose frontmatter holds extra fields, including a nested `autopilot:` block whose children share names with top-level keys (e.g. `  paused:`, `  title:`), keeps that frontmatter byte for byte after an item edit and save; a `setMeta` change of `last_groomed` changes that one line only and never a nested child; a `swift test` case per rule (in TabletopKit/Tests) and `swift test` passes; Mac and iOS Debug builds pass with no new warnings.
- Notes: blocker for every autopilot item; the config lives in the frontmatter.
- Checked: 2026-12-11, sprint 261211-fleet-badger (CS-Workx skills repo, B-003) read db95ed5: `BacklogDocument.swift:114-115` keeps the frontmatter as raw lines and `:169` writes them back unchanged; `setMeta` only matches top-level `key:` lines (`:236-251`). Likely already true; what remains is the test case.
- Sharpened: 2026-12-21, sprint 261221-wide-cove: added the nested-name collision case.
- Started: 2026-12-21
- Sprint: 261221-wide-cove · worker: 261221-warm-marsh · attempt: 1 · model: claude-haiku-5-5
- Done: 2026-12-21 · evidence: 4738f9d adds three tests (TabletopKit/Tests/TabletopKitTests/BacklogTests.swift:276, :290, :308): nested `autopilot:` frontmatter whose children share top-level names survives a priority edit byte for byte with only the edited heading changed; setMeta of last_groomed and next_id changes only those top-level lines; a key that exists only nested gets a new top-level line. No source change was needed. Lead re-ran `swift test` on merged main: 73 tests pass. App code untouched, so builds are unaffected.
- Changelog: none, internal (tests only; behaviour was already correct)
- Released: v0.2.0

### B-039 Sign Tabletop with the paid CS Workx team  `P1`
- Added: 2026-12-21 · source: Steff, release readiness (session 261215-rapid-gold)
- Done when: `DEVELOPMENT_TEAM` is `D285U6J897` in Debug and Release; `bash scripts/install-iphone.sh` installs and opens Tabletop on Steff's iPhone and the embedded profile's ExpirationDate is about a year out, not 7 days; SPEC.md and the script's messages no longer speak of a free account or 7 days; Mac and iOS builds pass with no new warnings.
- Done: 2026-12-21 · evidence: DEVELOPMENT_TEAM = D285U6J897 in Debug and Release (pbxproj, 2 hits); `bash scripts/install-iphone.sh` installed and opened Tabletop on Steff's iPhone 17 Pro after the old Personal Team copy was removed (needed `-allowProvisioningDeviceRegistration`); embedded profile team D285U6J897, ExpirationDate 2027-12-21; SPEC.md, AGENTS.md and the script speak of the CS Workx team and a year; Release builds for macOS and iOS pass with no warnings.
- Released: v0.2.0

### B-045 Publish tabletop.coachsteff.live with the Mac download  `P1`
- Added: 2026-12-21 · source: Steff, release readiness (session 261215-rapid-gold)
- Done when: https://tabletop.coachsteff.live serves the index, privacy and support pages over HTTPS (http redirects); /downloads/Tabletop.zip downloads an app that `spctl` accepts as Notarized Developer ID.
- Done: 2026-12-21 · evidence: curl 200 for /, /privacy.html, /support.html, /downloads/Tabletop.zip (1.49 MB), http 308 to https; the downloaded zip unpacks to an app spctl accepts as "Notarized Developer ID"; Caddy site file /etc/caddy/sites/tabletop.coachsteff.live.caddy validated and reloaded.
- Released: v0.2.0

### B-044 Let App Review open Tabletop without Steff's token  `P1`
- Added: 2026-12-21 · source: session 261215-rapid-gold (App Store preparation)
- Done when: a Release build offers a way past the token screen for reviewers, chosen by Steff: (a) a "Try with sample backlogs" button that opens the demo backlogs read-only, or (b) a throwaway GitHub account with a sample repo whose token goes into the App Review notes; the review notes in appstore/metadata.md say how; Mac and iOS Release builds pass with no new warnings.
- Answer: 2026-12-21 Steff chose (a).
- Done: 2026-12-21 · evidence: demo data no longer DEBUG-only, `startSample()` in AppModel; clean simulator install without token shows "Try with sample backlogs" (session 261215-rapid-gold data/c-notoken.png); `-demoSample -demoEdit` shows B-006 at P1 and "Saved" with nothing written (c-sample.png); after relaunch the app is empty again and the prefs plist has no `followed` key; edits are kept in memory, not read-only, which is closer to the real app for review; NL and FR strings added; Release builds for macOS and iOS Simulator pass with no warnings; review notes in appstore/metadata.md.
- Released: v0.2.0

### B-040 Build a notarised Mac download  `P1`
- Added: 2026-12-21 · source: Steff, release readiness (session 261215-rapid-gold)
- Done when: one script builds a Developer ID signed, notarised and stapled `Tabletop-<version>.zip` in build/release/; `codesign --verify --deep --strict` passes, `spctl -a -vv` says "source=Notarized Developer ID", `xcrun stapler validate` passes on the unzipped app; no password or token in the repo.
- Done: 2026-12-21 · evidence: `bash scripts/release-mac.sh` made build/release/Tabletop-0.1.zip in 68 s; unzipped copy: codesign strict verify ok, spctl "accepted, source=Notarized Developer ID, origin=Developer ID Application: CS Workx (BE)", also with a quarantine flag set; stapler validate ok; hardened runtime, sandbox + network.client only; notarisation runs through the Xcode account, no credential in the scripts.
- Released: v0.2.0

### B-029 Let Steff switch the app language between English, Dutch and French  `P2`
- Done: 2026-12-07 · evidence: Settings picker System/English/Nederlands/Français, System follows device (iphone-system-device-fr/de); switches in place and survives relaunch, plist language=nl (iPhone) and fr (Mac) (switch-*, mac-switch-*); catalog check keys 169, nl 169, fr 169 translated; plural variants in all three; 18 screenshots EN/NL/FR iPhone and Mac, file content and section names untranslated (session 261207-still-carbon data/); `swift test` 70/70, Mac and iOS builds pass on main with only the baseline AppIntents warning · commits 46d8b6e a6cca55 1548a4f, merge 90c0df1

### B-026 Keep the sidebar where Steff put it on the iPad  `P3`
- Done: 2026-12-07 · evidence: iPad mini sim, list hidden by hand in landscape stays hidden through portrait and back, shown by hand in portrait stays shown through landscape and back; main as control loses it on the return turn (session 261207-lean-cypress data/fix-c1-*, fix-c2-*, main-c*); fresh launch follows the shape (fresh-portrait, fresh-landscape); iPhone `cmp`-identical to main, Mac pixel-identical (PNG metadata varies run to run, BMP `cmp` identical); no demo hook in the diff; Mac and iOS builds pass on main with only the baseline AppIntents warning, `swift test` 70/70 · commit f7a6ab6, merge 2c1b923

### B-028 Add keyboard shortcuts for Settings and the sidebar on the iPad  `P3`
- Done: 2026-12-07 · evidence: ⌘, on iPad is a menu command (TabletopApp.swift:39-45), on the Mac it opens the one Settings window, no sheet (session 261207-swift-nova data/mac-5, mac-7); ⌃⌘S `RepoListCommands` toggles the repo list, Mac verified by CGEvent and AX tree (mac-1..3), View menu lists "Hide Repo List ^⌘S" (mac-6); iPad shortcut overlay by code only, simulator takes no hardware keys; ⌘N and ⌘S unchanged at BacklogView.swift:209/239; Mac and iOS builds pass on main with only the baseline AppIntents warning · commit e7cde2a, merge 607cd37

### B-025 Keep the Done when hint out of the field on the Mac  `P3`
- Done: 2026-12-07 · evidence: Mac B-006 detail shows Done when across the full width, B-008 shows the hint as placeholder (screenshots session 261207-quick-spring data/); AX tree `AXTextField desc="Done when"`; iOS code path unchanged byte for byte, iPhone `cmp` identical to main below the sheet toolbar (full frame differs even main vs main, Liquid Glass band rows 232-397); Mac and iOS builds pass on main with only the baseline AppIntents warning · commit 36c0d2c, merge d59cf14

### B-027 Say "open the repo list" instead of "on the left" when the sidebar is hidden  `P3`
- Done: 2026-12-07 · evidence: iPad portrait shows "Open the sidebar with [sidebar icon] to choose a repo", landscape and Mac with sidebar shown say "from the list", Mac with sidebar hidden shows the icon wording (screenshots session 261207-true-wave data/); `grep -rniE "on the (left|right)" Tabletop` empty; Mac and iOS builds pass on main with only the baseline AppIntents warning · commit 8626774, merge 0a8cc9b

### B-017 Hear the sidebar icons with VoiceOver  `P3`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: with VoiceOver on the iPhone, a sidebar row reads the repo, owner and "Doing 1, Ready 0, Blocked 0" (or the no-backlog, failed, loading words).
- Notes: B-005 set the labels in code; nobody has listened to them yet.
- Notes: Mac half checked 2026-12-06 by the lead, reading the Mac app's accessibility tree (what VoiceOver speaks) in demo mode: "tabletop-demo, demo, Doing 2, Ready 1, Blocked 1", "website, demo, Doing 0, Ready 1, Blocked 2", "notes, demo-org, No backlog yet"; RepoRow has no platform branch, so iOS uses the same labels. Failed and loading words not seen (demo has neither). Left: listening on the iPhone; the simulator has no VoiceOver.
- Done: 2026-12-06 · evidence: Steff with VoiceOver on her iPhone confirmed a sidebar row reads the repo name and the Doing, Ready and Blocked counts (15:05); Mac accessibility labels read by the lead in Notes above. Failed and loading words not heard (no such row at the time).

### B-007 Make the iPad version  `P3`
- Added: 2026-12-06 · source: Steff (Tabletop)
- Done when: the app runs in demo mode on an iPad Pro 13-inch and an iPad mini simulator; on the 13-inch in landscape the sidebar and backlog show side by side at launch, and in portrait the sidebar is one toolbar button away (screenshots); on the iPad mini in portrait item detail, add item, Settings, Waiting on me and How sprints went show with no clipped or overlapping text, short forms in form-sized sheets (one screenshot each); iPhone 17 Pro demo screenshots of the list and an item detail are pixel-identical between main 7c2b858 and the branch (`cmp`); no iPad AppIcon or asset-catalog warning; Mac and iOS builds succeed with no new warnings; iPad gaps not fixed (keyboard, pointer, Split View widths) are listed for new items.
- Notes: the target already includes iPad (TARGETED_DEVICE_FAMILY 1,2) and the root is a NavigationSplitView, so this checks and fixes the layout rather than adding a target.
- Started: 2026-12-06
- Done: 2026-12-06 · evidence: ContentView.swift binds the split view's column visibility; on iPad a wide window shows both columns, a tall one the backlog with the sidebar button (`columns = wide ? .all : .detailOnly`); worker screenshots in session 261206-broad-swan data/final: 13-inch landscape side by side, portrait full width with the sidebar button, iPad mini (A17 Pro, the A20 Pro cannot run on iOS 27.0) item detail, add item, Settings, Waiting on me, stats all in centred form sheets with nothing clipped; landscape shot via a throwaway UIRequiresFullScreen build because simctl cannot rotate (the committed -demoLandscape hook is refused on iPadOS 26+); lead rerun on main after merge 1eaf91d, iPhone simulator, 12 s settle: list and B-008 detail `cmp`-identical to main cdf1187 (the worker's detail difference was Liquid Glass still animating, main vs main differed too at its shorter wait); `swift test` 70/70; Mac + iOS builds, no new warnings, no iPad icon warning · commit 93f2df0

### B-018 Try drag between sections on the Mac  `P3`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: on the Mac app, dragging an Open item with a Done when onto Doing moves it with a Started date, and dragging onto Done asks for evidence first.
- Notes: B-002 was checked in the iPhone simulator; the Mac half was checked by build only.
- Done: 2026-12-06 · evidence: lead on the Mac app, Debug build of main 7c2b858 in demo mode, real mouse drags (CGEvent): B-007 given a Done when, then dragged from Open onto Doing, landed there with Started 2026-12-06 in its detail; B-006 dragged from Ready onto Doing also got Started 2026-12-06; B-007 dragged onto Done opened "Evidence for B-007" with Close as done disabled, Cancel left it in place; screenshots in session 261206-crisp-flint data/mac-*.png

### B-006 Choose compact, normal or spacious lists  `P2`
- Added: 2026-12-06 · source: Steff (Tabletop), as "add settings option for the UI to be more or less spatious (compact, normal, spatious)"
- Done when: `swift test` passes with tests of a pure TabletopKit `Density` (compact, normal, spacious; stable raw values; default normal; unknown stored value gives normal; row padding, row spacing and minimum row height strictly ordered compact < normal < spacious); Settings has a "Spacing" segmented picker stored with @AppStorage that is still Compact after a relaunch without the launch argument; backlog rows, section headers, sidebar rows and the Waiting on me list follow it; at Normal, iPhone simulator screenshots of main 7c2b858 and the branch with the same status-bar override are pixel-identical (`cmp`); demo screenshots at Compact, Normal and Spacious show strictly more item rows in Compact than Normal than Spacious; Mac and iOS builds succeed with no new warnings.
- Notes: density is padding, spacing and row height, not font size (Dynamic Type covers that).
- Started: 2026-12-06
- Done: 2026-12-06 · evidence: `swift test` 70/70 on main after merge b9c960c, incl. DensityTests (raw values, default normal, unknown "spatious"/""/"Compact" give normal, padding 0/2/10, spacing 2/4/6, min height 32/44/56 strictly ordered); Settings "Lists" section with segmented "Spacing", @AppStorage("density"), the simulator's app plist still held "compact" after the worker's relaunch without launch arguments (read by the lead); ItemRow, section headers, RepoRow and Waiting rows read it; lead rerun on merged main, iPhone simulator b006-iphone: Normal backlog `cmp`-identical to main 7c2b858, Compact and Spacious identical to the worker's shots; visible item rows Compact 6, Normal 5, Spacious 4 (worker, screenshots in session 261206-lucid-ivy data/); Mac + iOS builds on main, no new warnings · commit 14bf79f

### B-023 Show an item's own priority in its detail view  `P2`
- Added: 2026-12-06 · source: worker 261206-tall-stone, sprint 261206-wild-dusk
- Done when: the cause is named in one sentence with file:line; the ops the detail view builds on Apply come from a pure TabletopKit function, and `swift test` covers it: a P3, a P1 and an item without a badge, each applied untouched, give zero ops, and a real priority change gives exactly one setPriority; in demo mode on the iPhone simulator opening B-007/B-008 (P3) and a P1 item shows that priority selected (screenshots), and Apply untouched leaves the status at "Saved"; Mac and iOS builds succeed with no new warnings.
- Notes: B-016's screenshots show P2 selected for the P3 items B-007 and B-008. ItemDetailView.load() sets priority = item.priority ?? .p2, which reads right, so the cause may be in load timing or the `-demoOpen` path. If real, Apply would quietly turn a P3 into P2.
- Started: 2026-12-06
- Done: 2026-12-06 · evidence: cause: ItemViews.swift:12 started priority at .p2 and load() (:113, from .onAppear) set the real value after the segmented picker had drawn, so the picker kept P2 (11 of 12 launches); a badge-less item got `?? .p2` and Apply added a P2; Apply now uses TabletopKit ItemEdit.ops(for:in:), seeded in init with an optional priority; `swift test` 65/65 on main after merge 1e42a79, incl. ItemEditTests (P3, P1, no badge untouched give no ops; P3->P1 and nil->P2 give one setPriority); lead screenshots on merged main: B-008 shows P3, locked B-005 shows P1 (session 261206-amber-comet data/merged-B-008.png, merged-B-005.png); worker screenshots of Apply untouched staying at Saved and the -demoEdit control at 1 unsaved in session 261206-clever-woods data/; Mac + iOS builds, no warnings · commit 6c51e66

### B-024 Lock items that are in a running sprint  `P1`
- Added: 2026-12-06 · source: Steff (sprint 261206-wild-dusk review)
- Done when: a pure TabletopKit lock rule makes every op kind the app can make (add excluded) throw a lock error when it targets an item in Doing with a `- Sprint:` line, leaving the document byte-identical (one `swift test` case per op kind); an item in Doing without a Sprint line stays editable (test); an unsaved local edit to an item that becomes locked through a refresh or merge is not saved, and the app says which item and why (test of the merge path, plus a screenshot); in demo mode on the iPhone simulator a locked Doing item opens read-only (fields and priority picker disabled, no Apply) with the line "In a sprint: the sprint lead closes it", cannot be dragged, swiped or moved, and an unlocked Doing item still can (screenshots of both); `swift test` passes; Mac and iOS builds succeed with no new warnings.
- Notes: Steff changed B-019's priority from the iPhone while it was in this sprint (0fe29a4). The lock lives in TabletopKit so every screen gets it. Editing BACKLOG.md on GitHub stays the way around it.
- Started: 2026-12-06
- Done: 2026-12-06 · evidence: `swift test` 60/60 on main after merge 89154cc, incl. SprintLockTests (11 op kinds throw inSprint with text byte-identical for document and EditSession; Doing without Sprint editable; Sprint line outside Doing does not lock; add not locked; merge leaves out edits to an item that got locked, with the reason); screenshots in session 261206-long-copper data/ (locked B-005 read-only with the line and no Apply, unlocked detail with Apply, list, merge alert "B-006 is in a sprint: the sprint lead closes it"); swipe buttons and drag off for locked rows checked in code (BacklogView.swift itemRow: swipeActions empty, moveDisabled; place() refuses), not by gesture, since simctl has no touch input; lead screenshot of merged demo in session 261206-amber-comet data/merged-demo.png; Mac + iOS builds, no warnings · commit 63b808e
- Notes: the demo item B-009 from this branch clashed with B-022's demo B-009; renumbered to B-011 in the merge.

### B-022 Show how each repo's sprints are going  `P3`
- Added: 2026-12-06 · source: SOP review, session 261206-witty-carbon
- Done when: `swift test` passes with tests of a pure TabletopKit stats function over Done items whose `Done:` date is within 30 days of a given today: median lead time in days from `Added:` to `Done:` (items missing either date are counted as skipped, not guessed), share closed on the first attempt only when Done items carry `attempts:`, otherwise reported as "not tracked", and the count of items whose `source:` contains "review"; one test runs it on a fixed copy of tabletop's own BACKLOG.md and matches a hand count written in the test; a per-repo stats view shows the three numbers (or "not tracked") with the skipped count, screenshot in iPhone simulator demo mode; the worker reports the numbers the function gives for future-thinking-studio from a read-only `gh api` read and a hand count of the same file, and they match; Mac and iOS builds succeed with no new warnings.
- Notes: needs the backlog skill to keep `attempts:` on Done items (backlog-sprint-skills B-003); until then, show lead time only.
- Started: 2026-12-06
- Done: 2026-12-06 · evidence: `swift test` 53/53 on main after merge 6570178, incl. 9 DoneStats tests (30-day window, median, skipped dates, "not tracked" without attempts, review from source) and a fixture of tabletop's own BACKLOG.md at bd08f5e matching the hand count (16 done, median 0, review 0); "How sprints went" sheet from the backlog's More menu, screenshot in session 261206-ready-orchid data/B-022-stats-demo.png (3 done, 3.5 days, Not tracked, 1 from review, 1 skipped); future-thinking-studio: function 65 in window, lead hand count 65 Done lines dated 12-01..12-04 matches (rerun by the lead); Mac + iOS builds, no warnings · commit 2d7b98a
- Notes: future-thinking-studio has 25 Done items with no `- Done:` line (some use `- Closed:`) and only 4 recent Done items with an Added date, so its lead time rests on 4 items.

### B-014 List everything waiting on Steff across all repos  `P3`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: `swift test` passes with tests of a pure TabletopKit function that gathers, across several backlogs, every Blocked item whose `Waiting on:` starts with "Steff" (case-insensitive, leading spaces ignored), keeping repo, ID, title and the question after "Steff," and ignoring other sections and other names; a "Waiting on me" entry in the sidebar shows them grouped by repo with the question, an empty state when there are none, and tapping one opens that item's detail; the demo data has at least two repos with such items, iPhone simulator screenshots show the list and the opened item; Mac and iOS builds succeed with no new warnings.
- Notes: the backlog skill parks every question for Steff in Blocked, one repo at a time; this gathers them in one place.
- Started: 2026-12-06
- Done: 2026-12-06 · evidence: `swift test` 42/42 on main after merge e9beeca, incl. 4 WaitingOnMe tests (Blocked only, case-insensitive whole-word Steff, question after "Steff,", other names and sections ignored); sidebar "Waiting on me" with count, grouped by repo, empty state "Nothing waiting on you" in code (no screenshot: demo always has questions); demo has questions in tabletop-demo and website; screenshots list and opened B-003 in session 261206-cool-nickel data/; Mac + iOS builds on main, no warnings · commit b3208bf

### B-013 Filter the sidebar down to repos that have a backlog  `P2`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: `swift test` passes with tests of a pure TabletopKit filter (case-insensitive owner/name match; the switch hides only repos known to have no backlog; empty query and switch off keep everything in order); the sidebar has a search field and an "Only with backlog" switch that survives a relaunch; iPhone simulator demo-mode screenshots with three repos, one without backlog, show switch off, switch on and a search; a read-only `gh api` count of followed repos with a BACKLOG.md is reported for Steff to match; Mac and iOS builds succeed with no new warnings.
- Notes: 124 repos are followed and most have no BACKLOG.md yet.
- Started: 2026-12-06

- Done: 2026-12-06 · evidence: `swift test` 38/38 on main after merge 2b38e01 (conflicts in demo setup resolved by the sprint lead), incl. 6 RepoFilter tests; sidebar has "Search repos" and "Only with backlog" (@AppStorage, came back on after relaunch); worker screenshots switch off/on/search "web" in session 261206-witty-ivy data/, lead screenshot of merged demo in session 261206-wild-dusk data/merged-demo-list.png; read-only count: 123 followed, 4 with BACKLOG.md (backlog-sprint-skills, future-thinking-studio, tabletop, client-studio); Mac + iOS builds, no warnings · commit ad1d7a0

### B-015 Load followed backlogs a few at a time  `P3`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: `swift test` passes with a test running a TabletopKit bounded-concurrency helper over 124 items with limit 6: peak in flight at most 6, every item run once; launch and refresh both load followed backlogs through it, no other unbounded fan-out over followed repos in Tabletop/; a failed load (including 403/429 rate limit) ends as failed with readable text, never stuck on loading; Mac and iOS builds succeed with no new warnings; a real launch with 124 followed repos shows no rate-limit error (Steff checks).
- Notes: start fires one request per followed repo at the same moment, which GitHub's secondary rate limit can refuse.
- Started: 2026-12-06
- Notes: all but the last line passed, rerun by the sprint lead on main (merge ad71e67, work aa2296c): `swift test` 21/21 incl. forEachKeepsAtMostSixInFlight (124 items, peak <= 6) and rateLimitAnswersSayItInPlainWords; no `addTask` left in Tabletop/; launch, follow and refresh go through forEach limit 6; 429 and rate-limit 403 become a plain failed row; Mac + iOS builds, no warnings. Left: Steff launches with 124 followed repos; every row ends in counts, no backlog or the triangle, and no "slow down" or 403 text.

- Done: 2026-12-06 · evidence: lead checks in Notes above (merge ad71e67, work aa2296c); Steff's iPhone with all followed repos, build installed 14:29: screenshots at 14:35-14:36 show every row ended in counts (future-thinking-studio 0/16/1, client-studio 0/1/6) or the no-backlog icon, none loading, no failed icon, no rate-limit text.

### B-019 Save changes automatically  `P1`
- Added: 2026-12-06 · source: Steff (session 2026-12-06)
- Done when: `swift test` passes with tests of a pure TabletopKit save-timing rule: nothing due before 10 s without edits, three edits 3 s apart give one save 10 s after the last, its commit message names all three; the app saves by itself 10 s after the last edit and at once when it goes to the background; the Save button becomes a status (saving, saved, failed with Retry), screenshots in the iPhone simulator demo mode; a conflict with clashing items still shows the conflict sheet and blocked/done/dropped still ask first; Mac and iOS builds succeed with no new warnings; seen on Steff's iPhone with a real repo (Steff checks).
- Notes: one commit per tap would flood the history, so edits are gathered for a few seconds first. Builds on B-012's refresh and the merge-on-save fix in 6d9dac5.
- Started: 2026-12-06
- Notes: all but the last line passed, rerun by the sprint lead on main (merge 4170274, work c3d6cfb): `swift test` 25/25 incl. AutoSaveTests (nothing before 10 s, three edits 3 s apart give one save at 16 s, commit message names all three, edits during a save stay unsaved); AppModel.perform/undo schedule the save, scenePhase .background (iOS, background task) and didResignActive (Mac) call saveAll; status "N unsaved", "Saving…", "Saved", "Not saved" + Retry, screenshots pending and failed in session 261206-quick-creek data/; conflict path unchanged and save() waits while the conflict sheet is open; Mac + iOS builds, no warnings. Left: Steff on the iPhone with a real repo (2-3 quick edits give one commit after ~10 s; an edit then swipe home still lands; same item edited on GitHub and in the app shows the conflict sheet).

- Done: 2026-12-06 · evidence: lead checks in Notes above (merge 4170274, work c3d6cfb); Steff on her iPhone with the tabletop repo, build installed 14:29: an edit saved by itself as 0fe29a4 "backlog: B-019 P1" with no Save tap, and a conflict showed the conflict screen, which she merged.

### B-016 Mark Open and Blocked items that have not been checked for 14 days  `P3`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: `swift test` passes with tests of a pure TabletopKit staleness rule (14 days not stale, 15 stale, missing or unparseable Checked on Open/Blocked stale, Ready/Doing/Done never stale); stale rows show an icon with a VoiceOver label like "Not checked for 20 days"; the detail says how many days (or never); the demo backlog has an old and a fresh Open item and iPhone simulator screenshots show the icon on the old one only; Mac and iOS builds succeed with no new warnings.
- Notes: the backlog skill treats an undated or old "still open" as a rumour; the app can make that visible.
- Started: 2026-12-06

- Done: 2026-12-06 · evidence: `swift test` 32/32 on main after merge cbdd215, incl. CheckAgeTests (14 days fresh, 15 stale, missing or unparseable on Open/Blocked stale, other sections never); row icon clock.badge.exclamationmark with accessibilityLabel "Not checked for N days" / "Never checked" (BacklogView.swift:270, label in code, not heard; B-017 covers VoiceOver); detail "Last checked 20 days ago" in orange, "3 days ago" in grey; demo backlog has B-008 at 20 days and B-007 at 3, screenshots in session 261206-tall-stone data/ show the icon on B-008 only; Mac + iOS builds, no warnings · commit 74056ab

### B-011 Reinstall the iPhone app with one command  `P2`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: `scripts/install-iphone.sh` passes `bash -n` (and shellcheck if installed); one run builds, installs and launches Tabletop on the paired iPhone (exit 0), or prints the right plain hint when the phone is locked or Developer Mode is off; a run with no iPhone prints the no-iPhone hint and exits non-zero; its build folder is git-ignored; AGENTS.md has a pointer line to the script.
- Notes: the free Personal Team signs for 7 days, so the iPhone app stops opening a week after each install.
- Started: 2026-12-06

- Done: 2026-12-06 · evidence: `bash -n` passes (shellcheck not installed); rerun by the sprint lead on the paired iPhone 17 Pro builds and installs, then prints "Your iPhone is locked. Unlock it, keep it awake, and run this again." because the phone was locked (at 14:29 with the phone unlocked: built, installed and opened, "Done. Tabletop is on the iPhone and open."); bogus UDID prints the no-iPhone hint, exit 1; build/ git-ignored, status clean after runs; AGENTS.md pointer line · commit 9c43d8d

### B-021 Remove the unneeded `try` warning in EditSession.swift  `P3`
- Added: 2026-12-06 · source: sprint 261206-strong-quasar (workers B-020, B-010)
- Done when: Mac and iOS Debug builds show no warning from TabletopKit/Sources/TabletopKit/EditSession.swift; `swift test` passes.
- Done: 2026-12-06 · evidence: EditSession.swift:27 no longer wraps the non-throwing replay in try?; clean `swift build` shows 0 warnings, `swift test` 19/19; Mac and iOS Debug builds succeed with no EditSession.swift warning · commit c6a4296

### B-010 Show a plain message when the GitHub token stops working  `P2`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: with a wrong token in a simulator the app says the token no longer works and offers Open Settings, which opens Settings (screenshots); every error-to-text path in Tabletop/ uses the same wording, so no screen shows "HTTP 401" or raw GitHub JSON for a bad token; a TabletopKit test pins the message and `swift test` passes; Mac and iOS builds succeed.
- Started: 2026-12-06
- Done: 2026-12-06 · evidence: simulator with token ghp_invalid shows "GitHub did not accept your token..." with OK and Open Settings, which opens Settings showing "Not accepted by GitHub" (screenshots in session 261206-strong-quasar data/B-010); localizedDescription only in AppModel.describe(_:), all 8 error paths go through it; GitHubErrorTests pins the wording; `swift test` 19/19 and Mac + iOS builds rerun on main by the sprint lead · commit fe7c825. A 403 "Bad credentials" counts as rejected; 404 stays notFound.

### B-020 Use the new icon from design/ as the app icon  `P2`
- Added: 2026-12-06 · source: Steff (session 261206-onyx-thistle)
- Done when: scripts/make-icon-from-png.sh regenerates every AppIcon.appiconset file from design/tabletop-icon.png and a second run changes nothing; every PNG's pixel size matches Contents.json and `sips -g hasAlpha` on the iOS 1024 says no; Mac and iOS builds succeed with no AppIcon or asset-catalog warning in the log; screenshots show the new icon on a simulator home screen and for the Mac app; design/tabletop-icon.png and .ai are committed (680824c), the ~ai-*.tmp is ignored.
- Notes: replaces B-003's drawn icon (scripts/make-icon.swift); the PNG is 1024x1024 with alpha, so iOS needs it flattened and macOS needs the standard tile margin unless the artwork already has it.
- Started: 2026-12-06
- Done: 2026-12-06 · evidence: scripts/make-icon-from-png.sh rerun by the sprint lead leaves git clean; 11 PNG sizes match Contents.json, ios-1024 hasAlpha no (transparent plaid flattened on white); Mac + iOS Debug builds on main succeed, no AppIcon/actool warnings; screenshots in session 261206-strong-quasar data/B-020 (simulator home screen, Mac icon from AppIcon.icns) · commit 89dfb08, artwork 680824c

### B-009 Keep an unfollowed repo from coming back after a settings conflict  `P2`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: the merge of two followed lists is a three-way merge against the last synced list, as a pure TabletopKit function that AppModel's conflict branch calls with a persisted base; `swift test` passes with the case base [a,b], mine [a], theirs [a,b,c] giving [a,c], plus both-unfollow, both-follow-same, mine-unchanged and theirs-unchanged cases; Mac and iOS builds succeed.
- Notes: writeSharedSettings unions both lists on a conflict, so a repo unfollowed on one device returns if the other device wrote in between.
- Started: 2026-12-06
- Done: 2026-12-06 · evidence: SharedSettings.merge(base:mine:theirs:) in TabletopKit, called from AppModel's conflict branch with followedBase (UserDefaults, set on every read and write); 5 merge tests incl. [a,b]/[a]/[a,b,c] -> [a,c]; `swift test` 18/18 and Mac + iOS Debug builds rerun on main by the sprint lead, no warnings in changed files · commit 3695c10. Without a stored base (first run after upgrade) the first conflict still unions.

### B-008 Verify that a priority change reaches GitHub  `P1`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: changing the priority of an existing item and saving makes a commit whose message names the item and new priority and whose BACKLOG.md shows the new badge (app half passed, cffe4b9); `swift test` in TabletopKit passes with a test that changes an item's priority through the app's own path and asserts the heading carries the new badge, every other line is byte-identical, and the commit message reads like "backlog: B-008 P1".
- Notes: the app half passed 2026-12-06: iPhone save cffe4b9 "backlog: B-008 P1" shows the P1 badge in BACKLOG.md. Left: the TabletopKit test. The Mac save 6413e95 likely lost its priority change because the detail sheet was closed without Apply.
- Started: 2026-12-06
- Done: 2026-12-06 · evidence: app half iPhone save cffe4b9 "backlog: B-008 P1" with the P1 badge; test priorityChangeReachesFileAndCommitMessage asserts the heading ends in `P1`, every other line byte-identical, commit message "backlog: B-008 P1"; `swift test` 13/13 rerun by the sprint lead · commit ff6b7b9 (merged 814c0a7)

### B-012 Refresh unchanged backlogs when the app comes back to the front  `P2`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: after BACKLOG.md is changed on GitHub (another device or a session), bringing the app to the front shows the change without Reload; a backlog with unsaved edits is left alone.
- Notes: today a backlog loads once per launch, so the Mac and the iPhone drift until a save hits a conflict.
- Started: 2026-12-06
- Notes: refresh seen on the iPhone 2026-12-06: B-012 moved from Ready to Doing after switching apps, no Reload.
- Done: 2026-12-06 · evidence: iPhone app, real repo: B-012 moved Ready to Doing after switching apps, no Reload (push baeb36a); with an unsaved B-008 P1 edit, push 2b8ffce and a switch back left the edit and Save (1) in place, and the save landed as cffe4b9 "backlog: B-008 P1" on top of 2b8ffce without a question. The test showed a save that merges first stopped silently (first tap did nothing); fixed in this commit. Mac refresh checked by build only.

### B-005 Add icons indicators for backlog instead of a text label.  `P2`
- Added: 2026-12-06 · source: Steff (Tabletop)
- Done when: in the sidebar each repo row shows its Doing, Ready and Blocked counts as an icon with a number, without the words "Doing" or "Ready"; a missing, failed or loading backlog shows an icon instead of text; the same icons sit next to the section headers in the backlog; VoiceOver still reads the section names; seen in the iPhone simulator (demo mode); Mac and iOS builds succeed.
- Notes: read as the sidebar line "owner · Doing 1 · Ready 0", the one place the backlog is summed up as text.
- Started: 2026-12-06
- Done: 2026-12-06 · evidence: iPhone 17 Pro simulator, demo mode: sidebar row reads "demo" then play.circle 1, checklist 1, hand.raised 1 in blue, green, orange, no section words; backlog headers carry the same icons (tray, checkmark.circle, xmark.circle for Open, Done, Dropped), aligned. Missing (doc.badge.plus), failed (exclamationmark.triangle) and loading (ellipsis) icons and the VoiceOver labels ("Doing 1", "No backlog yet", ...) checked in code only, not seen or heard. Mac and iOS builds succeed with no warnings in the changed files.

### B-001 Save a real backlog change from the Mac and from the iPhone  `P1`
- Added: 2026-12-06 · source: first build
- Done when: one change saved from the Mac app and one from the iPhone app each appear as a commit in the repo on GitHub, and the followed-repos list matches on both devices.
- Notes: Mac half done 2026-12-06: commit 6413e95 "backlog: add B-005, add B-006, B-006 reordered" made by the Mac app; followed list in .tabletop/settings.json (commits 66066e2, e464415, 162ccf9).
- Done: 2026-12-06 · evidence: Mac app commit 6413e95; iPhone app (installed on Steff's iPhone 17 Pro) commits bbd705a "backlog: B-005 reordered" and 4e36f4a "backlog: add B-007"; both devices follow the list in .tabletop/settings.json (last written 162ccf9, the iPhone read it without changing it)

### B-002 Drag items between sections  `P3`
- Added: 2026-12-06 · source: SPEC.md, UI section
- Done when: in the iPhone simulator (demo mode) dragging B-006 onto Doing moves it there with a Started date; dragging B-007 (no Done when) onto Ready shows the rule message and leaves it in Open; dropping on Blocked, Done or Dropped first asks for the question, evidence or reason; dragging within a section still reorders; Mac and iOS builds succeed.
- Notes: the list is now one flat List with the section headers as rows; the List's own drag-to-move picks the section from the header above the drop. On iOS the row context menu is gone (a long press must start the drag); its actions stay in the item detail and the swipe. Mac drag is checked by build only (no UI control of the Mac from here).
- Started: 2026-12-06
- Done: 2026-12-06 · evidence: iPhone 17 Pro simulator, demo mode: B-006 dragged onto Doing lands there with Started 2026-12-06 (detail view); B-007 onto Ready shows "B-007 needs a 'Done when' before it can be Ready or Doing." and stays in Open; drops on Blocked, Done and Dropped open the Waiting on, Evidence and Drop-reason prompts (Blocked filled in: B-007 moved with its Waiting on line); B-005 dragged above B-006 within Doing reorders (Save (2)); a refused drop above the first header springs back; iOS and Mac builds succeed; 12 TabletopKit tests pass

### B-003 Give the app an icon  `P3`
- Added: 2026-12-06 · source: first build
- Done when: the asset catalog's AppIcon has the iOS 1024 image and every macOS size (16 to 512 @1x and @2x); Mac and iOS builds succeed with no AppIcon warnings; the icon shows on the simulator home screen (screenshot).
- Done: 2026-12-06 · evidence: AppIcon.appiconset holds ios-1024 plus 10 mac sizes; both builds succeeded, no icon warnings, AppIcon.icns in the Mac bundle; iPhone 17 Pro simulator home screen shows "Tabletop" with the icon · generator scripts/make-icon.swift

### B-004 Put tabletop on GitHub  `P2`
- Added: 2026-12-06 · source: first build
- Done when: `git remote -v` shows a private GitHub repo and `main` is pushed.
- Done: 2026-12-06 · evidence: origin is github.com/CoachSteff/tabletop, visibility PRIVATE; `main...origin/main` in sync · commit 57d953e

## Dropped
