# Tabletop — spec

A native macOS and iOS app that reads and edits the `BACKLOG.md` of Steff's GitHub repositories,
following the format and rules of the global `backlog` skill
(`~/.agents/skills/backlog/SKILL.md`). Decided in the interview of
2026-12-06.

## Platform

- One SwiftUI multiplatform Xcode project, targets macOS and iOS. Xcode 27.2 on this Mac.
- Distribution: the paid CS Workx (BE) team (since 2026-12-21, B-039). Mac: a notarised
  Developer ID download and the Mac App Store. iPhone and iPad: TestFlight and the App Store;
  a cable install with `scripts/install-iphone.sh` lasts a year.

## Connection

- GitHub only, on both platforms. No local folders.
- Auth: a classic personal access token with the `repo` scope, so one token reaches every repo
  of CoachSteff and of the organisations Steff belongs to (a fine-grained token is limited to
  one owner). Pasted once in Settings and stored in the Keychain. Never logged or shown again.
- Following repos has one place, the sidebar (B-066): its + opens "Add repos", every repo of every connected
  service with a Follow button, and its search also offers repos not followed yet. Settings only links to that sheet.
- Settings sync through GitHub, not iCloud (decided while on a free account; still fine). The followed-repos list lives in
  `.tabletop/settings.json` in one private "settings repo" that Steff picks once per device
  (default: a repo named `tabletop-settings`). The app reads it at launch and writes it when the list
  changes, with the same sha check as the backlog. The token stays per device.
  The settings repo must be private: before each write the app asks the service, and writes nothing
  when the repo is public (on GitLab also "internal") or the service does not say.

## Reading and writing

- Read `BACKLOG.md` from the repo root via the GitHub Contents API, keeping its blob `sha`.
- No backlog in a repo: show that plainly with a "Create backlog" button, which writes an empty
  file in the skill's format (frontmatter `title`, `project`, `next_id: 1`, `last_groomed`, and
  the six sections). When someone added a BACKLOG.md meanwhile (B-170), Create writes nothing: that file
  shows, with "This repo already has a backlog.", and items added in the meantime go on top of it.
- Applied edits save by themselves, 10 seconds after the last one, so a run of quick edits
  becomes one commit; leaving the app (iOS to the background, Mac app losing focus) saves at
  once. A save writes one commit with a message that cites the IDs touched, e.g.
  `backlog: B-007 to Ready, add B-012`.
- Undone or discarded while the save that writes it is on its way (B-167): the edit is gone from the board at
  once and counts as unsaved until the next save takes it out of the file, as `undo B-007 to Ready`. That save
  is merged like any other. Creating the file is the one edit that cannot be undone once its save has started.
- Conflict: the write sends the `sha` it started from. If GitHub has a newer version, the app
  fetches it and reapplies Steff's changes per item. When both sides changed the same item, it
  asks which version wins.
- BACKLOG.md gone from a repo whose board is open (B-136), found by a refresh, a reload or a save: the
  board stays as the copy from before, in every view, with a note above it that says so and counts the
  unsaved edits. Nothing saves while the file is known to be gone, so no save recreates it; edits stay
  possible and last until the app closes. GitHub itself would create the file again, whatever revision
  the save names, so before each write of an existing file the app looks whether it is still there. "Check again" reads the repo once more; once the file is back,
  its text shows or the edits merge as in any save. "Put it back" asks first, then writes the board as
  shown, edits included, as a new file: a create, so a file that came back meanwhile is merged with and
  never written over. "Close this copy" gives the copy up, and asks first when edits would be lost.
- A token that can no longer see the repo is not a lost file (B-181). The services answer 404 for both,
  so only when a BACKLOG.md that was there is not found (a save, a refresh or reload, "Check again",
  "Put it back") is the service asked for the repo itself; loads and saves that work ask nothing extra.
  When the repo is not to be seen, the board and its unsaved edits stay and nothing is written, the note
  speaks of access (lost, or the repo was removed or renamed) and offers no "Put it back". When that
  question fails too (offline, rate limit), neither is claimed: the board stays and the reason shows.
