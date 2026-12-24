# Changelog

All notable changes to Tabletop are listed here. Format: [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/); versions follow [Semantic Versioning](https://semver.org). Every line ends with its backlog ID.

## [Unreleased]

## [0.15.0] - 2026-12-24

### Added

- Flow, a third view beside List and Kanban on Mac, iPad and iPhone (Cmd-3): it shows which items depend on which, from left to right. Sideways scrolling always stops at whole cards, and large backlogs open quickly. On a small iPad board, search is now a button, so all three views fit on the bar (B-179, B-182, B-183)

### Changed

- An answered question and its answer now read as normal paragraphs under their labels in the item sheet, on the iPhone and the Mac (B-175).
- A repo that could not be loaded keeps its warning while a refresh tries it again, instead of flickering through Loading (B-169).

### Fixed

- In Kanban, the keyboard focus ring is whole on the first and last card of a column, and a long column scrolls along with the arrow keys, on the Mac and iPad (B-178).
- On the Mac, the search field, the save state and the view control all stay on the board's bar in a window of the default size, also while you search (B-176).
- Creating a backlog in a repo that got one in the meantime now shows that backlog and says only that it already exists, in English, Dutch and French; a blank file found there is no longer written over (B-170).
- On the Mac, Return now closes a message that has only OK, and Escape still does too (B-177).
- A question you were editing is no longer dropped without a word when its item leaves Blocked: the sheet keeps it, says why it cannot be saved, and lets you clear it or save the rest (B-172).
- When your token can no longer see a repo, the board now says it has no access instead of claiming BACKLOG.md was removed, on GitHub, GitLab and Forgejo (B-181).
- A question or answer that runs over more than one line in BACKLOG.md now shows in full, and editing the question replaces all of its lines; a heading or divider line under it is never taken along (B-173).
- A save that cannot reach GitHub, GitLab or Forgejo now says so in one plain sentence in the app's language, naming the service instead of showing a raw network error (B-165).
- Undoing an edit while its save is on its way now takes it out of the file with the next save, and the edit made after it is no longer lost; Discard all changes during a save works the same way (B-167).
- A save no longer brings back a BACKLOG.md that was deleted on GitHub meanwhile; the board says the file is gone instead (B-180).

## [0.14.0] - 2026-12-23

### Added

- When BACKLOG.md disappears from a repo, the board stays with a note and offers Check again, Put it back and Close this copy, without losing unsaved edits (B-136).
- A board can switch between List and Kanban, on the Mac, iPad and iPhone: Kanban shows Doing, Ready, Open, Blocked and Done as columns of cards, a card can be dragged to another column where the item sheet would allow that move, and each board remembers its view (B-163).
- An unanswered question stays readable in the item sheet after its item has left Blocked (B-128).
- Settings on iPhone and iPad show the app version and build under About, as the Mac does (B-159).

### Changed

- The refusal to move an item to Ready or Doing names both ways to give it criteria, a Done when or an acceptance criterion, and the English checklist heading reads Definition of Done (B-138).
- The README notice names the Tabletop name and icon as reserved, beside the CoachSteff brand (B-162).

### Fixed

- On a small iPhone at the largest text size, a failed save and its Retry button stay on the toolbar in English, Dutch and French (B-141).
- A typed answer no longer blocks the item sheet when a refresh moved the item out of Blocked: the sheet keeps the text and offers to clear it or save the rest (B-127).
- An answer is now written after the whole question when the question runs over several lines (B-129).
- On read-only Backlog.md boards the Can't be read header is announced as a heading, and on the iPhone the board can be reloaded by pulling the list down, also while searching (B-130).
- On the iPhone and iPad the autopilot form keeps runner, model, Paused by and times exactly as typed, without autocorrect or capitals (B-124).
- A followed repo that showed No backlog yet, or a Backlog.md board, picks up a BACKLOG.md added elsewhere on the next refresh, and pull-to-refresh re-reads every followed backlog (B-135).
- The Autopilot row shows the same 2+ or ? mark as Waiting on me while not every repo is checked, also for VoiceOver (B-137).
- A large read-only Backlog.md board no longer opens with bare zero counts: counts say so far while tasks are still unread, and the board reads on by itself until it finds an unfinished task, up to 500 files (B-132).
- A save that fails because the device has no internet connection now says so in a plain sentence, in English, Dutch and French, instead of an error code (B-123).

## [0.13.1] - 2026-12-23

### Added

- The website has an Open source section with the licence, the reserved brand and a link to the code, and How it was built says the public repository starts at 0.13.0 (B-157).

## [0.13.0] - 2026-12-23

### Added

- The repository has an MIT licence, a notice that reserves the CoachSteff brand and the Tabletop name and icon, a contributing note and a README (B-154).

### Changed

- Tabletop's code is public on GitHub under the MIT licence, in a fresh repository that starts at this version; the history before it stays private (B-155).
- The website's bug and idea links now open Tabletop's own forms in the public feedback repo (B-145).

### Security

- With no settings repo chosen Tabletop now looks for one named tabletop-settings, and it never writes your list of followed repos into a public repo (B-158).

## [0.12.1] - 2026-12-23

### Fixed

- Items you added yourself no longer show the agent mark when the name in Settings is not Steff: the source line is matched against your own name (B-149).
- Pausing autopilot from the app records the name in Settings as who paused it, and Autopilot shows "you" for your own pauses whatever your name (B-150).
- Changing the name in Settings with notifications on no longer sends a notification for every question that already waited on that name (B-151).

## [0.12.0] - 2026-12-22

### Added

- Settings has a Your name field, and Waiting on me, its count, the answer field, notifications and Autopilot's Needs you look for that name instead of always Steff; on the Mac it starts as the first name of your account (B-146).

### Changed

- The app icon is now layered for the Liquid Glass look on macOS 26 and iOS 26 and later: a deeper tile in dark mode and real tinted and clear versions; older systems keep the flat icon (B-148).

### Fixed

- On iPad the Doing, Ready and Blocked counts on a selected repo now stay readable when the row has keyboard focus (B-147).
- On iPhone at the largest text sizes the unsaved count and Saving stay on screen as a clock with the number and a spinner, instead of hiding in the menu; VoiceOver still says the words (B-140).

## [0.11.0] - 2026-12-22

### Changed

- Tabletop has a new app icon: a table with a small backlog on it and one card being picked up, on a teal to lime tile, crisp down to 16 px (B-142).
- The website at tabletop.coachsteff.live is rebuilt in the style of Dayshade and Agentshade: real screenshots of the Mac, iPhone and iPad, the story behind the app, what it does, privacy, settings and shortcuts, install steps, questions and answers and how it was built; the privacy policy now names every service Tabletop can connect to (B-144).

## [0.10.0] - 2026-12-22

### Fixed

- On iPhone a failed save now stays on screen in every language and text size, as a red warning sign beside Retry, instead of hiding in the menu; VoiceOver still says "Not saved" (B-134).
- Line breaks typed or pasted into an item's title or a single-line field now become spaces, and Notes keeps its extra lines indented, so pasted text can no longer add a section or item to BACKLOG.md or split items off (B-131).
- VoiceOver on the Mac now calls the toolbar's Retry button Retry, apart from the Not saved status beside it (B-110).
- Waiting on me no longer gives the all-clear on an old copy: a repo whose refresh failed counts as not checked, with the reason, until it is read again (B-104).
- Move to in the item sheet now saves what you typed, such as a new Done when, together with the move, and keeps it when the move is refused (B-111).
- Done and Drop on a Blocked item without a Done when now go through with a typed answer, which is kept with its question (B-113).
- A question asked again after an earlier answer is no longer shown beside that old answer when the item leaves Blocked without a new one (B-112).
- On iPhone the autopilot's check and deploy command fields keep a command as you type it, with no autocorrection or capital letter (B-114).
- Settings no longer says "not saved" after a successful save when an older read of the settings file arrives late (B-109).
- Entries in the shared settings file that this version cannot read are kept when it saves, so an older Tabletop no longer drops a newer one's repos (B-108).
- A follow or unfollow that could not be saved is now saved by itself at the next refresh, once, instead of waiting for your next change (B-107).
- A Backlog.md board on GitLab loads with about half the requests: the default branch is looked up once per load instead of once per task file (B-118).
- Saving a BACKLOG.md that is too large for the service now says so plainly and keeps your changes; on github.com a file over 100 MB is refused before anything is sent (B-106).

### Added

- An item can hold Acceptance criteria and Definition of Done checklists; Tabletop shows each line with its checked state, and an acceptance criterion counts as a criterion for Ready. This version shows the lists but does not add or tick them in your files yet (B-121).
- An item's "Depends on" line (B-005, B-012) shows as links that open the named items, and marks an ID that is not in this backlog; Waiting on stays as it was. This version shows the line but does not add it to your files yet (B-122).
- A read-only Backlog.md board can be searched by ID and title among the tasks already loaded; it says how many of how many tasks that covers, and searching never loads or writes anything (B-117).
- BACKLOG.md can carry a format version (format_version in its header); a backlog made for a newer Tabletop opens read-only with a plain message and is never written to. This version still writes files exactly as before (B-120).

### Changed

- The Waiting on me count in the sidebar shows when it is incomplete ("2+", or "?" while nothing is known yet), and VoiceOver says not all repos are checked (B-103).

## [0.9.0] - 2026-12-22

### Added

- A repo that keeps its tasks in the Backlog.md format of MrLesk now shows what it holds and where, instead of offering to create a second backlog; when both formats are there you can look at either (B-098).
- Such a Backlog.md board now opens read-only: its tasks with their own IDs and statuses in the board's order, each with its acceptance criteria and Definition of Done as checklists, its dependencies and a link to the file. Tabletop never writes to it (B-099).

### Fixed

- While searching, section titles no longer show a disclosure arrow or act as a button that does nothing; VoiceOver reads them as headings (B-100).
- VoiceOver can open a backlog row on the Mac, and on iPhone a row is one VoiceOver stop with its swipe actions kept (B-074).
- The autopilot fields on iPhone keep their label visible once filled in (B-077).
- The Sync explanation in Settings no longer starts with a stray space (B-083).
- Block, Done and Drop from the item sheet keep the title and Notes you typed: the prompt opens on top of the sheet, Cancel returns to your draft, and a refusal changes nothing (B-096).
- An answered item shows its question right above the answer (B-073).
- A BACKLOG.md without the layout of a backlog is shown as unreadable and never written to; you can choose to keep its text and add the sections, after a confirmation that says what will change. New items never reuse an ID that appears anywhere in the file (B-068).
- A follow or unfollow that could not be saved now survives a refresh and a relaunch and goes out with the next save; Settings says it is not saved yet instead of "In sync" (B-102).
- A BACKLOG.md larger than 1 MB on GitHub (or 10 MB on Forgejo or Codeberg) is now read in full instead of opening as an empty backlog that the next edit would overwrite (B-105).
- Waiting on me now names the repos it could not check, with one Try again, and no longer says nothing is waiting while repos are still loading or failed (B-097).
- Saving the followed-repos list now stops after three conflicting tries and says so in Settings, instead of retrying without end (B-090).
- Followed backlogs now load at launch for a GitHub user without a settings repo, instead of showing "…" until a click (B-076).
- Pause everywhere now stops after three conflicting tries and says why, instead of retrying without end (B-101).

## [0.8.3] - 2026-12-22

### Added

- Follow all and Unfollow all are back, per service, in Add repos. Follow all asks first when it would follow more than five repos, and Unfollow all always asks (B-088).

## [0.8.2] - 2026-12-22

### Added

- Connect in Add a connection now shows that it is working: a spinner and "Connecting to …" right away, Connect cannot be pressed twice, and Cancel stops the check (B-094).

### Fixed

- A refused action in the Add item, Block, Done and Drop sheets shows why on top of the sheet, and on iPhone the sheet stays open with what you typed (B-093).
- On iPhone a long token or address stays on one line beside its label (B-095).

## [0.8.1] - 2026-12-22

### Fixed

- A refused edit in the item sheet now shows why on top of the sheet, and on iPhone the sheet stays open with your edits (B-084).
- iPhone no longer offers to save a service token as a password (B-087).
- A refused GitHub token is cleared in setup, so pasting a new one replaces it (B-091).

### Changed

- A refused token in Add a connection now says first what to do: paste a new token here (B-092).

## [0.8.0] - 2026-12-22

### Added

- After connecting another service, the same sheet lets you pick its repos straight away (B-075).
- With Codeberg selected, Add a connection says what Codeberg's terms say about AI-written projects, with a link (B-081).

### Fixed

- Pressing Apply on an item with a typed answer no longer drops the answer: it is saved together with the other edits, and the item moves to the top of Ready (B-071).
- Pressing Send answer no longer drops the other edits in the item sheet: the title, priority and notes are saved with the answer (B-079).
- On the Mac, Connect in Add a connection turns on as soon as a token is in the field, and spaces or line breaks around a pasted token are dropped (B-064).
- The GitHub token fields on the Mac also turn Save on as soon as a token is in them (B-085).
- After a service refuses a token, the field is emptied, so pasting a new one replaces it (B-086).

### Changed

- Mac Settings is now a window with a sidebar of sections (Connections, Repos, Lists, Notifications, Language, Help, About) and grouped cards that each say what a setting does (B-065).
- Follow a repo in one step with the + at the top of the sidebar (or Shift-Command-N); it shows in the sidebar at once, and Settings keeps one list to manage what you follow (B-066).
- Repos without a backlog now show with a "No backlog yet" tag instead of being hidden; Settings > Lists can hide them, off by default (B-067).

## [0.7.0] - 2026-12-22

### Added

- Start without GitHub: the first screen offers "Use another service", which opens Add a connection, and a user with only a Codeberg, GitLab or Forgejo connection lands on their repo list instead of the GitHub setup (B-060).

### Changed

- On iPhone the Address and Token fields of Add a connection show their labels, as on the Mac, and VoiceOver reads them; on the Mac the sheet's title lines up with the form (B-061).
- VoiceOver now says what "Work by hand" does and whether the repo is paused, in the autopilot panel and the backlog's More menu (B-062).

## [0.6.0] - 2026-12-21

### Added

- On the Mac, "Notify me when something needs me" (off by default): while Tabletop runs it checks followed repos every 5 minutes and posts one notification per newly blocked item waiting on you, and switching it off leaves nothing behind (B-036).
- Answer a question that blocks an item straight from Tabletop: the answer is written under the question and the item moves to the top of Ready in one commit (B-035).

## [0.5.0] - 2026-12-21

### Added

- Connect Codeberg, from Settings > Other services > Add a connection: the token is checked first, kept in the Keychain for that service only and sent nowhere else, and error texts name the service (B-054).
- Connect GitLab.com or a self-managed GitLab (17.0 or newer, also under a subpath), with projects in nested groups (B-053).
- Connect a self-hosted Forgejo (15.0 or newer), also one served under a subpath: addresses must be https, the server version is checked first, and a certificate the device does not trust is refused with a clear hint (B-055).
- An Autopilot view across all followed repos: what needs you, running sprints, recently closed items and each repo's autopilot state, with a "needs you" badge in the sidebar on the Mac and iPhone (B-034).
- "Work by hand" pauses autopilot in one repo and "Back to autopilot" resumes it; a pause written by the dispatcher shows its reason, time and who above the backlog, and "Pause autopilot everywhere" pauses every repo through the shared settings (B-033).

## [0.4.0] - 2026-12-21

### Added

- Autopilot settings per repo, from the backlog's More menu: see and edit every field of the backlog's `autopilot:` block; a save changes only those lines, a backlog without the block reads "Manual", and an invalid block is shown with what is wrong instead of being repaired (B-032).
- Items an agent added or promoted carry a quiet "By agent" note, and an agent's promotion you have not confirmed yet reads "awaiting your confirmation" (B-037).

### Fixed

- The iPhone and iPad toolbar save status keeps the same inner margin as the buttons beside it, and "Saving…" reads in full in Dutch and French (B-059).

## [0.3.0] - 2026-12-21

### Added

- A step-by-step setup from the first screen: it explains which GitHub token to create and why, opens GitHub's token page, checks the pasted token, says clearly what to do when it is wrong, lacks access or there is no connection, and opens your first backlog (B-048).
- Find an item in the open backlog by ID or title, on the Mac (⌘F) and on iPhone and iPad; matches in collapsed sections show too, and reordering pauses while a search is active (B-050).
- A lesson on the agent commands `/backlog`, `/sprint` and `/sprint-lead`, in setup and in Help: where each runs, what it does, a copyable example each and links to the official skill instructions; it can be skipped and works with the sample backlogs (B-049).

### Changed

- Repositories are reached through provider-neutral connections, with GitHub as the first provider, so other hosts can follow; existing followed repos, settings and the saved token carry over (B-052).

### Fixed

- The save status in the iPhone toolbar reads in full in Dutch and French instead of being cut off (B-030).
- On the Mac, the toolbar save status sits inside its glass capsule with the same margin as the buttons beside it (B-057).
- In a narrow Mac sidebar, the "Try with sample backlogs" button wraps instead of being cut off, in every language (B-058).

## [0.2.0] - 2026-12-21

### Added

- A notarised Mac download, signed with Developer ID by CS Workx (BE), that opens on any Mac running macOS 15 or later (B-040).
- "Try with sample backlogs" on the first screen, to look around without a GitHub token; edits stay on the device (B-044).
- The website tabletop.coachsteff.live, with the Mac download, a privacy policy and a support page (B-045).

### Changed

- The Mac repo sidebar has taller rows, separate groups for the filter, Waiting on me and Repositories, and status counts lined up in one column (B-046).
- The Mac backlog list sets sections further apart than items, makes headers, titles and previews easier to tell apart, greys out empty sections, and shows long acceptance text in full in the item detail (B-047).
- Signed by CS Workx (BE) instead of a free personal account, so a cable install on the iPhone lasts a year instead of 7 days. The app asks for the GitHub token once more after the switch (B-039).

### Fixed

- Following or unfollowing a repo keeps every other setting in `.tabletop/settings.json`, such as `autopilot`, and a settings file Tabletop cannot read is left untouched with an error instead of being overwritten (B-038).
- On the Mac, the gear, Command-comma, the app menu and the expired-token alert all open the one Settings window instead of a sheet, and its title follows the app language (B-051).

## [0.1.0] - 2026-12-21

### Added

- A native Mac, iPhone and iPad app that reads and edits the `BACKLOG.md` of followed GitHub repos in the backlog skill's format, with autosave, conflict handling, undo, density settings, keyboard shortcuts and an English, Dutch and French interface. Built under B-001 to B-029, signed with a free personal account.

[Unreleased]: https://github.com/CoachSteff/tabletop/compare/v0.15.0...HEAD
[0.15.0]: https://github.com/CoachSteff/tabletop/compare/v0.14.0...v0.15.0
[0.14.0]: https://github.com/CoachSteff/tabletop/compare/v0.13.1...v0.14.0
[0.13.1]: https://github.com/CoachSteff/tabletop/compare/v0.13.0...v0.13.1
[0.13.0]: https://github.com/CoachSteff/tabletop/releases/tag/v0.13.0
