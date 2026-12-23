---
title: Backlog — tabletop
project: tabletop
next_id: 25
last_groomed: 2026-12-06
---

## Doing
## Ready
### B-024 Lock items that are in a running sprint  `P1`
- Added: 2026-12-06 · source: Steff (sprint 261206-wild-dusk review)
- Done when: an item in Doing with a `- Sprint:` line opens read-only in the app (fields and priority picker disabled, no Apply) with a line "In a sprint: the sprint lead closes it"; it cannot be dragged, swiped or moved to another section, and no op the app can make changes it (a TabletopKit test applies every op kind to a locked item and each throws the lock rule, leaving the file byte-identical); an item in Doing without a Sprint line stays editable; shown in demo mode on the iPhone simulator (screenshots of a locked and an unlocked Doing item); `swift test` passes; Mac and iOS builds succeed.
- Notes: Steff changed B-019's priority from the iPhone while it was in this sprint (0fe29a4). The lock lives in TabletopKit so every screen gets it. Editing BACKLOG.md on GitHub stays the way around it.

### B-023 Show an item's own priority in its detail view  `P2`
- Added: 2026-12-06 · source: worker 261206-tall-stone, sprint 261206-wild-dusk
- Done when: in demo mode, opening a P3 item (B-007, B-008) and a P1 item shows that priority selected in the picker (screenshots), and Apply without touching the picker adds no priority change (Save stays at "Saved"); the cause is named; Mac and iOS builds succeed.
- Notes: B-016's screenshots show P2 selected for the P3 items B-007 and B-008. ItemDetailView.load() sets priority = item.priority ?? .p2, which reads right, so the cause may be in load timing or the `-demoOpen` path. If real, Apply would quietly turn a P3 into P2.

### B-014 List everything waiting on Steff across all repos  `P3`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: a "Waiting on me" view lists every Blocked item whose Waiting on starts with Steff, from all followed repos, with the repo name and question; tapping one opens the item.
- Notes: the backlog skill parks every question for Steff in Blocked, one repo at a time; this gathers them in one place.

### B-017 Hear the sidebar icons with VoiceOver  `P3`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: with VoiceOver on the iPhone, a sidebar row reads the repo, owner and "Doing 1, Ready 0, Blocked 0" (or the no-backlog, failed, loading words).
- Notes: B-005 set the labels in code; nobody has listened to them yet.

### B-018 Try drag between sections on the Mac  `P3`
- Added: 2026-12-06 · source: Claude (session 2026-12-06)
- Done when: on the Mac app, dragging an Open item with a Done when onto Doing moves it with a Started date, and dragging onto Done asks for evidence first.
- Notes: B-002 was checked in the iPhone simulator; the Mac half was checked by build only.

### B-022 Show how each repo's sprints are going  `P3`
- Added: 2026-12-06 · source: SOP review, session 261206-witty-carbon
- Done when: a per-repo view shows, over the last 30 days of Done items, the median lead time (Added to Done), the share closed on the first attempt, and the count of items whose source names a review of shipped work; the numbers match a hand count on the demo backlog and on future-thinking-studio.
- Notes: needs the backlog skill to keep `attempts:` on Done items (backlog-sprint-skills B-003); until then, show lead time only.
## Open
### B-006 add settings option for the UI to be more or less spatious (compact, normal, spatious)  `P2`
- Added: 2026-12-06 · source: Steff (Tabletop)
- Done when: (not yet defined)
- Checked: 2026-12-06

### B-007 Make iPad version  `P3`
- Added: 2026-12-06 · source: Steff (Tabletop)
- Done when: (not yet defined)
- Checked: 2026-12-06

## Blocked

## Done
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