- The parser must round-trip: anything it does not understand (extra lines, unknown fields,
  `Sprint:` lines) is written back byte for byte.
- A single-line field keeps one line: line breaks typed or pasted into it become spaces. Notes may
  continue on lines indented two spaces under `- Notes:`.
- A repo that keeps its tasks in MrLesk's Backlog.md format opens as a read-only board. It can
  be searched by ID and title among the tasks already loaded; it says how many of how many that
  is, and searching never loads anything. On the iPhone the toolbar, with Reload in it, makes way for
  the search field; pulling the list down reloads the board, also while searching (B-130).
- Such a board reads the newest 100 task files first, one request each, because the status is only
  inside each file. While everything read so far has the last status of the config (finished), it
  reads on by itself, 100 at a time, until an unfinished task turns up or every file is read, up to
  500 files; after that Show more reads 100 more (B-132). While files are unread, every count in a
  heading says "so far".
  - Requests per opening: 1 for the task folder + min(files, 500, 100 × k), where k is the step that
    holds the first unfinished task. So 501 at most. Opening the board again asks only for what is
    still missing; a reload asks 1 more, for the config, and reads again what was on the board (at
    least that; it reads on by the same rule). A file over 1 MB takes GitHub one request more.
  - Why 500: it is a tenth of the 5000 requests an hour GitHub allows a token, which all of Steff's
    devices share, and it stays under GitHub's 900 a minute.

## Format version

- The frontmatter of `BACKLOG.md` may carry `format_version`, a whole number (B-120). The version
  this app knows is **1**.
- No key: a file from before versions. It reads and saves exactly as it always did, and no ordinary
  edit adds the key or changes it.
- Any other value (2 and up, 0, empty, text, or two keys that contradict each other) is a version
  the app does not know. The file is then read-only: the app shows its text and says to update
  Tabletop, and every edit and every write is refused. If a file turns out to have such a version
  when edits are being saved, nothing is written and the edits stay in the app until it closes.
- `"1"` in quotes counts as 1. Only a key at the top level of the frontmatter counts.
- Reading version 1 is always on. Writing it sits behind one switch,
  `BacklogFormat.writesNewFormat`. Off, a new file gets no key and the upgrade below is refused in
  TabletopKit itself, not only hidden in the app.
- The switch is off in every real build. It is on only in a Debug run with the launch argument
  `-demo` itself, which writes to no real repository. The other demo arguments do not turn it on:
  `-demoSetup` can reach real repositories with a real token. Why off: for now the new format is
  designed and tested only, and nothing new may reach a real repository (Steff, 2026-12-22). The
  backlog skill, which edits the same files, does not describe the key yet either.
- A file without the key gets it in one way only: an explicit upgrade edit (`upgradeFormat`), which
  adds `format_version: 1` and changes nothing else. It comes before the first edit that needs
  version 1, in the same save. It is no edit of Steff's: the unsaved count and the commit message leave it
  out (B-168). On a file that already has version 1 it does nothing. While unsaved,
  it goes again when no edit that needs version 1 is left (undone, or left out in a merge). With the
  switch on, a newly created file gets the key straight away.

## Dependencies

- An item can name the items it depends on, in one line of IDs separated by commas (B-122), part of
  format version 1:

  ```
  ### B-012 Keep the search field visible while scrolling  `P2`
  - Done when: the search field stays at the top of a long list.
  - Depends on: B-006, B-004
  ```

- An ID is `B-` with digits, and stands for the item with exactly that ID. Spaces around it do not
  matter, and an ID written twice counts once. The order is kept.
- Anything else is ordinary text: `Depends on: the new server`, or `B-005 and the new server`. It is
  shown under Record like any other field, has no links and is never rewritten. An item's first line
  that is purely IDs is its list; a second one is text too. `Waiting on` is unrelated and unchanged.
- The app shows the list in the item sheet, also for closed items and in files without a
  `format_version`. An ID opens its item on top of the sheet, so nothing typed there is lost. An ID
  that is in none of the six sections is marked "Not in this backlog" and is no link: it may have
  been archived, and the app does not read the archive.
- The list only informs. It does not block an item, change the order or reach into other repos.
- Writing the line sits behind the switch above, `BacklogFormat.writesNewFormat`, so no real build
  writes it or shows a control for it. TabletopKit refuses it with the switch off, whichever edit
  asks for it. One edit writes the line, `setDependencies`; the general `setField` never does.
- With the switch on: the edit replaces the whole list, and an empty list removes the line. An item
  cannot depend on itself, nor on an ID that is not in the file, except one that was on its line
  already. Closed items and items locked by a sprint refuse, as for every edit. A file without
  `format_version` gets the upgrade in the same save, before the line.
- When a merge gives an item added in the app a new ID, the lists set in the same session follow it.
  When an item that was named left the file meanwhile, that edit is left out and reported.

## Checklists

- An item can hold two checklists, each optional, part of format version 1 (B-121):

  ```
  ### B-005 Fix the delete crash on an empty list  `P1`
  - Added: 2026-11-20 · source: Steff
  - Acceptance criteria:
    - [x] deleting from an empty list shows the empty state
    - [ ] `npm test` passes
  - Definition of Done:
    - [ ] both builds pass
  ```

- Acceptance criteria answer "is it what was asked", Definition of Done "is it finished properly".
- The header starts at the beginning of its line and has nothing after the colon. The lines below it are
  indented, by two spaces when the app writes them. Each is one criterion on one line: `- [ ]` is not
  checked, `- [x]` or `- [X]` is, and some text has to follow. The list ends at the first line that is not
  indented; a blank line does not end it.
- Any other line in a list, such as `- [-]`, an empty box or a wrapped second line, is left where it is and
  not shown.
- A header with text after the colon, or without a single line as above, is ordinary text: it shows under
  Record as before. So is a second header of the same name; the first one with a list counts. A checklist
  line under another header, or under none, is ordinary text too.
- `Done when` stays valid, alone or beside the lists. Nothing turns one into the other.
- An item with at least one acceptance criterion has criteria, ticked or not. It may be Ready or Doing
  without a `Done when`, also with the switch below off. A Definition of Done alone is not enough. On a
  Ready or Doing item the last of the two, `Done when` or the last acceptance criterion, cannot be emptied.
- The app shows both lists in the item sheet, also for closed items and in files without a
  `format_version`, and next to the evidence when an item is closed. A row without a `Done when` says how
  many acceptance criteria are checked. Closing an item with lines not ticked is allowed.
- Writing the lists sits behind the switch above, `BacklogFormat.writesNewFormat`, so no real build writes
  them or shows a control for them. TabletopKit refuses it with the switch off, whichever edit asks for it.
  One edit writes them, `editChecklist`; the general `setField` never does.
- With the switch on: an edit ticks, unticks, adds, changes or removes one line and leaves every other line
  as it is written. A new line goes at the end of its list; a new list goes below the item's other lines. A
  line break in the text becomes a space, and a line cannot be empty. The header goes with the last line,
  unless other text is left below it. Closed items and items locked by a sprint refuse, as for every edit.
  A file without `format_version` gets the upgrade in the same save, except when a line is only removed.
- In the item sheet the lists belong to the form: Apply or a status action saves them, Cancel does not.
- An edit finds its line by its text, so in a merge it goes together with someone else's change to another
  line. When the line is gone, or there are now more or fewer lines with that text, the edit is left out and
  reported; the app does not guess.

## Rules the app enforces

- IDs come from `next_id`, which the app increments. An ID is never reused or edited.
- A section is the status. Moving an item moves its block.
- An item can enter Ready only with a real `Done when` or an acceptance criterion; without either it
  stays in Open.
- An item can enter Done only with a `Done:` date and an evidence line.
- Delete means Dropped, with date and a required reason. Nothing is ever erased.
- Priority P1, P2, P3. The app warns when there are more than three P1 items.
- Open and Blocked items carry a `Checked:` date; the app offers to stamp it.
- `Sprint:` lines are shown as a badge on the item and never edited.
- Out of scope for v1: archiving Done and Dropped older than 30 days. That stays the groom's job.

## UI

- Sidebar (Mac) or root list (iPhone): followed repos, with a dot for "has backlog" and the
  count in Doing and Ready.
- Backlog view: a list per section. Doing, Ready, Open and Blocked expanded; Done and Dropped
  collapsed. Drag to reorder within a section (that is the priority order) or onto
  another section; a drop that a rule needs more for first asks for it (Waiting on, evidence,
  reason) or is refused with the rule's message. Moving also goes through the item's menu or a
  swipe. On iOS the item menu lives in the item detail, since a long press starts the drag.
- A message with OK only closes with Return or Escape on the Mac. With Open Settings beside it, Return opens
  Settings and Escape closes the message.
- The backlog view has a list, a Kanban and a Flow view of the same items, chosen in its toolbar (⌘1, ⌘2, ⌘3):
  a segmented control, or on iPhone and at other compact widths one button that shows the current view
  and opens a menu with the same choices;
  search, sheets, questions and rules are the same in each. Kanban has a column for Doing, Ready, Open,
  Blocked and Done; a card dropped on another column goes to its end, and at iPhone width one column shows
  at a time and cards move through their menu. Each board keeps its own choice on the device, by repo id;
  a value this version does not know reads as the list.
- Flow draws the items in Doing, Ready, Open and Blocked from left to right: an item stands right of
  everything it depends on, with a line and an arrow from each. Its card has the ID, title, priority and
  section; tapping it opens the item. An ID in none of the six sections is a dimmed, dashed place that says
  "archived or missing". A dependency that is Done or Dropped has no place of its own: the card names it in a
  quiet line. Items without a dependency stand in the first column, below the ones something depends on.
  Otherwise a column keeps the order of the file, unless another order makes fewer lines cross.
- A flow wider than its board never rests with a card cut off at the left or right edge. As many whole columns
  as stay readable fill the board, two on an iPhone and one at the largest text sizes, and the next column starts
  beyond the edge; only lines run off it, which shows that there is more. Scrolling sideways stops at a column,
  also after a search, an arrow key or another window size, and scrolling up and down stays free. `FlowFit` in
  TabletopKit has the numbers. A flow that fits keeps the normal card width.
- Items that depend on each other in a circle, and an item that names itself, still all show: their lines are
  red and dashed, and a sentence above the flow names them. A backlog where no item still to do depends on
  anything gets one sentence instead of a flow. A search dims what does not match, scrolls to the first match
  and moves nothing. TabletopKit decides the places and lines (`DependencyFlow`). Nothing can be changed or
  dragged in Flow itself.
- Item detail: title, priority, Done when, both checklists, Notes, Waiting on, Depends on (links), dates,
  read-only sprint badge. Waiting on can be edited in Blocked only; outside Blocked the question is
  read-only, with its answer when it has one. An answer typed while a refresh took the item out of
  Blocked, or gave its question to someone else, stays in the sheet with why it can no longer be
  sent: clear it, or save the other changes without it. On a closed item or one in a sprint it is
  only shown. An edited question whose item left Blocked meanwhile is kept and shown the same way, and
  nothing is saved while silently leaving it out. A question or an answer that runs over more lines
  shows whole, as one line, and editing the question replaces all of its lines. A heading or a rule
  ends that text, as a blank line does.
- Add item: title, priority, optional Done when. Lands in Open, or Ready if Done when is filled.
  Its `source:` is `<name> (Tabletop)`.
- Waiting on me: the Blocked items whose `Waiting on:` starts with the name under "Your name" in
  Settings (whole word, case ignored). The count badge, the answer field, the needs-you notification
  and Autopilot's "Needs you" follow the same name; an empty name matches nothing, and the list then
  points to Settings. With no saved name, the Mac starts from the first word of the account's full
  name. iPhone and iPad give no account name: an install that already follows a repo or holds a token
  starts from "Steff" (the only user before the setting), a fresh one starts empty (B-146). Demo and
  sample backlogs always use "Steff".
- No Save button: a status shows unsaved (with a count), saving, saved, or not saved with Retry.
