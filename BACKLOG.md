---
title: Backlog — tabletop
project: tabletop
next_id: 201
last_groomed: 2026-12-21
---

## Doing
## Ready

## Open

### B-200 Name all three views in the App Store text  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane B (B-179 review)
- Done when: appstore/metadata.md's description names List, Kanban and Flow, and the keywords include Flow while staying within 100 characters.
- Checked: 2026-12-24.

### B-199 Keep Flow's warnings and cards in view after a sideways scroll  `P2`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane B (B-179 review; lead viewed the captures)
- Done when: on a board with a circle, the circle warnings are whole and readable at every sideways position on Mac, iPad and iPhone; after any sideways scroll at least one card or a readable warning is in view (also at the largest text size and on an iPhone SE with the large board, where columns whose cards start low left the top of the screen empty); both builds pass.
- Notes: the warnings scroll with the flow, so cut words stay at the left edge. Captures: session 261224-cool-fountain data/sheet-rest-largest-text.png and sheet-rest-iphonese-light.png (large-right6, right11).
- Checked: 2026-12-24.

### B-198 Give Release probes a Keychain that cannot reach the real tokens  `P2`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane B (B-179 worker incident)
- Done when: a documented one-command recipe (script in scripts/) builds a Release copy of the Mac and iOS app for checks whose Keychain service and bundle ID are their own, so it can never read Steff's tokens; launching it shows no real repo; the shipped Release build still uses "be.csworkx.tabletop"; both builds pass.
- Notes: Keychain.swift only separates the demo service in DEBUG, so a Release build reads the real token even with -demo or another bundle ID. On 24 Dec 2026 a Release probe loaded Steff's real repo list (read only, nothing written, verified by the lead). Until this is done every worker brief that builds a Release copy says: patch `Keychain.service` to a probe service in the throwaway copy.
- Checked: 2026-12-24.

### B-197 Let Cmd-F open the search on an iPad  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane B (B-182 worker; also on main)
- Done when: on an iPad with a hardware keyboard Cmd-F opens and focuses the board's search, both when it shows as a field and as a button; both builds pass.
- Notes: on an upright iPad mini a real Cmd-F left the search unfocused while Cmd-3 worked.
- Checked: 2026-12-24.

### B-195 Keep the focus on a Kanban card moved with Cmd-Right  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane B (B-178 worker measurement)
- Done when: on the Mac the focus stays on the moved card 10 of 10 times from every column; both builds pass.
- Notes: moving the last card from Ready to Open put the focus on another card in 2 of 5 runs after B-178 (main lost it on the first move); Doing to Ready and back held 18 of 18.
- Checked: 2026-12-24.

### B-196 Give the first card the focus when a board opens on an iPad with a keyboard  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane B (B-178 review)
- Done when: on an iPad with a hardware keyboard the first card has the focus ring when a board opens, in Kanban and Flow; both builds pass.
- Notes: today the first arrow key only brings the focus to the board. B-178 also holds the top card in place for up to 1 s after the first arrow key, a workaround for iPadOS scrolling it half away.
- Checked: 2026-12-24.

### B-194 Keep the board's bar complete at other Mac window widths  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane B (B-176 measurements)
- Done when: the search field, save state and view control stay on the bar from 780 to 1300 pt, with the repo list shown and hidden, two and three views, EN, NL and FR; both builds pass.
- Notes: with two views a window of about 1000 pt writes the save state in words and the search shrinks to a button when Not saved shows (French); with three views the same at 900 pt with the repo list hidden, and below about 884 pt a focused search still pushes controls behind >>. B-176 made the French prompt read Chercher when three views leave too little room; VoiceOver keeps the full words.
- Checked: 2026-12-24.

### B-192 Keep Create in place when its edit is undone before it was saved  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane D (B-170 review, code reading, not run)
- Done when: reproduced or ruled out first; after a create that failed, Undo last change or Discard all changes goes back to No backlog yet with the Create button, not an empty board that looks saved; a kit test covers it; both builds pass.
- Checked: 2026-12-24.

### B-193 Make the large Flow timing test steady on a very busy Mac  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane D (B-170 worker: DependencyFlowTests.manyItemsAreQuick failed 2 of 4 runs on e510930 at a load above 500, session 261224-fine-moor data/logs/swift-test-repeats.log)
- Done when: the test measures CPU time or work done instead of wall time, passes 20 of 20 runs under heavy load, and still fails when the layout is made slow on purpose; both builds pass.
- Notes: B-183 made the layout faster and the test pass at normal load; the headroom is about 2x.
- Checked: 2026-12-24.

### B-191 Show a message that arrives while a sheet is open on the Mac  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane D (B-177 review; seen in a small SwiftUI sample, not yet in Tabletop)
- Done when: checked in Tabletop on the current code first; with an item sheet open on the Mac, a message set by a save is visible at once or right after the sheet closes, and Return and Escape then act on the alert that is visible; both builds pass.
- Notes: in the sample an alert asked for by the main window did not appear while a sheet was open, so a message from an automatic save could go unseen while an item is open. Related, from code reading: with an app message waiting behind a sheet that shows its own alert, Return may clear the waiting message instead of the visible alert.
- Checked: 2026-12-24.

### B-188 Let the whole Actions row in the item sheet open its menu on iPhone  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane C (B-172 review; the UI test only opened it by tapping the word, not confirmed by hand)
- Done when: a tap at the right end of the Actions row opens its menu on iPhone; both builds pass.
- Checked: 2026-12-24.

### B-189 Show Notes as a normal paragraph on the Mac  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane C (B-172 review, session 261224-active-peak data/b172/mac-press.png)
- Done when: the Notes field and the Blocked question field use the full width, left-aligned, without a repeated label inside the field, on the Mac in light and dark; both builds pass.
- Notes: the Mac shows "Notes" repeated inside the field with the text right-aligned; Done when already hides its label there.
- Checked: 2026-12-24.

### B-190 Show long Record values left-aligned  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane C (B-172 review, session 261224-active-peak data/b172/ios-light.png, third screen)
- Done when: a Record value of more than one line reads left-aligned on iPhone and Mac, VoiceOver unchanged; both builds pass.
- Notes: the same right-aligned wrap that B-175 removed for questions and answers.
- Checked: 2026-12-24.

### B-187 Make the warning triangle readable on a selected repo on the Mac  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane D (B-169 review, session 261224-focal-coral data/shots/mac/base-light-1-before.png)
- Done when: the failed and unreadable marks have at least 3:1 contrast on a selected sidebar row, focused and unfocused, light and dark, on the Mac; both builds pass.
- Notes: in light mode the orange triangle nearly disappears on the purple selected row; same before B-169.
- Checked: 2026-12-24.

### B-186 Do not offer to create a backlog in a Forgejo repo the token cannot see  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane A (B-181 review)
- Done when: a kit test where a hidden Forgejo repo gives a load failure about access, while an empty visible Forgejo repo still offers Create; GitHub and GitLab unchanged; both builds pass.
- Notes: on Forgejo a lost repo and an empty one both answer 404 for the root, so a hidden repo shows No backlog yet with a Create offer; the create fails with not found and nothing is written. GitHub and GitLab already show a load failure.
- Checked: 2026-12-24.

### B-185 Keep edits right when a save arrived but its answer was lost  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane A (B-167 review, code reading, not reproduced)
- Done when: a kit test where the write lands on the service but the call throws (a timeout) shows no doubled edit on the retry and no undone edit left in the file; both builds pass.
- Notes: after a timeout the app treats the write as not done, so a retry replays edits the file already has (an add may double) and an edit undone meanwhile stays in the file. Pre-existing. Smaller limits seen in the same review: with My version after an undo, others' changes to that item's lines are lost; while saves keep failing, an edit waiting to be taken out cannot be discarded.
- Checked: 2026-12-24.

### B-184 Check what GitLab and Forgejo answer when a save hits a deleted file  `P3`
- Added: 2026-12-24 · source: sprint 261224-deep-bison, lane A (B-180: GitHub answered 201 and recreated the file, against what the stubs assumed)
- Done when: the answer of a real GitLab and a real Forgejo server to a save with an old revision on a deleted file is recorded, the stubs match it, and neither recreates the file without asking, with a kit test each; both builds pass.
- Notes: needs a throwaway repo on each service and Steff's OK first.
- Checked: 2026-12-24.

### B-171 Be ready for the AppKit list warning becoming an assert  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane D (B-133, docs/appkit-list-warning.md)
- Done when: the small sample in docs/appkit-list-warning.md has been run on the next macOS beta; if it asserts there, the repo list and the Backlog.md task board are worked around and log nothing in 10 launches each; both builds pass.
- Notes: today it is only a log line, from AppKit itself. Open question for Steff: report the sample to Apple through Feedback Assistant.
- Checked: 2026-12-23.

### B-166 Make sure every device runs Tabletop 0.10.0 or later before the new-format switch  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane D (B-139 report, docs/backlog-format-readers.md)
- Done when: before BacklogFormat.writesNewFormat is turned on in a real build, Settings on Steff's Mac, iPhone and iPad each shows 0.10.0 or later, written down with the date; an older Tabletop cannot move an item that has only checklists to Ready or Doing.
- Notes: the other changes the report lists before the switch live in other repos (skills, public skills, workspace census script) and went to the orchestrator.
- Checked: 2026-12-23.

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
### B-179 Show Flow in released builds  `P2`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane A (B-164 review)
- Depends on: B-164
- Done when: Steff has approved the Flow screenshots; BoardLayout.showsFlow is on in Release; a real click on a Mac card opens its sheet; on the iPhone a flow wider than the screen scrolls sideways with no card cut off at rest; the save state and the view control stay on the bar in EN, NL and FR on the Mac at 900 pt, an upright iPad and an iPhone SE; SPEC.md no longer says hidden; both builds pass.
- Done when (sharpened 2026-12-24): (1) showsFlow on in Debug and Release without -demo, a stored flow opens as Flow, Cmd-3 works, shown in Release builds on Mac, iPad and iPhone in EN, NL, FR; (2) at rest no card cut off at the left or right edge on iPhone 17 Pro, iPhone SE, upright iPad mini and the Mac at 900 pt, at the first position and after each sideways scroll, vertical scrolling free, also with the cycle and large boards and at the largest text size; (3) save state and view control on the bar in EN, NL, FR on the Mac at 900 pt, upright iPad mini and iPhone SE, in each save state; (4) a real click on a Mac card opens its sheet; (5) SPEC.md no longer says hidden; (6) icon, search fading and the place of items without links unchanged; (6b) the focus ring on a Flow card is whole at all four window edges after walking there with the arrow keys, on the Mac and iPad (lane B, B-178 review: on the Mac the top edge hides under the toolbar); (7) Debug and Release builds on both platforms and kit tests pass. Steff approved the Flow screenshots on 2026-12-24.
- Notes: Steff decided 2026-12-24 (via orchestrator): the Flow symbol stays as it is, pointing down; a search keeps fading non-matching cards; items without links stay at the bottom of the first column; B-164 screenshots approved. Fix first: on the iPhone the right-hand card runs off the screen edge.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: Lane B review of 4565752: Flow offered in every build (Release captures EN/NL/FR on Mac, iPad mini, iPhone 17 Pro, SE); 0 cut cards at rest on four devices, light and dark; bars whole in every save state, view and language; focus ring whole at all four edges on Mac and iPad; Mac List/Kanban/search 0 px different from main; real mouse click opened a card's sheet on 74817a4 (repeat on 4565752 waits for Agentshade's overlay to be off: on Steff's return checklist); lead gate on merged main: 572 tests, Debug and Release builds for macOS and iOS Simulator · commit bbe2b0b
- Released: v0.15.0

### B-182 Keep the view control readable on an iPad mini when a save failed  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane A (B-136 review, session 261223-witty-gecko data/shots/a2cmp-ipad-light-base.png)
- Depends on: B-164
- Done when: with Flow on, the three view segments keep their normal width in List, Kanban and Flow on an upright iPad mini while Not saved and Retry show, light and dark; both builds pass. Before B-179 switches Flow on.
- Done when (sharpened 2026-12-24): (1) upright iPad mini, Flow on, Not saved and Retry showing: the three segments as wide as in the Saved state (measured frames, within 1 pt) in List, Kanban and Flow, light and dark, EN, NL and FR, repo list hidden and showing; (2) warning, Retry, search and view control all on the bar, nothing overlapping; (3) the Mac bar from B-176 and the iPhone unchanged; (4) both builds and kit tests pass.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: lead saw the upright iPad mini before/after pairs (light FR, dark EN, repo list hidden and showing, Flow and List, save failed) and the iPad Air pairs (session 261224-windy-pond data/before-after-mini.png, pair-air.png): the three view segments keep their full width with Not saved and Retry, the search becomes a magnifier button; worker measured 180 situations (3 views, 5 save states, EN/NL/FR, list hidden and showing, light and dark): segments 42 pt or more against 22 pt on main; iPhone unchanged, Mac untouched (iOS-only code); swift test 567/567 and both Debug builds on merged main · commit 24f6f2e
- Changelog: none, internal
- Released: v0.15.0

### B-178 Show the whole focus ring on the top card of a Kanban column  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane A (B-163 Mac drag test, session 261223-apt-shore data/mac/d9-done-cancelled.png)
- Done when: the keyboard focus ring is complete on the first and last card of a Kanban column, on Mac and iPad; both builds pass.
- Done when (sharpened 2026-12-24): (1) the focus ring complete on all four sides of the first and last card of a Kanban column, on Mac and iPad, light and dark, also at both ends of a column long enough to scroll; (2) cards keep their place and size at rest (before/after captures); (3) both builds and kit tests pass.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: lead saw the Mac and upright iPad mini light sheets (session 261224-onyx-orchid data/sheet-mac-light.png, sheet-ipad-light.png): the focus ring is whole on the first and last card of a short and a 30-card column, at the top, the bottom and halfway; lane saw dark too; at rest 0 pixels moved against main on iPhone, iPad (long column) and Mac; a long column now scrolls with the arrow keys; swift test 567/567 and both Debug builds on merged main · commit 3769f74
- Released: v0.15.0

### B-176 Keep the search field and view control on the bar at the default Mac window size  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane A (B-163 review, session 261223-apt-shore data/mac/narrow.png)
- Done when: at the 900 pt default Mac window the search field, save state and List/Kanban control are all on the board's bar, also while searching, in EN, NL and FR; both builds pass.
- Done when (sharpened 2026-12-24): (1) Mac, 900 pt window with the repo list showing, List and Kanban: search field, save state and view control all on the bar, none behind >>, at rest, with the search field focused and empty, and with a search typed; (2) the same for Saved, an unsaved count, Saving and Not saved with Retry, in EN, NL and FR, the search field a field and not only a magnifier; (3) it holds with two views and with three (Flow on); (4) at 1300 pt the bar looks as before, iPhone and iPad unchanged; (5) VoiceOver names, help tags, Cmd-F, Cmd-S, Cmd-1/2 unchanged; (6) light and dark, both builds and kit tests pass.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: lane B saw 360 bars at 900 pt in light and dark (two and three views; List, Kanban, Flow; Saved, unsaved, Saving, Not saved with Retry; at rest, focused, typed; EN, NL, FR), all on the bar with the search as a field (session 261224-lively-eagle data/sheets/); lead saw the French three-view Not saved captures with the search focused, also with a 26-character repo name (lively-eagle data/full/light-fr-three-list-failed-focus.png, brave-frost data/b176/mac/long-branch-three-failed-focus.png); 1300 pt pixel-identical to before; layout code macOS-only; VoiceOver names unchanged apart from the search now being a field; swift test 567/567 and both Debug builds on merged main fa77d7e; macOS 15 and 26 not tested · commit fa77d7e
- Released: v0.15.0

### B-170 Say one plain thing when Create meets a backlog that already exists  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane C (B-135 review, session 261223-clear-ripple data/shots/after-iphone-create-2-merged.png; same on main)
- Done when: creating a backlog in a repo where one already appeared shows the found backlog with one plain sentence or none (not "Merged with the newer version on GitHub. Some edits no longer fit..."), in EN, NL and FR; both builds pass.
- Done when (sharpened 2026-12-24): (1) Create in a repo where a BACKLOG.md appeared meanwhile shows the found backlog, marked Saved, with exactly the one sentence This repo already has a backlog. in EN, NL and FR, no Merged with text; (2) nothing is written, the found file's bytes unchanged; (3) items added while the create was on its way are kept on top of the found backlog and saved, other edits that no longer fit reported as today without the create among them; (4) a found file that cannot be read or is made for a newer version, with no other edits, shows that file's own screen; (5) unchanged: Create in a repo with no file still writes one, an ordinary merge with left-out edits keeps its message; (6) kit tests cover 1 to 3; captures EN, NL, FR on iPhone 17 Pro and Mac, light and dark; both builds pass.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: lead saw the iPhone EN, NL, FR captures (online and after a failed offline create) and the Mac dark captures (session 261224-fine-moor data/shots/ios-light-lang.png, mac-dark.png): the found board shows marked Saved with only This repo already has a backlog. / Deze repo heeft al een backlog. / Ce dépôt a déjà un backlog.; CreateMeetsFileTests (7) pass: nothing written, the found file unchanged, an item added meanwhile kept on top and saved, other left-out edits reported without the create; unreadable or newer files show their own screen (iPhone); Create without a file still writes one; swift test 567/567 and both Debug builds on merged main · commit 388860a
- Released: v0.15.0

### B-177 Let Return close a message on the Mac  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane A (B-163 Mac drag test; the "Tabletop" alert in Tabletop/ContentView.swift gives its only button the cancel role)
- Done when: on the Mac, Return and Escape both close a message that has only OK, and Return picks Open Settings or OK deliberately when both are there; both builds pass.
- Done when (sharpened 2026-12-24): (1) Mac, a message with only OK (the app alert in ContentView.swift and the refusal alert on the item sheets in ItemViews.swift): Return closes it and Escape closes it, alert present before and gone after, read from AX; (2) with Open Settings and OK: Return picks Open Settings, Escape picks OK; (3) the same checks recorded on the unchanged base; (4) the key does nothing to the board or sheet behind it; (5) iPhone messages keep their buttons, order and actions; (6) kit tests and both builds pass, no change to Localizable.xcstrings.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: posted-key checks read from AX on the Mac (session 261224-mild-cosmos data/log/mac-new.log): a message with only OK, in the main window and on the item sheet, closes with Return and with Escape; with Open Settings and OK, Return opens Settings and Escape closes it; base recorded (mac-base.log: Return did nothing on a lone OK); the item sheet and its draft stay; iPhone messages unchanged (session 261224-apt-flint data/b177/iphone.png); lead read the Mac-only key listener (ContentView.swift, ReturnCloses: Return and keypad Enter, alert panels only, removed when the message goes); swift test 560/560 and both Debug builds on merged main; no xcstrings change · commit 0acc4ce
- Released: v0.15.0

### B-172 Do not drop an edited question without a word  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane B (B-127 review, code reading of ItemEdit.ops, not reproduced)
- Done when: a kit test with an edited Waiting on on an item that left Blocked either refuses aloud or keeps the text for the user to see; the sheet shows it on Mac and iPhone; both builds pass.
- Done when (sharpened 2026-12-24): (1) kit test: an edited question on an item that left Blocked (Ready, Doing, Open), was closed or went into a sprint is reported by the kit with its reason and text, and ItemEdit.ops refuses aloud instead of leaving it out; unedited or typed the same as stored: no report; (2) kit test: the user can clear the question or save the other changes without it; a stranded typed answer and edited question are both named; (3) the sheet shows the typed question, why it can no longer be saved and the way out, on Mac and iPhone, also when the item is gone; (4) captures Mac and iPhone 17 Pro, light and dark in EN, NL and FR in light; SPEC.md updated; swift test and both builds pass.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: UnsentQuestionTests pass on merged main: an edited question on an item that left Blocked, was closed or went into a sprint is reported with its reason and ops refuses (ItemEdit.swift:73, :98, :104; tests :64), unedited or equal: no report (:83, :94), clear or save the rest (:117, :130, :148); lead saw the iPhone 17 Pro and Mac captures (session 261224-active-peak data/b172/ios-light.png, mac-light.png): the typed question stays with why it cannot be saved and Clear question / Save the rest; lane saw dark, NL and FR; SPEC.md:222; swift test 560/560 and both Debug builds · commit abe0543
- Released: v0.15.0

### B-175 Show an answered question as a normal paragraph too  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane B (B-128 attempt 2, session 261223-warm-zinc data/ios-2/b128-en-light-answered.png, mac-2/b128-en-light-answered-sheet.png)
- Done when: an answered two-line question and its answer read left-aligned under their labels on iPhone and Mac, light and dark, with VoiceOver reading unchanged; both builds pass.
- Done when (sharpened 2026-12-24): (1) an answered two-line question and its answer read left-aligned under their labels, full width, on iPhone 17 Pro and Mac, light and dark, plus a one-line pair and NL and FR in light; (2) VoiceOver unchanged: accessibility dumps before and after give the same spoken text, order and traits on both platforms; (3) text stays selectable, the unanswered section and Record unchanged; swift test and both builds pass.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: lead saw the iPhone 17 Pro before/after captures for a two-line and a one-line pair and the Mac sheet light and dark (session 261224-dynamic-inlet data/ios-end.png, mac-1.png): question and answer read left-aligned under their labels, full width, nothing cut off; lane compared the accessibility dumps before and after (same spoken text, order and traits on iPhone in EN, NL and FR; same texts, order and role on the Mac); text selection kept; unanswered section and Record unchanged; swift test 552/552 and both Debug builds on merged main · commit 1e52357
- Released: v0.15.0

### B-169 Keep a failed repo's warning while a refresh tries it again  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane C (B-135 review, state log in session 261223-clear-ripple data/)
- Done when: a failed repo keeps its warning in the sidebar until the new answer is in, with no flicker through Loading on a refresh; both builds pass.
- Done when (sharpened 2026-12-24): (1) a failed repo refreshed by pull and by coming to the front: the state log shows no loading between the old warning and the new answer, for success, the same failure and another failure (the new reason then shows); (2) the same for the open board of a failed repo, Could not load stays until the answer is in, Waiting on me keeps the repo among its failures meanwhile; (3) a cancelled retry keeps the old warning; (4) unchanged: a first load shows Loading and Try again by hand still shows Loading; (5) a late answer never overwrites a newer state; (6) captures of the sidebar before, during and after a delayed refresh, iPhone 17 Pro and Mac, light and dark; kit tests and both builds pass.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: lead saw the Mac captures light and dark (session 261224-focal-coral data/mac-new.png): during a delayed refresh the failed repo keeps its warning and Could not load stays, for the same failure, another failure and success; state logs show failed straight to the answer on iPhone and Mac (base goes through loading); cancelled retry, first load and Try again (Loading kept), and seven race cases pass in UI tests (test5, test6, test7Races); merge conflict with B-181 resolved by the lead (B-169 guard first); swift test 552/552 and both Debug builds on merged main · commit 8a73dc8
- Released: v0.15.0

### B-183 Lay out a large Flow quickly and keep its timing test steady  `P2`
- Added: 2026-12-24 · source: sprint 261224-deep-bison (lead gate on main 5e64441: DependencyFlowTests.manyItemsAreQuick failed 3 of 12 runs)
- Done when: DependencyFlow lays out the 300-item mixed, chain and ring boards of manyItemsAreQuick well under the limit, so `swift test` passes 10 runs in a row on this Mac under normal load; the layout stays the same (the other DependencyFlow tests unchanged and passing); both builds pass. Before B-179 switches Flow on.
- Done when (sharpened 2026-12-24): (1) for the unchanged DependencyFlowTests plus a throwaway old-vs-new comparison on several hundred random boards (cycles, self-links, missing IDs, closed dependencies, 0 to 300 items) DependencyFlow is equal field by field (nodes, columns, connectors, segments, cycles, hasDependencies); (2) manyItemsAreQuick keeps its 1 s limit and three boards, each board at most 0.3 s in a debug swift test on this Mac under normal load; (3) swift test passes 10 full runs in a row; (4) diff only in DependencyFlow.swift (plus added tests); (5) both builds pass.
- Notes: on main the mixed 300-item board takes 0.5 to 1.1 s in a debug test run, the limit is 1 s; Flow lays out on every board change.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: same layout as the old code on 700 seeded random boards up to 300 items, field by field (lane B, logs in session 261224-brave-frost data/b183/); CPU time of the mixed 300-item board 0.25 to 0.15 s; swift test passed 10 runs in a row for the lane and 6 of 6 for the lead on merged main d171be4 (552 tests); the 0.3 s per board held in 12 of 13 lane runs and in the lead's runs of the test alone (0.24 to 0.33 s) but not in full parallel suite runs at load 40 to 160 (mixed board 0.49 to 0.53 s), still under the 1 s limit; diff in DependencyFlow.swift only; both Debug builds · commit d171be4
- Changelog: none, internal
- Released: v0.15.0

### B-181 Tell a lost repo from a lost file  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane A (B-136 review)
- Done when: a repo the token can no longer see gives a message about access instead of "BACKLOG.md is no longer in this repo", for GitHub, GitLab and Forgejo, with a kit test each; both builds pass.
- Done when (sharpened 2026-12-24): (1) one kit test each for GitHub, GitLab and Forgejo: a repo no longer visible gives an access outcome, not file gone; (2) a file gone in a visible repo still gives gone; (3) EN, NL and FR; both builds pass.
- Notes: GitHub answers 404 for both cases.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: MissingFileTests gitHub/gitLab/forgejoTellsALostRepoFromALostFile: save, reread, repo check and Put it back give hidden (access) for a repo the token cannot see and gone for a visible repo without the file; aSaveThatWorksAsksNothingAboutTheRepo asserts the requests; BacklogLoader.reread/repoIsHidden; the five new sentences in EN, NL and FR in Localizable.xcstrings and the compiled strings; swift test 552/552 and both Debug builds on merged main; the new note not seen on screen · commit 95b9d1c
- Released: v0.15.0

### B-168 Count and name only the user's own edits when the format is upgraded  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane B (B-125 review)
- Done when: a kit test shows one edit that needs the format upgrade counting as one unsaved edit (BacklogView.swift:413), and no "format version" in the commit message when the file already has the key after a merge; both builds pass; needed before BacklogFormat.writesNewFormat goes on.
- Done when (sharpened 2026-12-24): (1) a kit test: one edit needing the upgrade counts as 1 unsaved edit, and the app's count uses that; (2) after a merge onto a file that already has the key, the commit message has no format version; (3) swift test and both builds pass.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: FormatVersionTests.theUpgradeIsNotAnEditOfItsOwn (one upgrading edit counts 1, also during a save and after an undo; the app counts session.unsavedCount, BacklogView.swift:199 and :483) and aMergeOntoAnUpgradedFileNamesNoUpgrade (commit message backlog: B-001 depends on) pass; EditSession.userOps; swift test 546/546 on merged main in 2 of 3 runs, the third failing only on the known manyItemsAreQuick timing (B-183); both Debug builds · commit 71fb64c
- Changelog: none, internal
- Released: v0.15.0

### B-173 Show and edit questions and answers of more than one line in full  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane B (B-127/B-129 review, code reading)
- Done when: kit tests with a two-line question and a two-line answer show both in full in the sheet's data, and editing the question replaces all of its lines in the file; both builds pass.
- Done when (sharpened 2026-12-24): (1) kit test: a two-line Waiting on in Blocked gives ItemEdit.waitingOn the whole question, lines joined by one space; (2) kit test: a two-line Answer comes back whole from answered(in:), and a two-line older answer whole from record(in:); (3) kit test: editing the question through ItemEdit.ops replaces all its lines with one Waiting on line, no old line stays, every other line byte-identical, also when blocking again with a new question; (4) kit test: an untouched form gives no edits and byte-identical text; one-line questions and answers, Notes and indented lines under other fields as before; (5) the rule in SPEC.md; swift test and both builds pass. Rows, cards, Waiting on me and the notification then show a multi-line question whole, within their existing line limits.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: WrappedFieldTests pass on merged main: a two-line question reaches the form whole (:14), two-line answer and older answer whole (:19, :32), an edit replaces every question line with exact file text and blocking again too (:37, :46), an untouched form leaves the text identical (:55), Waiting on me gives the whole question (:73), a heading or rule under a question or answer never joins and is never replaced (:84, :105, :115) while a wrapped line like #12 still joins (:130); SPEC.md:218; lead saw the iPhone sheet capture with both lines (session 261224-active-peak data/b173/phone-sheet.png); swift test 543/543 and both Debug builds · commit e5e1e63
- Released: v0.15.0

### B-165 Say plainly when a save fails because the service cannot be reached  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane C (B-123 review)
- Done when: a save that fails on a timeout, an unknown host or a lost connection shows a plain sentence in EN, NL and FR that names the service and does not blame the device; other errors unchanged; kit or stub test; both builds pass.
- Done when (sharpened 2026-12-24): (1) a kit test maps timeout, unknown host, cannot connect and lost connection to service unreachable, leaving the three offline codes and every other error as before; (2) the sentence names the service, does not blame the device, and has EN, NL and FR in the catalogue and in the built app's strings; (3) both builds pass.
- Notes: today those read "The operation couldn’t be completed. (NSURLErrorDomain error -1001.)", in English even with the app in NL or FR (stub run, session 261223-bold-elm data/logs/after.log).
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: isServiceUnreachable (Offline.swift:13) covers timeout, unknown host, DNS failure, cannot connect and lost connection, OfflineTests pass, the three offline codes and other errors unchanged; AppText (Language.swift:134) gives "<service> could not be reached. It may be down or slow to answer. Try again in a moment." with EN, NL and FR in Localizable.xcstrings and in the compiled strings of both builds (session 261224-safe-star data/compiled-strings.txt); swift test 532/532 and both Debug builds on merged main; not seen on screen · commit 1d00631
- Released: v0.15.0

### B-167 Keep edits right when Steff undoes during a save  `P2`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane B (B-125 review), code reading of AppModel.swift:926-928, not reproduced in the app
- Done when: a kit test that undoes an edit while a save is on its way and then makes a new edit keeps the new edit unsaved and takes the undone one out of the file with the next save; both builds pass.
- Done when (sharpened 2026-12-24): (1) a kit test: edit, save on its way, undo, new edit, save lands: the new edit is unsaved and the undone one is absent from the text the next save writes; (2) the same when the undo leaves no other edits (the session still counts as unsaved and saves) and when the undone edit is an add whose ID the new add reuses; (3) discard during a save followed by a new edit keeps the new edit; (4) edits made during a save without undo, and a conflict merge after it, behave as before; (5) the app uses the kit logic, no separate bookkeeping in AppModel; swift test and both builds pass.
- Notes: AppModel.save writes N edits and then drops the first N of the session, so an undo during the write leaves the undone edit in the file and silently drops the next edit. On main today, independent of the new format.
- Promoted: 2026-12-23 · by: sprint 261223-calm-crystal · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: UndoDuringSaveTests (14 tests: undo then new edit, undo leaving nothing, add reusing the ID, discard during a save, unchanged behaviour without undo and after a failed save) pass on merged main, the bug reproduced on the old code first (session 261224-crisp-swamp data/1-reproduced-on-old-code.log); AppModel.write only calls EditSession.startSave/saved/saveStopped (AppModel.swift:1044-1082); swift test 529/529, both Debug builds pass · commit fe767a2
- Released: v0.15.0

### B-180 Check what GitHub answers when a save hits a deleted file  `P2`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lane A (B-136 review)
- Done when: a save with an old revision to a deleted file in a throwaway private repo is recorded (status and body), and the stub in MissingFileTests answers the same; if GitHub accepts it, an ordinary save no longer brings a deleted BACKLOG.md back without asking.
- Done when (sharpened 2026-12-24): (1) status and body of the real contents PUT with an old sha on a deleted file recorded verbatim in the session data folder; (2) the MissingFileTests stub answers the same and passes; if GitHub accepts it, an ordinary save no longer recreates the file without asking, with a kit test; (3) the throwaway repo is confirmed gone.
- Notes: the code expects a refusal, proven against stub servers only; no GitHub documentation found. Steff allowed it 2026-12-24 (via orchestrator): one new throwaway PRIVATE repo under her account, write and delete a BACKLOG.md there, delete the repo afterwards, no other repo.
- Promoted: 2026-12-24 · by: sprint 261224-deep-bison · confirmed: 2026-12-24 (Steff, via orchestrator 261224-nimble-thistle)
- Done: 2026-12-24 · evidence: real GitHub answered 201 Created to a contents PUT with an old sha on a deleted file (recorded in session 261224-misty-plateau data/put-old-sha.txt, not in the repo); GitHubClient now GETs before writing over a revision and a missing file counts as a conflict (GitHubClient.swift:109); MissingFileTests.gitHubNeverWritesToADeletedFile and the stub now answer 201; probe repo confirmed gone (gh repo view fails); swift test 515/515 and both Debug builds on merged main · commit 24a1213
- Released: v0.15.0

### B-164 Add a Flow view that draws a board's items as a dependency flow  `P2`
- Added: 2026-12-23 · source: Steff, session 261223-rapid-cosmos
- Done when: Flow in the B-163 view control lays out the board's not-done items left to right by their Depends on IDs, with a connector from each dependency to its dependant, items without dependencies in the first column, and section colour on each card; an ID that is not on the board shows as a dimmed "archived or missing" node; a dependency cycle is drawn and named instead of hanging the layout; tapping a card opens its item sheet; a board with no Depends on lines shows one sentence saying so; Mac, iPad and iPhone, EN, NL and FR; both builds pass; screenshots in light and dark.
- Notes: depends on B-163. Flow means the dependency flow (Steff, 2026-12-23, in session); no other app of hers has a Flow view to copy.
- Promoted: 2026-12-23 · by: session 261223-rapid-cosmos · confirmed: 2026-12-23 (Steff, in session)
- Built: 2026-12-23 · merged on local main (550d7e0, attempt 1, worker 261223-ruby-panther, lane A 261223-sunny-topaz) behind BoardLayout.showsFlow (Tabletop/FlowView.swift: true only in a Debug build launched with -demo, false in Release). Lead saw mac/light-default.png, mac/dark-cycle.png, ios/final-pro-light-default.png and the Release iPhone capture without Flow (session 261223-ruby-panther data/); DependencyFlow has 17 tests; swift test 500/500, both Debug builds and a Mac Release build pass.
- Done: 2026-12-24 · evidence: Steff approved the Flow screenshots (2026-12-24 06:37, via orchestrator 261224-nimble-thistle); built and merged as 550d7e0, released hidden in v0.14.0; DependencyFlow tests pass on main 5e64441 apart from the timing test, now B-183 · commit 550d7e0
- Changelog: none, internal (the Flow view ships with B-179)
- Released: v0.15.0

### B-159 Show the app version in Settings on iPhone and iPad  `P3`
- Added: 2026-12-23 · source: sprint 261223-sunny-quartz, B-145 worker 261223-apt-flood (the Tabletop bug form asks for the app version; only Mac Settings > About shows it, so iPhone and iPad reporters are told to write "unknown")
- Done when: Settings on iPhone and iPad shows the version and build (as Mac Settings > About does) in EN, NL and FR; the Tabletop bug form in CoachSteff/feedback then says where to find it on every device; both builds pass.
- Checked: 2026-12-23.
- Promoted: 2026-12-23 · by: sprint 261223-calm-crystal · confirmed: 2026-12-23 (Steff, via orchestrator 261223-agile-sequoia)
- Notes: Settings half merged 2026-12-23 (a7ec692; lead saw iPhone NL, iPhone EN at AX-XXXL, iPad FR screenshots in session 261223-fresh-orbit data/shots; 456 tests and both builds on merged main). The bug-form half is a draft (261223-fresh-orbit data/bug-report-tabletop.yml), waiting on Steff via the orchestrator before anything is written to CoachSteff/feedback.
- Decision: Steff, 23 Dec 2026 15:53 (via orchestrator 261223-agile-sequoia): "2. a", publish the one help sentence on the Tabletop bug form in CoachSteff/feedback together with the release; that one form change only.
- Done: 2026-12-23 · evidence: Settings half merged a7ec692 (iPhone/iPad About with VersionText, screenshots in session 261223-fresh-orbit data/); shipped in v0.14.0; bug form in CoachSteff/feedback updated with the help sentence (commit 7c261b6, live file equals the draft byte for byte), per Steff 23 Dec 15:53 '2. a' · commit a7ec692
- Released: v0.14.0 (changelog line under 0.14.0 Added; form published after the release)

### B-136 Let the board say when its BACKLOG.md is gone  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane B (B-103/B-104/B-110 review)
- Done when: when BACKLOG.md disappears from a loaded repo, the board itself says so and offers a way on without losing edits; both builds pass.
- Checked: 2026-12-22, only Waiting on me says it today.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: pro-dark-a2-gone-kanban.png and mac/refresh-list.png (session 261223-witty-gecko data/) show the board kept with the note 'BACKLOG.md is no longer in this repo', the unsaved-edit count, Check again, Put it back and Close this copy; MissingFileTests cover put back (creates only, merges when the file has returned) and the note clearing; lane A checked NL/FR strings; swift test 514/514 and both Debug builds on merged main · commit 0c42b65
- Released: v0.14.0

### B-163 Switch a board between List and Kanban views  `P2`
- Added: 2026-12-23 · source: Steff, session 261223-rapid-cosmos
- Done when: an open BACKLOG.md board has a three-way segmented control (List, Kanban, Flow; Flow disabled until B-164) on the right of the board's toolbar, per design.coachsteff.live (segmented control, controls right, no second title bar); Kanban shows Doing, Ready, Open, Blocked and Done as columns of item cards in the same order as the list, with priority badge, agent marker and Waiting on line; dragging a card to another column only moves it where Move to in the item sheet allows it, and a refused drop says why; the choice is remembered per board; works with keyboard and VoiceOver; Mac, iPad and iPhone (iPhone in compact width shows one column at a time with a column picker), EN, NL and FR; both builds pass; screenshots of each view in light and dark beside v0.13.1.
- Notes: pattern to follow is the List and Kanban segment in marisou-app web/js/views/inbox.js (one control, same data, explicit status moves). Read-only Backlog.md boards (UpstreamBoardView) are out of scope.
- Promoted: 2026-12-23 · by: session 261223-rapid-cosmos · confirmed: 2026-12-23 (Steff, in session)
- Done: 2026-12-23 · evidence: lead: Mac light Kanban EN/NL and iPhone 17 Pro List/Kanban light and dark seen; real mouse drag on the Mac (session 261223-apt-shore data/mac/drag1.png, t9.log): B-012 Ready to Doing moves, B-007 (no Done when), B-005 (in a sprint) and B-010 (closed) refused with their reason and cards unmoved, Blocked and Done ask first; real drag on iPad passed; choice per board kept across relaunch (7 BoardLayout tests); Flow not shown in Release; swift test 481/481 and both Debug builds on merged main. Seam: enum BoardLayout { list, kanban } in TabletopKit BoardLayout.swift, UserDefaults boardLayouts by RepoRef.id · commit f166fa8
- Released: v0.14.0
- Changelog: none, internal

### B-141 Keep a failed save on screen in French at the largest text size on a small iPhone  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane B (B-134 review), session 261222-silver-sunset data/narrow.png
- Done when: on an iPhone SE (3rd generation) at the largest accessibility size the failed-save mark and Retry show without opening a menu in EN, NL and FR; both builds pass.
- Checked: 2026-12-22, French still goes into the menu there.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: failed-six.png and ui-branch-se-testFailed.log (261223-apt-shore data/ios): iPhone SE (3rd gen) at the largest accessibility size, EN/NL/FR, List and Kanban, failed-save mark and Retry tapped for real on the bar without a menu; came with the B-163 toolbar; swift test 481/481 and both Debug builds on merged main · commit f166fa8
- Released: v0.14.0

### B-127 Keep a typed answer from blocking the sheet when the item left Blocked meanwhile  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane B (B-111/B-112/B-113 review, code reading, not reproduced)
- Done when: with an answer typed and the item moved out of Blocked by a refresh, the sheet shows the typed text and lets Steff clear it or save the rest; both builds pass.
- Checked: 2026-12-22, the answer field is hidden then while every save is refused.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: b127-en-light-ready-1-unsent.png shows the typed answer kept with 'no longer Blocked' note, Clear answer and Save the rest without the answer; kit tests for clear and save-the-rest write no Answer line; swift test 474/474 and both Debug builds on merged main · commit 65d7c54
- Released: v0.14.0

### B-128 Show an unanswered question outside Blocked  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane B (B-111/B-112/B-113 review, code reading, not reproduced)
- Done when: a question left unanswered when its item moved out of Blocked is readable in the item sheet on Mac and iPhone; both builds pass.
- Checked: 2026-12-22, the question stays in the file but the sheet does not show it.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: AnsweredQuestionTests cover whole, Blocked, answered, empty and older-answer cases; attempt-2 captures seen (261223-warm-zinc data/ios-2/b128-en-dark-ready.png, mac-2/b128-en-light-ready-sheet.png): read-only Waiting on section, left-aligned paragraph like Done when; file unchanged on open per worker logs; swift test 474/474 and both Debug builds on merged main · commit 7595e42
- Released: v0.14.0

### B-129 Insert an answer after the whole question  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane B (B-111/B-112/B-113 review, code reading, not reproduced)
- Done when: a kit test with a Waiting on that runs over two lines keeps the question whole when an answer is added; both builds pass.
- Checked: 2026-12-22, the answer line goes right after the first Waiting on line.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: AnswerTests assert the exact file text with the Answer line after a three-line question; answered(in:) returns the whole question; swift test 474/474 and both Debug builds on merged main · commit ac8c9e4
- Released: v0.14.0

### B-174 Use one invented name for the other person in the demo data and tests  `P3`
- Added: 2026-12-23 · source: sprint 261223-calm-crystal, lead review of B-127
- Done when: the demo data, notification samples and kit tests use one invented first name for the person other than Steff, consistently (grep for the old name in Tabletop, TabletopKit, website, README.md, SPEC.md and docs returns nothing); the demo's Waiting on me still shows the same items; swift test and both builds pass.
- Checked: 2026-12-23.
- Done: 2026-12-23 · evidence: lead: grep for the old name in Tabletop, TabletopKit, website, README.md, SPEC.md and docs returns nothing (exit 1); diff renames only (41 lines in, 41 out, item IDs untouched); swift test 468/468 and both Debug builds on merged main · commit ffa595c
- Released: v0.14.0
- Changelog: none, internal

### B-133 Find the source of an AppKit list warning on the Mac  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane D (B-119 live sitting); also in the B-115 run's log
- Done when: "reentrant operation in its NSTableView delegate" is reproduced or ruled out in a normal Debug build, and fixed if it is ours; both builds pass.
- Checked: 2026-12-22, logged by Debug copies of the Mac app (session 261222-ivory-lagoon data/log/after115.log, 261222-airy-panther).
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: docs/appkit-list-warning.md: reproduced 10/10 with -demo in an unmodified Debug build, stack shows AppKit's row-height cache re-entering while SwiftUI applies a List change with no Tabletop frame but main; a ~20-line sample without our code logs it (lane compiled and ran it 3/3, 0/3 with the workaround), so it is not ours; no app code changed; swift test 468/468 and both Debug builds on merged main · commit 06904b3
- Released: v0.14.0
- Changelog: none, internal

### B-130 Close small gaps on the read-only Backlog.md board  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane D (B-117 review)
- Done when: the "Can't be read" header is announced as a heading by VoiceOver on Mac and iPhone; Reload can be reached on iPhone while the search field is active, or a written reason says why not; both builds pass.
- Checked: 2026-12-22, seen in the B-117 accessibility trees and iPhone captures.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: diff adds .isHeader with combined children to the Can't be read header and pull-to-refresh on the task list; lane read the AXHeading/header-trait dumps in EN/NL/FR; ios/spin.png shows the list pulled while 'manual' is searched in EN/NL/FR; swift test 468/468 and both Debug builds on merged main · commit 3ead729
- Released: v0.14.0

### B-124 Keep names and times as typed in the autopilot form on iPhone  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane D (B-114 review, code reading, not reproduced)
- Done when: on the iPhone, a lower-case runner name and model name that autocorrect would change stay as typed in Runner, Model, At, Hours and Paused at; Reason keeps normal typing help; both builds pass.
- Checked: 2026-12-22, those fields have no keyboard settings in AutopilotView.swift.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: real-tap XCUITest logs (261223-still-cosmos data/): before, Runner 'adn runner' became 'Devan runner', Model and Paused by were capitalised; after, all six fields keep the typed text byte for byte; Reason still corrects 'teh test' to 'The test'; diff limited to AutopilotView.swift; swift test 468/468 and both Debug builds on merged main · commit 20b0997
- Released: v0.14.0

### B-135 Check repos without a backlog again on refresh  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane B (B-103/B-104/B-110 review), code reading, not reproduced
- Done when: a BACKLOG.md added elsewhere to a followed repo shown as "no backlog" (or as a Backlog.md board) shows after the next refresh; both builds pass.
- Checked: 2026-12-22.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: after-iphone-pull-3-after.png shows a-empty (was No backlog yet) and b-board (was Backlog.md) at Ready 2 after pull-to-refresh against a stub; same UI tests fail on f794b19 per lane C; RecheckTests cover found, still missing, failed; swift test 468/468 and both Debug builds on merged main · commit a5ba399
- Released: v0.14.0

### B-137 Give the Autopilot row the same incomplete mark  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane B (B-103/B-104/B-110 review), seen in g1.png
- Done when: the Autopilot and Waiting on me rows agree ("2+" or "?") on Mac and iPhone, also for VoiceOver; both builds pass.
- Checked: 2026-12-22.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: iPhone capture after-en-incomplete2plus.png shows 2+ on both rows; spoken-after.txt gives identical values for Waiting on me and Autopilot in all four states (EN) and 2+ in NL and FR, before.txt showed Autopilot '2'; Mac spoken.txt same; swift test 463/463 and both Debug builds on merged main · commit 5301362
- Released: v0.14.0

### B-132 Show unfinished tasks first on a large Backlog.md board  `P2`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane D (B-119 live sitting)
- Done when: on a board whose first 100 tasks are all finished, no section shows a bare 0 while files are still unread (or the unfinished tasks load without extra presses); the request count stays bounded and is written down; Mac and iPhone, EN, NL and FR; both builds pass.
- Notes: the app reads the 100 newest files first; on MrLesk/Backlog.md the newest 200 are all Done, so it opened with To Do 0 and In Progress 0 while 53 tasks were unfinished.
- Checked: 2026-12-22.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: captures seen (261223-clever-swan data/ios-dark-live.png: iPhone 'To Do 0 so far' while reading, settling at To Do 49 on MrLesk/Backlog.md live; mac-rest.png NL/FR 'so far' counts and fully read boards with plain counts); SPEC.md:55 request count 1 + min(files, 500, 100 x k), tested for 11 shapes; live run 296 requests for 295 files; swift test 463/463 and both Debug builds on merged main · commit 0e24ca1
- Released: v0.14.0

### B-125 Undo a format upgrade together with the edit that needed it  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane C (B-120 review)
- Done when: a kit test shows that undoing, or losing to a conflict, the only edit that needed the format upgrade leaves the file without the format_version key; must be done before BacklogFormat.writesNewFormat is ever turned on in a real build.
- Checked: 2026-12-22, only reachable with the switch on (tests and -demo).
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: FormatVersionTests cover undo, keepTheirs, sprint-lock skip and the last-of-two case (lane re-ran with main's EditSession.swift: new tests fail); swift test 456/456 and both Debug builds on merged main; writesNewFormat unchanged · commit 59c3851
- Released: v0.14.0
- Changelog: none, internal

### B-138 Make the app's wording match the checklists  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane C (B-121 review)
- Done when: the refusal for Ready or Doing names both ways (a Done when or an acceptance criterion) in EN, NL and FR, and the English heading reads "Definition of Done" like the file; both builds pass.
- Checked: 2026-12-22.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: merged main has the refusal naming a Done when or an acceptance criterion in EN/NL/FR (Localizable.xcstrings:426-437, kit test refusalNamesBothKindsOfCriteria), English heading 'Definition of Done' in ChecklistSection.swift:8 and UpstreamBoardView.swift:283; swift test 456/456 and both Debug builds on merged main · commit 1d8207b
- Released: v0.14.0

### B-139 Check that every other reader of BACKLOG.md accepts the new format  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane C (B-121 review); needed before BacklogFormat.writesNewFormat is ever turned on, with B-125
- Done when: each reader (autopilot dispatcher, sprint, backlog and release skills, any script) is named with its source, and a file with format_version, a Depends on line and both checklists passes through each unchanged and without an error.
- Checked: 2026-12-22, only Tabletop was checked in this sprint.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: docs/backlog-format-readers.md names each reader with its source path and search commands, the dispatcher as not built; per reader command, exit code and result; spot-checked the sprint-sharpen diff (both ticks dropped, lines replaced) and project-census.ts:183 (requires a Done when); verdict: do not turn writesNewFormat on yet; no skill or script changed · commit 44a8832
- Released: v0.14.0
- Changelog: none, internal

### B-123 Say plainly when a save fails because the device is offline  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch (B-107 stub logs, lead review)
- Done when: with no network, a failed settings or backlog save shows a plain sentence (no "NSURLErrorDomain error -1009") in EN, NL and FR; other errors unchanged; kit or stub test; both builds pass.
- Checked: 2026-12-22, seen in session 261222-golden-bison data/logs/after-retry.log.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote (was in Doing with no Sprint or Started line, so nobody was working it)
- Done: 2026-12-23 · evidence: lead: offline lines in the stub log carry no error domain or code, 9 of 9 in EN/NL/FR (261223-bold-elm data/logs/after.log); other errors byte-identical before and after (cmp); swift test 450/450 and both Debug builds on merged main · commit cc61146
- Released: v0.14.0

### B-162 Name the Tabletop name and icon as reserved in the README notice  `P3`
- Added: 2026-12-23 · source: lead 261223-steady-coyote (B-157 review), approved by orchestrator 261222-smooth-carbon
- Done when: README.md's notice (line 11) says the CoachSteff brand and the Tabletop name and icon are reserved, matching TRADEMARKS.md and the website's Open source section; ships in the next release.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote · confirmed: 2026-12-23 (orchestrator 261222-smooth-carbon)
- Done: 2026-12-23 · evidence: README.md line 11 names the CoachSteff brand and the Tabletop name and icon as reserved, matching TRADEMARKS.md lines 5-8 and website/index.html line 289 (checked by the lead) · commit b19e47f
- Released: v0.14.0

### B-157 Add an Open source section to the Tabletop website  `P3`
- Added: 2026-12-23 · source: Steff via orchestrator 261222-smooth-carbon (sprint scope, 23 Dec)
- Done when: (1) website/index.html has an Open source section like Dayshade's and Agentshade's, in the same words as README.md: MIT licence, brand reserved (TRADEMARKS.md), an educational example that takes no issues or pull requests (CONTRIBUTING.md), plain Swift and SwiftUI without dependencies, links to https://github.com/CoachSteff/tabletop and its LICENSE; (2) How it was built says the public repository starts fresh at 0.13.0 with one commit while the earlier history stays private, and every figure on the page is true for the version named beside it; (3) no sentence on the three pages still says or implies the code is closed; (4) vnu on the three pages exits 0 and check_links.py finds no broken local link or anchor; (5) full-page captures at 1440 and 390 px, light and dark, show the section without horizontal overflow; (6) the live site https://tabletop.coachsteff.live shows the section and still serves downloads/Tabletop.zip.
- Notes: the code is public since v0.13.0 (B-155).
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote · confirmed: 2026-12-23 (Steff, via orchestrator 261222-smooth-carbon)
- Started: 2026-12-23
- Done: 2026-12-23 · evidence (lead): (1) website/index.html:287-290 Open source section, README wording plus "the Tabletop name and icon" as TRADEMARKS.md reserves, links to the repo, LICENSE, TRADEMARKS.md, CONTRIBUTING.md; (2) index.html:281 fresh public start at 0.13.0, figures named with 0.10.0 (worker rechecked them against tag v0.10.0); (3) no closed-code sentence (grep closed/proprietary/private); (4) vnu exit 0 on three pages, check_links 47 local refs, 0 problems; (5) captures at 1440 and 390 px light and dark, no overflow (worker script), lead viewed the section crops; (6) live after backup public-backup-20261223-pre-v0.13.1: live index.html identical to the repo, downloads/Tabletop.zip unchanged (sha256 397d25c1...6b37). Worker 261223-slim-glacier, claude-sonnet-5-6, attempt 1; merged 9e7b1f4, wording fix 0581dc8
- Released: v0.13.1

### B-161 Replace the home path in the Dayshade test fixture  `P3`
- Added: 2026-12-23 · source: lead 261223-sunny-quartz finding, via orchestrator 261222-smooth-carbon
- Done when: TabletopKit/Tests/TabletopKitTests/Fixtures/dayshade-BACKLOG-bab8c29.md holds no /Users/ path; `swift test` in TabletopKit passes.
- Promoted: 2026-12-23 · by: sprint 261223-steady-coyote · confirmed: 2026-12-23 (Steff, via orchestrator 261222-smooth-carbon)
- Done: 2026-12-23 · evidence: lead replaced the home path on lines 38 and 42 with ~/Developer/homebrew-tap; `grep -c /Users/` on the fixture prints 0; `swift test` in TabletopKit: 447 tests in 38 suites passed
- Changelog: none, internal
- Released: v0.13.1

### B-160 Keep the THOC label out of the public reference screenshots  `P3`
- Added: 2026-12-23 · source: sprint 261223-sunny-quartz, B-154 worker 261223-prime-salmon (design/references/settings-reference-3.png, an Agentshade capture, shows the memory labels COACHSTEFF, LEFTBRAIN, CS WORKX and "THOC 15")
- Done when: design/references/ in the public tree holds no capture showing a THOC label or logo.
- Done: 2026-12-23 · evidence: lead read the capture at full size (labels only, a file count, no THOC content); settings-reference-3.png removed from the tree like settings-reference-1.png before it; it stays in the public root commit 2d647c0 because the kickoff forbids rewriting history, judged harmless; remaining files settings-reference-2.png (Agentshade About) and sidebar-followed-repo-hidden-2026-12-22.png (Tabletop, only its own repo) read by the lead
- Changelog: none, internal

### B-155 Make CoachSteff/tabletop public  `P2`
- Added: 2026-12-23 · source: sprint 261223-sunny-quartz (history scan for B-154)
- Done when: the public Tabletop repository's history holds no private repo list, client or partner name and no secret (scan of tree and every commit); `gh repo view --json visibility,licenseInfo` says PUBLIC and MIT; an anonymous clone works; the README renders with its badges and icon.
- Notes: .tabletop/settings.json (Steff's followed repos, private ones with client and partner names) was changed in 16 commits: 66066e2, e464415, 162ccf9, c5717ce, f2b096a, f310cce, 934fb70, 8208b78, 797925e, 60d3dd8, f9438bc, a9790cb, 6a7922b, 386d9d2, 33a5f98, 8ff9afb. BACKLOG.md history also names the private client-studio repo.
- Decision: Steff, 23 Dec 2026 09:32 via orchestrator 261222-smooth-carbon: "1. a (on CoachSteff, not on CS Workx)": a fresh public CoachSteff/tabletop from today's cleaned tree with one starting commit; the current repo with its full history stays private on CoachSteff under a new name. Order: B-156 and the switch on all three devices first.
- Checked: 2026-12-23.
- Done: 2026-12-23 · evidence: lead: old repo renamed CoachSteff/tabletop-history (private, full history, last commit 73b74dd release: v0.13.0); new CoachSteff/tabletop created from that tree without .tabletop/ as one commit 2d647c0 (author the GitHub noreply address, as Dayshade and Agentshade), scanned before the flip (fresh clone: 1 commit, no .tabletop path, no client, partner or THOC name, no secret); licence API MIT before the flip; visibility PUBLIC; anonymous clone works; README renders with icon and badges; release v0.13.0 with Tabletop-0.13.0.zip and Tabletop.zip, the latest/download zip has the same bytes as the build, spctl accepted (Notarized Developer ID) and stapler validate passes after quarantine; local clone: origin is the public repo, remote history the private one, branch history-main keeps the old main
- Released: v0.13.0

### B-156 Move the followed-repo settings to a private settings repo  `P2`
- Added: 2026-12-23 · source: sprint 261223-sunny-quartz (CoachSteff/tabletop is Steff's live settings repo, SPEC.md:24)
- Done when: a private repo holds .tabletop/settings.json with the same repos, otherRepos and autopilot key; Tabletop on the Mac, iPhone and iPad reads and writes it there; the autopilot dispatcher's AUTOPILOT_SETTINGS points there; CoachSteff/tabletop gets no more "update followed repos" commits.
- Decision: Steff, 23 Dec 2026 09:32 via orchestrator 261222-smooth-carbon: "2. a", a new private CoachSteff/tabletop-settings, picked once on Mac, iPhone and iPad.
- Notes: 2026-12-23 lead created CoachSteff/tabletop-settings (private) with .tabletop/settings.json byte-identical to CoachSteff/tabletop 8ff9afb (blob c8e202c); there was no autopilot key to carry; device steps sent to the orchestrator.
- Checked: 2026-12-23.
- Done: 2026-12-23 · evidence: lead created CoachSteff/tabletop-settings (private, GitHub private=true) with .tabletop/settings.json byte-identical to the old copy (blob c8e202c); Steff confirmed Mac, iPhone and iPad switched (09:56, via orchestrator); Mac prefs read by the lead: settingsRepo CoachSteff/tabletop-settings before and after installing 0.13.0; no settings commit reached the old repo after 22 Dec 15:12; the AUTOPILOT_SETTINGS pointer lives only in LeftBrain tabletop.md, updated to CoachSteff/tabletop-settings:.tabletop/settings.json (the dispatcher is not built yet)
- Changelog: none, internal (the app change that goes with it is B-158)

### B-154 Prepare Tabletop's repository for going public  `P2`
- Added: 2026-12-23 · source: Steff, 23 Dec 2026 09:21 via orchestrator 261222-smooth-carbon ("We'll open source Tabletop"), the go-public skill
- Done when: (1) LICENSE is the plain MIT text, "Copyright (c) 2026 Steff Vanhaverbeke", and GitHub's licence API reports MIT after the push; (2) TRADEMARKS.md reserves the CoachSteff name, logos and the "Designed by CoachSteff" signature (and the Tabletop name and app icon), lists the files that carry them, and names every bundled third-party asset with a licence that was looked up; (3) CONTRIBUTING.md says: educational example, copy and fork freely under MIT without the brand, issues and pull requests are closed without review, changes come only from Steff's backlog; (4) README.md in English starts with the icon, title, a coachsteff.live link, the notice linking CONTRIBUTING.md and shields.io badges that are true today, then what Tabletop is, how to build and test it, and links to the website, CHANGELOG and SPEC; (5) no tracked file outside the test fixtures holds a home path, and no tracked file names the private client-studio repo or any client or partner (git grep for both returns nothing); (6) issues and projects are off, homepage https://tabletop.coachsteff.live and a few topics are set on CoachSteff/tabletop; (7) swift test passes.
- Notes: history scan 23 Dec found the private repo list in .tabletop/settings.json, so the flip itself is B-155.
- Started: 2026-12-23
- Sprint: 261223-sunny-quartz · worker: 261223-prime-salmon · attempt: 1 · model: claude-sonnet-5-6 · branch b-154
- Released: v0.13.0
- Done: 2026-12-23 · evidence: lead: LICENSE byte-identical to the reference MIT text in designed-by-coachsteff (2026 Steff Vanhaverbeke), GitHub licence API says MIT; TRADEMARKS.md, CONTRIBUTING.md and README.md read (brand, Tabletop name and icon reserved, Backlog.md fixture MIT and Simple Icons CC0 named); scan of the public tree: no home path outside fixtures copied from public repos, no client, partner or THOC name, only fake test tokens; design/references/settings-reference-1.png left out (a partner logo in a Dayshade wallpaper); issues and projects off, homepage and six topics set; swift test 440/440 on the merge, 447/447 after B-158; README renders on github.com/CoachSteff/tabletop with icon and badges · commits 94c5ae6, 94d1afb · worker 261223-prime-salmon, claude-sonnet-5-6, attempt 1

### B-145 Give Tabletop its own bug and idea templates in the public feedback repo  `P3`
- Added: 2026-12-22 · source: sprint 261222-long-reed (B-144: the feedback repo's templates list only Dayshade and Agentshade, so the site's feedback nav mails help@coachsteff.live for now)
- Done when: CoachSteff/feedback has bug-report-tabletop.yml and idea-tabletop.yml (fields for app version, device and OS), the generic templates list Tabletop, and the site's Report a bug and Suggest an idea links open them.
- Decision: Steff, 23 Dec 2026 09:21 via orchestrator 261222-smooth-carbon: "1. We'll open source Tabletop. So the answer is: Yes."
- Sharpened: 2026-12-23 by lead 261223-sunny-quartz: (1) CoachSteff/feedback main has .github/ISSUE_TEMPLATE/bug-report-tabletop.yml and idea-tabletop.yml in the shape of the Dayshade ones, with app version, device (Mac, iPhone, iPad) and OS version fields, labels as the siblings use; (2) the generic bug-report.yml and idea.yml list Tabletop wherever they list Dayshade and Agentshade; (3) every Report a bug and Suggest an idea link on index.html, support.html and privacy.html opens https://github.com/CoachSteff/feedback/issues/new?template=<file>, and support.html says where feedback goes; help@coachsteff.live stays as the mail route; (4) the four template URLs answer 200 without login after the push; (5) vnu exit 0 and no broken local link on the three pages; (6) the live site shows the new links after publishing.
- Started: 2026-12-23
- Sprint: 261223-sunny-quartz · worker: 261223-apt-flood · attempt: 1 · model: claude-sonnet-5-6 · branch b-145
- Checked: 2026-12-22.
- Released: v0.13.0
- Done: 2026-12-23 · evidence: lead: CoachSteff/feedback main 74d097d has bug-report-tabletop.yml (App, App version, Device Mac/iPhone/iPad, OS version, Steps, Expected; labels bug, tabletop) and idea-tabletop.yml in the Dayshade shape, the generic bug and idea forms and the README list Tabletop; all templates parse (ruby YAML); label tabletop created; the form renders in Steff's signed-in browser with both labels; template files answer 200 and issues/new redirects to sign-in exactly as Dayshade's does; vnu exit 0 on the three pages and style.css, check_links 47 local refs 0 problems; live tabletop.coachsteff.live serves the template links (index 3, support 4, privacy 3) and no feedback mailto with a subject; help@coachsteff.live stays on support.html · commits d545bb1 (merge on the private history) · worker 261223-apt-flood, claude-sonnet-5-6, attempt 1

### B-158 Keep the followed-repo list out of public repos  `P1`
- Added: 2026-12-23 · source: sprint 261223-sunny-quartz (going public: Tabletop/AppModel.swift:310 picks any repo named "tabletop" as settings repo when none is set, which after B-155 is the public one); orchestrator 261222-smooth-carbon asked for a guard
- Done when: (1) with no settings repo set, the app picks a repo named "tabletop-settings" (never "tabletop"), and SPEC.md says so; (2) before it writes .tabletop/settings.json, the app refuses when the provider reports the repo as public (GitHub `private: false`; other providers by their own field, or a written reason why not), shows why in the Sync note in EN, NL and FR, and writes nothing; reading still works; (3) kit tests cover the default pick and the refusal (public refused, private written, unknown visibility handled as written down); (4) swift test and the Mac and iOS Simulator builds pass, no new warnings; (5) Steff's real preferences are untouched by test runs.
- Started: 2026-12-23
- Sprint: 261223-sunny-quartz · worker: 261223-cool-cove · attempt: 1 · model: claude-sonnet-5-6 · branch b-158
- Done: 2026-12-23 · evidence: lead on merged main 7106315: swift test 447/447 (SettingsWriteTests: defaultRepo picks tabletop-settings and returns nil for only "tabletop"; public refused with nothing written; private written; unknown visibility and a failed request write nothing; GitLab private/internal/public); Mac and iOS Simulator Debug builds succeed, only the usual AppIntents warning; diff read: every settings write goes through SettingsWrite (the only writeFile on .tabletop/settings.json), GitHub and Forgejo read `private`, GitLab `visibility`, other providers refuse by default; AppModel.swift default via SharedSettings.defaultRepo; Sync note text in EN, NL, FR (Localizable.xcstrings); SPEC.md says the settings repo must be private; Steff's Mac prefs still name her own choice (read by the lead) · commit 9b12334 · worker 261223-cool-cove, claude-sonnet-5-6, attempt 1
- Released: v0.13.0

### B-152 Bring back the simplified glyph at 16 and 32 px on macOS 26 and later  `P3`
- Added: 2026-12-22 · source: sprint 261222-ready-aspen, B-148 worker 261222-focal-flint
- Done when: with the layered AppIcon.icon in place, Finder list view and other 16 and 32 px places on macOS 27 show the simplified whole-pixel glyph from make-app-icon.swift (today Xcode 27 renders the .icon at every size and ignores the flat set), or the item records why the system cannot; captures at 16 and 32 px beside v0.11.0; both builds pass.
- Checked: 2026-12-22, seen in session 261222-focal-flint data/render/fallback.png; the glyph still reads at 32 px.
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: closed on the record-why route (the system cannot): lead read session 261222-grand-dolphin data/comparison.png (v0.11.0 flat, main, our 16/32 px images grafted beside the layers: rows 2 and 3 identical, row 1 the simple glyph) and s3.png (control probes: layers plus our flats and layers only look the same; our flats alone show the simple glyph, so the images are good and macOS prefers the layers); design/icon-candidates/README.md section B-152 records the assetutil table, the ignored size key in .icon, the unused loose .icns and the actool flags tried, on macOS 27.3 / Xcode 27.3 (macOS 26 not tested); scripts/make-app-icon.swift changed only in a comment, so no icon output changed; layered icon kept; worker: Mac and iOS Simulator builds without asset warnings, a re-run of make-app-icon a gives identical checksums · follow-up B-153 · worker 261222-grand-dolphin, claude-opus-5-6, attempt 1 · commit 5973d4d (merge after 6489ec5)
- Changelog: none, internal
- Released: v0.12.1

### B-151 Do not notify again for every question when the name in Settings changes  `P3`
- Added: 2026-12-22 · source: sprint 261222-ready-aspen, B-146 worker 261222-clever-granite
- Done when: after changing the name in Settings with notifications on, the next check notifies at most once (or not at all) for questions that already existed, shown in a kit test on the notifier; both builds pass.
- Checked: 2026-12-22, code reading, not reproduced.
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: lead on merged main 7487617: swift test 440/440 (NeedsYouNotifierTests: a name changed in steps with a check halfway notifies nothing for questions that already waited, a question that starts waiting later notifies once; relaunch, blank name, case-only change and notifications off covered); Mac and iOS Simulator Debug builds succeed; diff read: NeedsYouNotifier.rebaseline clears known repos, NeedsYouNotifications.nameChanged ignores case and outer spaces and saves like a check, called from AppModel.ownerName didSet (macOS, where notifications live); accepted trade-off: a question that starts waiting on the new name before the next check (at most 5 minutes) does not notify · worker 261222-crisp-crow, claude-sonnet-5-6, attempt 1 · commit 3d6c26f (merge 7487617)
- Released: v0.12.1

### B-150 Write the user's name, not "steff", in an autopilot pause  `P3`
- Added: 2026-12-22 · source: sprint 261222-ready-aspen, B-146 worker 261222-clever-granite
- Done when: a pause set from the app records `by:` from the name in Settings (TabletopKit/Sources/TabletopKit/Autopilot.swift:277 and :282), AutopilotView.swift:416 shows "you" for that name, and the autopilot dispatcher and the backlog skill still read the pause (checked against their source); kit tests; both builds pass.
- Checked: 2026-12-22, code reading; touches the protocol shared with the dispatcher.
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: lead on merged main fe74474: swift test 435/435 (AutopilotPauseTests: Steff writes byte-identical frontmatter, Ines writes ines, "  Anne Marie " quoted, blank writes paused_by: "", each read back by the existing reader; isBy cases); Mac and iOS Simulator Debug builds succeed; diff read: byHand/everywhere take by: name (trimmed, lowercased), callers pass model.waitingName (AutopilotView, BacklogView), AutopilotView says you when AutopilotPauseRecord.isBy(waitingName), unknown when empty; reader check: the backlog skill (SKILL.md:244) takes paused_by as free text and nothing on this Mac parses it, the dispatcher is not built yet (skills backlog B-004, Open) and its spec reads only paused; the you label checked by code and kit test, not on screen · worker 261222-pure-coral, claude-sonnet-5-6, attempt 1 · commit 0697df7 (merge fe74474)
- Released: v0.12.1

### B-149 Tell the user's own items from agent items by the name in Settings  `P3`
- Added: 2026-12-22 · source: sprint 261222-ready-aspen, B-146 worker 261222-clever-granite
- Done when: AgentMarker treats a `source:` starting with the name from Settings as human (today only "steff", TabletopKit/Sources/TabletopKit/AgentMarker.swift:51), with kit tests for another name and for Steff; both builds pass.
- Checked: 2026-12-22, code reading.
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: lead on merged main b5bcc31: swift test 433/433 (AgentMarkerTests: Ines human, steff then an agent's, blank name matches no source, Steff keeps the old results); Mac and iOS Simulator Debug builds succeed, only the existing AppIntents note; diff read: AgentMarker.isAgentSource reuses WaitingOnMe.question (whole word, ignoring case), BacklogView passes model.waitingName; grep: no "steff" literal left in AgentMarker.swift · worker 261222-onyx-horse, claude-sonnet-5-6, attempt 1 · commit 2e9621a (merge b5bcc31)
- Released: v0.12.1

### B-140 Keep "unsaved" and "Saving" on screen at the largest text size on iPhone  `P3`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane B (B-134 review)
- Done when: at the largest accessibility size on iPhone 17 Pro the unsaved count and Saving show in EN, NL and FR without opening a menu; both builds pass.
- Checked: 2026-12-22, "1 niet bewaard", "1 non enregistré" and "Enregistrement…" go into the menu there.
- Sharpened: 2026-12-22 by lead 261222-ready-aspen: iPhone 17 Pro at accessibility-extra-extra-extra-large, EN, NL and FR: the unsaved count and Saving are on screen without opening the "..." menu, not cut off, with + and More still reachable; captures on main first, then the branch; the failed-save mark and Retry from B-134 stay on screen in all three; at the default text size the toolbar looks as on main; VoiceOver keeps the full words ("1 unsaved", "Saving"); the Mac toolbar is pixel-identical to main; swift test and both builds pass.
- Started: 2026-12-22
- Sprint: 261222-ready-aspen · worker: 261222-brave-elm · attempt: 1 · model: claude-opus-5-6 · branch b-140
- Done: 2026-12-22 · evidence: lead on merged main 9705abc: swift test 431/431, Mac and iOS Simulator Debug builds succeed; diff read (BacklogView.swift shortSaveStatus only for compact width at accessibility sizes: clock plus number with accessibilityLabel "<n> unsaved", spinner alone labelled Saving…); overview read by the lead (session 261222-brave-elm data/overview.png, iPhone 17 Pro, main left, branch right, saved, unsaved, many, saving, failed in EN, NL, FR at default and largest size): on main NL and FR unsaved and all saving at the largest size went into the "..." menu; on the branch the clock with 1 or 12 and the spinner are on screen in all three, with + and More beside them; failed mark and Retry unchanged; every default-size row identical to main; English at the largest size now also shows the number only; worker: AX labels and Mac toolbar pixel-identical (matrix-after.log, final-mac.log) · commit 2e77fdb (merge 9705abc)
- Released: v0.12.0

### B-147 Keep the counts readable on a focused repo row in the iPad sidebar  `P3`
- Added: 2026-12-22 · source: sprint 261222-long-reed, B-143 worker 261222-still-seal (iPad simulator)
- Done when: on an iPad with a keyboard, the selected repo row with keyboard focus shows its Doing, Ready and Blocked counts with at least 3:1 contrast against the row (today solid blue with blue, green and orange counts); both builds pass.
- Checked: 2026-12-22, seen, not reproduced by the lead.
- Sharpened: 2026-12-22 by lead 261222-ready-aspen: on an iPad simulator in landscape with the selected repo row keyboard-focused, the Doing, Ready and Blocked counts measure at least 3:1 against the row's fill (pixel values sampled from the capture, light and dark); the same row selected but unfocused, unselected rows, the iPhone list and the Mac sidebar look as on main (captures compared); VoiceOver still reads the counts; both builds pass.
- Started: 2026-12-22
- Sprint: 261222-ready-aspen · worker: 261222-sleek-breeze · attempt: 1 · model: claude-opus-5-6 · branch b-147
- Done: 2026-12-22 · evidence: lead on merged main 9705abc: swift test 431/431, Mac and iOS Simulator Debug builds succeed; diff read (ContentView.swift RepoRow.countStyle: with backgroundProminence .increased on iOS the counts take the system background colour, else as before; Mac unaffected by #if os(iOS)); contrast measured by the lead from the worker's iPad captures (session 261222-sleek-breeze data/row-main.png, row-branch.png; WCAG luminance, fill vs strongest count pixel): light 1.88 on main to 3.13, dark 1.98 to 9.04; unselected rows identical in both captures; iPhone list, Mac sidebar and AX labels as on main (worker: ui-main/ui-branch logs, mac logs) · commit a247468 (merge fa4435d)
- Released: v0.12.0

### B-148 Give the app icon layers for the Liquid Glass look on macOS and iOS 26 and later  `P3`
- Added: 2026-12-22 · source: sprint 261222-long-reed (B-142: the installed 0.11.0 icon is a flat image that macOS 27 wraps in its own glass rim and tints)
- Done when: the picked art (design/icon-candidates, A) exists as a layered Icon Composer .icon (background gradient, white glyph as its own layer) that Xcode builds for macOS, iOS and iPadOS, with light, dark and tinted looks checked on this Mac's Dock and an iPhone home screen; scripts/make-app-icon.swift still makes the website files; both builds pass.
- Checked: 2026-12-22.
- Sharpened: 2026-12-22 by lead 261222-ready-aspen: (1) an Icon Composer bundle AppIcon.icon in the app target (icon.json plus Assets/, background gradient from candidate A, the white glyph as its own layer, light, dark and tinted/clear looks set) is written by `swift scripts/make-app-icon.swift a`, re-runs give identical bytes; (2) Mac and iOS Simulator Debug builds pass with no icon warning, the built Mac app still carries a flat fallback for macOS 15 (AppIcon in Assets.car per `assetutil --info`, or an .icns) and the iOS app lists its icon in CFBundleIcons; (3) on this Mac (macOS 27) the Dock shows the layered icon in light, dark and tinted, captured beside v0.11.0's flat icon in the same three looks, and judged by the lead not worse; any system appearance setting changed for a capture is read first and restored on every exit; (4) an iPhone 17 Pro simulator home screen shows it in light and dark (tinted if simctl can set it, else said so); (5) website/favicon-32.png, website/apple-touch-icon.png and website/img/icon.png are byte-identical to main; `swift scripts/make-app-icon.swift old` shows the old icon again (no .icon left winning) and `a` restores it identically; (6) design/icon-candidates/README.md says how the .icon is made.
- Started: 2026-12-22
- Sprint: 261222-ready-aspen · worker: 261222-focal-flint · attempt: 1 · model: claude-opus-5-6 · branch b-148
- Done: 2026-12-22 · evidence: lead on merged main 4561923: `swift scripts/make-app-icon.swift a` on main leaves git clean (identical bytes), `old` removes Tabletop/AppIcon.icon and `a` restores it with git clean again; website icons unchanged since 0d80ecd; swift test 431/431, Mac and iOS Simulator Debug builds succeed with no icon warning; built Mac app has AppIcon.icns and 11 AppIcon renditions in Assets.car (assetutil), iOS Info.plist CFBundleIcons names AppIcon; contact sheet read by the lead (session 261222-focal-flint data/contact-sheet-dock.png): real Dock and 280 px renders, v0.11.0 beside B-148 in light, dark, tinted dark, tinted light, clear dark: light the same, dark a deep teal tile instead of the bright one, tinted and clear slightly brighter, none worse; data/render/fallback.png: glyph still reads at 32 px; iPhone home screen in light, dark, tinted, clear (data/contact-sheet-ios.png, worker); icon-style defaults absent before and after, AppleInterfaceStyle Dark before and after (worker); README:22,28 · commit 9aea98f (merge 4561923)
- Released: v0.12.0

### B-146 Let Waiting on me look for the user's own name, not only Steff  `P2`
- Added: 2026-12-22 · source: sprint 261222-long-reed, B-144 worker 261222-strong-iron
- Done when: Settings holds a name (default from the device owner or empty with a prompt), Waiting on me, its answer field, the notification and Autopilot's "needs you" use it (today "Steff" is fixed at TabletopKit/Sources/TabletopKit/WaitingOnMe.swift:24, AutopilotOverview.swift:81, Tabletop/ItemViews.swift:96); kit tests cover a different name; appstore/metadata.md and the website's Waiting on me answer match; both builds pass.
- Checked: 2026-12-22, any downloader who is not Steff sees an empty Waiting on me.
- Sharpened: 2026-12-22 by lead 261222-ready-aspen: (1) Settings on Mac and iPhone/iPad hold "Your name", saved across launches; (2) with no saved name, the Mac starts from the first word of the account's full name (NSFullUserName, "Steff" on Steff's Mac) for every install; on iOS and iPadOS an install that already follows a repo or holds a token gets "Steff" on first launch of this version, a fresh one starts empty, and Waiting on me then shows one line pointing to Settings instead of questions; (3) Waiting on me, its count badge, the answer field (ItemViews.swift:96), the needs-you notification, Autopilot's needs-you and a new item's `source:` ("<name> (Tabletop)", ItemViews.swift:307) all use the saved name; no "Steff" literal is left in that logic outside demo data; (4) an empty or blank name matches nothing; matching stays case-insensitive and whole-word; kit tests cover "Ines" matching, "Steff" then not matching, and empty matching nothing; (5) -demo runs still show their questions; (6) new strings exist in EN, NL and FR; (7) website/index.html's Waiting on me answer and appstore/metadata.md say it looks for the name in Settings; (8) Steff's sandboxed prefs plist is unchanged by test runs; swift test and both builds pass.
- Started: 2026-12-22
- Sprint: 261222-ready-aspen · worker: 261222-clever-granite · attempt: 1 · model: claude-sonnet-5-6 · branch b-146
- Done: 2026-12-22 · evidence: lead on merged main 85fd4fa: swift test 431/431 (OwnerNameTests: Mac account name, iOS existing gives Steff, iOS fresh empty, saved wins; WaitingOnMeTests: Ines matches, Steff then not, blank matches nothing); Mac and iOS Simulator Debug builds succeed, no new warnings; diff read (OwnerName.swift, AppModel.startingName saves once, demo runs use the demo defaults suite, waitingName used by list, badge, answer field, notification, Autopilot needs-you, source via OwnerName.source); grep: no "Steff" literal left in that logic outside OwnerName.original and demo data; screens read: Mac Settings Your name card shows Steff from the account (worker capture), iPhone empty-name state with Open Settings; EN/NL/FR strings present for all five new texts; vnu on website/index.html exit 0; website, appstore/metadata.md and SPEC.md describe the setting; worker: Steff's sandboxed prefs cmp identical · commit 7e71696 (merge 85fd4fa)
- Released: v0.12.0

### B-144 Rework the Tabletop website to the shape and polish of the Dayshade and Agentshade sites  `P2`
- Added: 2026-12-22 · source: Steff, 22 Dec 22:11 via orchestrator 261222-smooth-carbon ("have a look at dayshade.coachsteff.live and agentshade.coachsteff.live for what I expect to see on the website for Tabletop")
- Done when: website/index.html has, in this order or close to it, a feedback nav, a hero with the app icon and the Mac download, a screenshots section with the B-143 screens, a why story, What it does, a privacy section, Make it yours, Install (Mac now; iPhone and iPad named as coming, no store or TestFlight link), Questions and answers, How it was built, Designed by CoachSteff and a footer linking privacy and support; it uses the shared stylesheet pattern of its siblings; it claims nothing untrue (no open source, no App Store availability, no results or income claims, R20), no analytics or third-party scripts, relative paths only; privacy.html and support.html keep working and match the new look; every local link and image resolves; the HTML validates without errors (vnu or equivalent); captures of the page at 1440 px and 390 px wide in light and dark show no overlap or overflow.
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: lead on merged main b448298: read all four index captures (1440 and 390, light and dark; session 261222-long-reed data/site-captures/): feedback nav (mailto, see B-145), hero with the new icon and Mac download, screenshots section with all six B-143 images (dark Mac board in dark mode), why story, What it does (9 cards), privacy section, Make it yours with shortcuts, Install (Mac zip; iPhone and iPad "coming", no store link), 9 questions, How it was built, Designed by CoachSteff, footer to privacy and support; no open-source, store or results claims; spot-checked facts against git and code (first commit 6 Dec, 435 commits, 13 tags, AutoSave.quiet 10 s, classic token with repo scope); privacy.html now names every hosting service (effective 23 Dec 2026), support.html no longer says only GitHub; check_links.py: 47 local refs, 0 problems, 0 script tags; vnu (openjdk 21): html and css exit 0, no messages; 390 px document width 390 · commit 76658c8 (merge b448298)
- Released: v0.11.0

### B-143 Capture current screenshots of Tabletop on Mac, iPhone and iPad for the website  `P2`
- Added: 2026-12-22 · source: orchestrator 261222-smooth-carbon (the website rework needs real screens)
- Done when: Debug -demo runs give at least two Mac window captures (board, an open item), two iPhone and one iPad landscape capture, light appearance, English, default text size, no personal data (demo backlogs only, nothing from Steff's repos), saved as WebP under 300 KB each with the PNG originals kept outside website/; website/img/screens/README.md lists each file with the device, state, launch arguments and an alt text; Steff's real app preferences are unchanged afterwards (plist compared before and after).
- Started: 2026-12-22
- Sprint: 261222-long-reed · worker: 261222-still-seal · attempt: 1 · model: claude-opus-5-6 · branch b-143
- Done: 2026-12-22 · evidence: lead looked at all six originals at full size (session 261222-long-reed data/screens-png/): mac-board, mac-board-dark, mac-item 2880x1800; iphone-board, iphone-item 1206x2622; ipad-board 2752x2064 landscape with sidebar and board; light (one dark), English, default size, demo repos only (tabletop-demo, website, notes, handbook; the demo text says "Waiting on: Steff"); WebPs 98 to 135 KB; README lists device, state, launch arguments, size and alt text; Steff's sandboxed prefs plist last modified 19:10, before the sprint (worker: before/after diff empty); only website/img/screens/ changed. Small blemishes accepted: the title is selected in mac-item, a window corner mark bottom right on iPad · commit e2d45d1 (merge f112c38)
- Changelog: none, internal (shows on the website with B-144)
- Released: v0.11.0

### B-142 Give Tabletop a new, modern app icon in the family of Steff's other apps  `P2`
- Added: 2026-12-22 · source: Steff, 22 Dec 22:11 via orchestrator 261222-smooth-carbon ("I also want a new, modern icon. You can render one in the same style as my other apps.")
- Done when: three candidates are rendered programmatically (CoreGraphics or SVG, from a script in the repo) in the family of Dayshade and Agentshade (squircle, rich gradient or glow, simple white line glyph about tables, boards or backlog cards), each kept in design/ with a 1024 PNG and a contact sheet that also shows the old icon and the two siblings at 1024, 128, 32 and 16 px; the picked one is built into AppIcon (macOS tile with its own squircle, margin and shadow; iOS/iPadOS a full-bleed opaque square) by one script, and the old artwork stays in design/ so a swap back is one command; the glyph reads at 16 px; website/favicon-32.png, website/apple-touch-icon.png and website/img/icon.png come from the same art; Mac and iOS builds pass and the built Mac app shows the new icon in Finder.
- Started: 2026-12-22
- Sprint: 261222-long-reed · worker: 261222-tall-falcon · attempt: 1 · model: claude-opus-5-6 · branch b-142
- Done: 2026-12-22 · evidence: lead: contact sheet read (design/icon-candidates/contact-sheet.png: A, B, C, old, Dayshade, Agentshade at 1024/128/32/16 on light and dark), picked A "cards on the table" (teal to lime, reads at 16 px, Dayshade's tile and horizon bar); `swift scripts/make-app-icon.swift a` re-run gives identical checksums for all 18 images; ios-1024 and apple-touch-icon 180 opaque, img/icon.png 512 tile with alpha, favicon 32; README names the one-command switch (a, b, c, old) and make-icon-from-png.sh is untouched; Mac and iOS Simulator Debug builds succeed on merged main, no AppIcon warning; worker rendered the built app icon via NSWorkspace (new icon) · commit 20b7688 (merge eb5f043)
- Released: v0.11.0
- Decision: Steff, 23 Dec 2026 09:21 via orchestrator 261222-smooth-carbon: "I like your icon very, very much!" Keep icon A, cards on the table, as the layered .icon shipped in v0.12.x.

### B-134 Keep a failed save visible on the iPhone in Dutch and French  `P2`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane B (B-103/B-104/B-110 review), seen in session 261222-snug-bluff data/g3.png
- Done when: on iPhone 17 Pro in EN, NL and FR a failed save shows without opening a menu and Retry is one tap away; both builds pass.
- Notes: the longer NL and FR labels push Not saved and Retry into the "..." menu (also on main before this sprint), so nothing on screen says the save failed.
- Checked: 2026-12-22.
- Decision: taken into sprint 261222-spry-finch by orchestrator 261222-zesty-flow, 22 Dec 19:53: an invisible failed save can lose edits; keep it small, a short label or icon is fine, VoiceOver must still say it; iPhone at the default and the largest accessibility text size, EN, NL, FR captures.
- Sharpened: iPhone 17 Pro; captures on main first, EN, NL, FR at the default and the largest accessibility text size; after, in all six the failed-save mark (icon or text, not only colour) and Retry are on screen without a menu, not cut off, one tap on Retry saves, + and More stay reachable; VoiceOver reads two buttons per language (Not saved / Niet bewaard / Non enregistré and Retry / Opnieuw / Réessayer) and the mark still shows the reason; Saved, unsaved and Saving look as on main; the Mac toolbar is pixel-identical to main in the failed state with the same names; swift test and both builds pass, no new warnings.
- Done: 2026-12-22 · evidence: lead on merged main 7017f6e: swift test 423/423, Mac and iOS builds succeed; overview read by the lead (session 261222-silver-sunset data/overview.png, iPhone 17 Pro, left main, right branch, EN NL FR, default and largest text size): on main NL and FR at default and all three at the largest size hide the save state in the menu; on the branch the red triangle and Retry/Opnieuw/Réessayer are on screen in all six, with + and More beside them; diff read by the lead (iPhone compact width shows the mark as icon only, label kept for VoiceOver); UI test with real taps on Retry against a stub (session 261222-silver-sunset data/ui.log), AX names Not saved/Retry, Niet bewaard/Opnieuw, Non enregistré/Réessayer and the mark shows the reason (session 261222-silver-sunset data/matrix.log) (lane); Mac AX trees identical, EN pixel-identical (lane). English on iPhone also shows only the triangle now · commit 864c52e (merge 7017f6e)
- Released: v0.10.0

### B-126 Apply the format changes to the global backlog skill  `P2`
- Added: 2026-12-22 · source: sprint 261222-spry-finch (B-120, B-121, B-122 criterion on the skill's format section; orchestrator 261222-zesty-flow, 22 Dec 19:00)
- Done when: the patches in docs/proposals/ are applied to ~/.agents/skills/backlog/SKILL.md per that repo's protocol (pull first, one commit, INDEX regenerated, pushed), and the format section names format_version as reserved (readers accept it, writers do not add it yet).
- Decision: Steff, 22 Dec 2026 19:47 (via orchestrator 261222-zesty-flow): "1. a", yes, commit and push the backlog-skill change to the shared skills at the end of the sprint; this one change only.
- Checked: 2026-12-22, B-120's patch passes git apply --check on the skills repo HEAD.
- Done: 2026-12-22 · evidence: lead: docs/proposals/backlog-skill-format.patch (the B-120, B-122 and B-121 patches in order plus the B-131 Notes rule) applied to ~/.agents/skills/backlog/SKILL.md after git pull --rebase (up to date), INDEX.md regenerated (unchanged), pre-commit gate passed, pushed to origin main as 72f2a1d 'skills(m5): backlog format version, checklists, depends and multi-line Notes as reserved'; format section names format_version, Depends on and both checklists as reserved (readers accept, writers do not add them yet) and the Notes continuation rule; untracked files of others in that repo left alone · commit skills repo 72f2a1d
- Changelog: none, internal
- Released: v0.10.0

### B-121 Split Done when into Acceptance criteria and Definition of Done checklists  `P3`
- Added: 2026-12-22 · source: B-070 comparison, Steff 22 Dec 18:46 (via orchestrator 261222-silver-dusk), docs/backlog-md-comparison.md "What to learn"
- Done when: an item can hold two checklists, acceptance criteria and Definition of Done, each line with a checked state, written in a format SPEC.md describes; Tabletop shows and ticks them on Mac and iPhone; every existing file with a single Done when line opens and saves unchanged byte for byte unless the user edits that item (kit tests with the current fixtures); the global backlog skill's format section is updated to match; both builds pass.
- Notes: depends on B-120, so a file with the new shape can be told apart.
- Skill criterion: waiting on Steff (skills repo). The backlog skill's format change is kept as a patch in docs/proposals/ (orchestrator 261222-zesty-flow, 22 Dec 19:00); applied and pushed only on her yes.
- Decision: every write of this item's new shape sits behind BacklogFormat.writesNewFormat (B-120); reading and showing it is always on.
- Sharpened: `- Acceptance criteria:` and `- Definition of Done:` with `  - [ ]`/`[x]` lines beside an optional Done when, nothing converted; an item with one acceptance criterion counts as having criteria for Ready (Definition of Done alone does not); tick, untick, add, change, remove only with the switch on, refused otherwise; a replayed tick finds its line by text or is skipped and reported; round-trip byte for byte; read-only look with the switch off; VoiceOver reads text and state; captures EN and NL; skill patch on top of the two before.
- Done: 2026-12-22 · evidence: lead on merged main e712959: SPEC.md 'Checklists' (shape, example, what stays text, criteria rule, switch, merge); swift test 423/423 in 36 suites (read both lists, one, none, [X], unknown lines, empty list; tick changes only its line; a replayed tick finds its line by text or is skipped and reported; last criterion on Ready or Doing cannot be removed; every write refused with the switch off, also through setField; notesAndListsLeaveEachOtherAlone in both orders; fixtures and this repo's BACKLOG.md round-trip byte for byte); captures read by the lead: session 261222-onyx-basalt data/mac/off-nl-sheet-0.png (switch off: both lists with their state as plain symbols, no edit controls, 'Dit mag leeg blijven: de acceptatiecriteria tellen ook') and mac/on-ticked-0.png; lane read iPhone NL on and iPhone EN off and the saved text after a tick (ticked line plus format_version: 1); worker: untick and re-read, AX output; the switch is still set only at AppModel.swift:146, xcstrings +96/-0; Mac and iOS builds succeed. Skill criterion: B-120, B-122 and B-121 patches apply in that order on a copy of the skills repo HEAD (lead); applied with B-126. Also in real builds: an item with an acceptance criterion may be Ready or Doing without a Done when · commit cac5817 (merge e712959)
- Released: v0.10.0

### B-131 Keep a line break in an item field from changing the structure of BACKLOG.md  `P2`
- Added: 2026-12-22 · source: sprint 261222-spry-finch, lane C (B-122 review; reproduced in a kit test on a throwaway copy, not in the app)
- Done when: kit tests show that a value with line breaks in the title and in every field stays on one line or is refused, and the file reads back with the same items and sections; both builds pass.
- Notes: a Notes text with line breaks holding "## Done" and "### B-009 Fake" adds a second Done section and a fake item and splits the items below it off from Ready; a title with a line break loses its priority into a made-up field. Pasted text is the likely way in. Was there before this sprint.
- Checked: 2026-12-22.
- Decision: taken into sprint 261222-spry-finch by orchestrator 261222-zesty-flow, 22 Dec 19:49 (Steff's 1a: clear the whole open list; it can corrupt a real BACKLOG.md). Title: refuse or normalise line breaks; Notes: stays multi-line but no line can start a section or item; kit tests with round-trip reading.
- Sharpened: one function BacklogText.oneLine turns every line break (\n, \r, \r\n, U+2028/2029/0085, VT, FF) into a space in every single-line value (title, Done when, Waiting on, Answer, evidence, commit, drop reason, source, project, dependency and autopilot values), normalised rather than refused; Notes stays multi-line with further lines indented two spaces under `- Notes:`, read back by field("Notes") and replaced whole by setField, so no stored line can start a section, item or field; kit tests through every write path read back the same items and sections; fixtures and this repo's BACKLOG.md round-trip byte for byte; after Apply the form shows the stored value with no phantom unsaved edit; SPEC.md gets the Notes continuation rule.
- Done: 2026-12-22 · evidence: lead on merged main 1436d3f: swift test 396/396 in 35 suites; LineBreakTests (reproduced first) keep title, every field and autopilot values on one line over 8 kinds of line break, refuse a title that is only line breaks, keep Notes multi-line with continuation lines indented two spaces so '## Done' and '### B-009 Fake' stay inside Notes and the file reads back with the same items and sections, blank and indented lines in Notes read back (blankAndIndentedLinesInNotesReadBack, read by the lead), hand-written unindented lines after Notes left as they are; theFixturesAndThisBacklogRoundTrip byte for byte; theFormShowsNoChangeForWhatIsAlreadyStored; one entry point BacklogText (oneLine, lines) used by setField, editTitle and the ops (diff read by the lead); SPEC.md rule added; Mac and iOS builds succeed. Not run in the app · commit edecb76 (merge 1436d3f)
- Released: v0.10.0

### B-110 Give the toolbar's Retry button its own VoiceOver name  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane B (B-068 worker finding, not checked)
- Done when: after a failed save the accessibility tree on Mac and iPhone reads Retry for the button, in EN, NL and FR, and the status beside it keeps its own text; both builds pass.
- Sharpened: AX tree before the fix recorded; after a failed save the button is named Retry (EN, NL, FR) on Mac and iPhone and Not saved is its own element with its own text; Retry still saves, Cmd+S unchanged, toolbar looks the same.
- Done: 2026-12-22 · evidence: lead on merged main 7c6a3a7: swift test 385/385 in 35 suites, Mac and iOS builds succeed; before, both Mac toolbar buttons were named 'Not saved' (session 261222-snug-bluff data/mac/before-retry-en.full); after, AX reads 'Not saved' and 'Retry' / 'Niet bewaard' and 'Opnieuw' / 'Non enregistré' and 'Réessayer' (lead read 'AXButton Réessayer' in the after trees); iPhone was already right; toolbar bitmaps identical to before; Retry saves against the stub; Cmd+S code unchanged (synthetic key test unreliable on main and branch alike, lane) · commit 02304c9 (merge 7c6a3a7)
- Released: v0.10.0

### B-103 Show in the sidebar that the Waiting on me count is incomplete  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane A (B-097 review)
- Done when: with one failed or loading repo the Waiting on me row on Mac and iPhone shows, also to VoiceOver, that its count is incomplete; with every repo checked it looks as today; captures; both builds pass.
- Sharpened: with a failed or loading repo the row shows the count is incomplete, also at 0, and VoiceOver says so in EN, NL, FR (Mac AX, iPhone accessibility dump); with every repo checked row and accessibility text equal main; captures Mac and iPhone: complete, failed, loading, plus NL failed.
- Done: 2026-12-22 · evidence: lead on merged main 7c6a3a7: swift test 385/385 in 35 suites, Mac and iOS builds succeed; Mac capture read by the lead (session 261222-snug-bluff data/g4.png: '1+' while loading, '?' with nothing known, NL 'Wacht op mij 2+' with one repo not checked); with every repo checked the row bitmaps equal main with 2 and 0 questions (lane, cmp); VoiceOver value on Mac and iPhone '2 so far, not all repos are checked' in EN, NL, FR (lane, AX output); iPhone session 261222-snug-bluff data/g1.png · commit 68e1a08 (merge 7c6a3a7)
- Released: v0.10.0

### B-104 Say when a refresh failed on an already loaded backlog  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane A (B-097 review, code reading of AppModel.refreshBacklog)
- Done when: after a failed refresh the repo keeps its content but counts as not freshly checked in Waiting on me, and a later successful refresh clears that; kit test; both builds pass.
- Notes: refreshBacklog drops the error, so Waiting on me can give the all-clear on an old copy. Not reproduced.
- Sharpened: defect shown first (a stubbed failing refresh of a loaded backlog gives an all-clear on main); after a failed refresh the board keeps content and edits but the repo counts as not checked in Waiting on me, with the reason, its known questions still listed; cleared by the next successful refresh (also unchanged file) and by a successful save; Try again re-reads without blanking the board; rule in TabletopKit with a kit test failed-then-ok.
- Done: 2026-12-22 · evidence: lead on merged main 7c6a3a7: swift test 385/385 in 35 suites, Mac and iOS builds succeed; defect shown on the old code (session 261222-snug-bluff data/ios/before-b104-allclear.log: allClear with failures=[] after a failed refresh, read by the lead); rule Rechecks in TabletopKit/WaitingStatus.swift with kit tests failed-then-ok, pending, cancelled; AppModel.refreshBacklog now records a failed, cancelled or missing read and clears it on the next good read, a save or a merge (diff read by the lead); board and edits kept, Try again re-reads without blanking (session 261222-snug-bluff data/ios/after-b104-flow.log, after-b104-edits*.log, lane). Behaviour: a refresh now also reads repos with unsaved edits, only to check them · commit 1559ffb (merge 7c6a3a7)
- Released: v0.10.0

### B-119 Open a real Backlog.md board in a live sitting  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane B (B-099 review)
- Done when: with a real token, a followed public repo that has a Backlog.md tasks folder (for example MrLesk/Backlog.md) shows its board read-only and one task opens with the same ID, title and status as on GitHub; zero writes; Mac and iPhone.
- Notes: B-098/B-099 were proven on stubs only.
- Sharpened: via -followed on a throwaway copy: board read-only, one task opened, ID, title and status equal the file read with gh api at the same commit; every request a GET to api.github.com and 0 non-GET, after a deliberate test write was refused and logged; no token in any file, log, defaults or Keychain; Steff's real prefs and Keychain attributes unchanged; no macOS dialog answered.
- Done: 2026-12-22 · evidence: live sitting on a throwaway copy of main b80a3cf (own bundle id, token from gh auth token in memory) against the public MrLesk/Backlog.md at 6225062: board read-only on Mac and iPhone, all 293 tasks equal to the files in ID, title and status (lane re-ran the comparison); lead fetched backlog/tasks/back-911 at 6225062 with gh api: id BACK-911, title 'Modernize TUI on neo-neo-bblessed 2.0 …', status Done, matching session 261222-airy-panther data/caps/mac-task.png (read by the lead); request logs read by the lead: mac-full 299, ios-full 299, ios-first 106 GET lines, 0 PUT/POST/PATCH/DELETE, the token's own repo list refused on purpose; guard tests refused and logged every write method; before/after snapshots of Steff's Tabletop prefs and Keychain attributes identical (cmp by the lead); no token in the copy's container (lane); no dialog answered. No defect, no code · commit none (no code change)
- Changelog: none, internal
- Released: v0.10.0

### B-122 Let an item name the items it depends on by ID  `P3`
- Added: 2026-12-22 · source: B-070 comparison, Steff 22 Dec 18:46 (via orchestrator 261222-silver-dusk), docs/backlog-md-comparison.md "What to learn"
- Done when: an item can list the IDs it depends on in a line SPEC.md describes; Tabletop shows them as links that open the named item, marks one that does not exist, and keeps the free-text Waiting on as it is; existing files read and save unchanged (kit tests); Mac and iPhone captures; the global backlog skill's format section is updated to match; both builds pass.
- Notes: depends on B-120. The upstream board view (B-099) already shows upstream dependency IDs as written.
- Skill criterion: waiting on Steff (skills repo). The backlog skill's format change is kept as a patch in docs/proposals/ (orchestrator 261222-zesty-flow, 22 Dec 19:00); applied and pushed only on her yes.
- Decision: every write of this item's new shape sits behind BacklogFormat.writesNewFormat (B-120); reading and showing it is always on.
- Sharpened: line `- Depends on: B-005, B-012`; anything else stays text; missing IDs reported as not in this backlog; writes only with the switch on, refused through setField otherwise; own ID refused; renumbered adds follow through rebase; round-trip byte for byte; Waiting on unchanged; links open the item, missing ones marked, VoiceOver tells which (AX); no writing control in non-demo builds; captures EN and NL; skill patch on top of B-120's.
- Done: 2026-12-22 · evidence: lead on merged main 97e7d8f: SPEC.md 'Dependencies' (line shape, what stays text, rules, the switch); swift test 380/380 in 34 suites (parsing, refusal with the switch off also through setField, own and unknown IDs refused, renumbered add followed, fixtures and this repo's BACKLOG.md round-trip byte for byte); Mac capture read by the lead (session 261222-refined-lynx data/mac/on-chain-0.png: B-006 and B-004 as links with their status, B-099 marked 'Not in this backlog', note that it may be archived); lane read iPhone NL on, iPhone EN and Mac NL off (no edit controls); worker: links from closed items, draft kept through a link chain, AX (B-006 a link, B-099 text); the switch is still set only at AppModel.swift:144 and the edit controls follow it (ItemViews.swift:31); xcstrings +128/-0; Mac and iOS builds succeed. Skill criterion: B-120 and B-122 patches apply in order on a copy of the skills repo HEAD (checked by the lead); applying waits on Steff, B-126 · commit 730a201 (merge 97e7d8f)
- Released: v0.10.0

### B-117 Search a read-only Backlog.md board  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane B (B-099 review)
- Done when: search finds tasks by ID and title among those loaded, says when not all are loaded, sends no write, and works on Mac and iPhone in EN, NL and FR; both builds pass.
- Sharpened: kit tests match ID and title among loaded tasks ignoring case, accents and outer spaces, sections in board order including closed ones, empty query shows the board as before; on the 294-task demo board with 100 loaded the search says how many of how many it covers, with and without matches, and Show more widens it (line gone when all are loaded); unreadable files stay listed; zero requests while searching (request log and write count unchanged); Cmd+F focuses the field on the Mac; a match opens its task; captures in EN, NL, FR and the AX text.
- Done: 2026-12-22 · evidence: lead on merged main 9dec31b: swift test 364/364 incl. new UpstreamTaskStoreTests (ID and title, case, accents, outer spaces, board order with the finished section, empty query, loaded tasks only); iPhone NL capture read by the lead (session 261222-ready-slate data/m-nl.png: 'Dit doorzoekt 100 van de 294 taken: wat tot nu toe geladen is', matches in board order, no-match row, Meer tonen reachable); lane read the Mac and iPhone EN, NL, FR overviews and AX trees (clearing restores the tree, headers are headings, rows buttons); all 3207 logged provider calls writes: 0, call count unchanged while typing (worker); Cmd+F focuses the field, a match opens TASK-12 (worker); 4 new strings, additions only; SPEC.md line added; Mac and iOS builds succeed · commit 98d236c (merge 9dec31b)
- Released: v0.10.0

### B-111 Let Move to in the item sheet count a typed Done when  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane A (B-096/B-073 review)
- Done when: typing a Done when on an Open item and choosing Move to Ready in the item sheet saves the draft and the move succeeds, on Mac and iPhone; a refusal still keeps the draft; both builds pass.
- Sharpened: typed Done when plus Move to Ready, Doing or Open in the sheet saves draft and move all-or-none; a refusal changes nothing, shows its reason on the sheet and keeps the draft; after a move the form follows the saved item so a later Apply makes no duplicate edit; row context menu unchanged; shown in the running app on Mac and iPhone.
- Done: 2026-12-22 · evidence: lead on merged main 1e1a7f2: swift test 362/362 in 33 suites, Mac and iOS builds succeed; captures read by the lead: Mac session 261222-nimble-bamboo data/mac/tile.png (typed Done when, Move to Ready shows Ready; refusal alert 'B-007 needs a Done when before it can be Ready or Doing' with the draft kept; answer and move) and iPhone session 261222-nimble-bamboo data/ios/re.noindex-refused-alert.png; typed Done when plus Move to Ready, Doing or Open is one all-or-none step (ItemTransition.move, kit tests); a refusal makes 0 edits and keeps the draft (session 261222-nimble-bamboo data/ios/re.noindex-refused-after.state); Apply after the move adds no edits (session 261222-nimble-bamboo data/ios/re.noindex-ready-applied.state); row context menu as before (session 261222-nimble-bamboo data/mac/work-ctx-*). Mac captures predate the rebase on B-120; iPhone repeated after it · commit b551316 (merge 1e1a7f2)
- Released: v0.10.0

### B-113 Let Drop go through when a typed answer cannot be sent  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane A (B-096/B-073 review)
- Done when: on a Blocked item without a Done when, a typed answer plus Drop either drops the item or says plainly to clear the answer first; found in the code, reproduce first; both builds pass.
- Sharpened: reproduced first in a kit test on main; chosen: Drop (and Done) go through and the typed answer is kept in the file with its question, never lost; Send answer and Apply without a Done when still refuse as today, nothing changed.
- Done: 2026-12-22 · evidence: lead on merged main 1e1a7f2: swift test 362/362 in 33 suites, Mac and iOS builds succeed; reproduced first (Done and Drop refused with needsDoneWhen, session 261222-nimble-bamboo data/B-113-red.log); now Done and Drop go through and the typed answer is kept in the file with its question (session 261222-nimble-bamboo data/ios/re.noindex-drop-closed.state); Apply and Send answer without a Done when still refuse and change nothing (kit test, session 261222-nimble-bamboo data/ios/work-ans-send-alert.png) · commit b3749bf (merge 1e1a7f2)
- Released: v0.10.0

### B-112 Pair a question only with its own answer  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane A (B-096/B-073 review)
- Done when: an item that was answered, blocked again with a new question and then moved out without an answer no longer shows the new question beside the old answer; kit test; both builds pass.
- Sharpened: kit test: answered, blocked again with a new question, moved out without an answer (to Ready, Doing, Open, Done, Dropped): the new question is not paired with the old answer, which stays readable; existing pairing tests unchanged and green; no new field, no text lost.
- Done: 2026-12-22 · evidence: lead on merged main 1e1a7f2: swift test 362/362 in 33 suites, Mac and iOS builds succeed; AnsweredQuestionTests and ItemTransitionTests cover moving out without an answer to Ready, Doing, Open, Done and Dropped (red before: session 261222-nimble-bamboo data/B-112-red.log), existing pairing tests unchanged and green; the unanswered question moves below the older answers (parkUnansweredQuestion), no field added, no line lost (diff read by the lead); iPhone session 261222-nimble-bamboo data/ios/re.noindex-pair-after.png · commit 349feb1 (merge 1e1a7f2)
- Released: v0.10.0

### B-116 Keep a -demoSetup run from writing to real repos  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane C (B-078 review, code reading, not tried)
- Done when: after a -demoSetup walkthrough with an accepted token no write request leaves the app (stub request log); normal setup unchanged; both builds pass.
- Notes: the walkthrough still checks a pasted token with GitHub; with a real token it then loads the real repos, so a follow could write to a real settings repo. Already so before B-078.
- Sharpened: the stub log shows zero non-GET requests after a -demoSetup walkthrough with an accepted dummy token, follow and skills step included; the normal setup code path is unchanged.
- Done: 2026-12-22 · evidence: lead on merged main cd70f3b: stub request logs in session 261222-ivory-lagoon data/log read by the lead: before116 6 GET + 1 PUT of .tabletop/settings.json, after116 6 GET + 0 non-GET (-demoSetup walk with an accepted dummy token, follow and Create backlog), normal116 without demo args still 1 PUT; AppModel.provider(for: connection) wraps every provider in ReadOnlyProvider in any DEBUG demo run, while -demoFormat's in-memory DemoProvider is returned before it (read by the lead); swift test 347/347, Mac and iOS builds succeed · commit c4e8bf9 (merge cd70f3b)
- Changelog: none, internal
- Released: v0.10.0

### B-115 Keep -demo runs from saving the window size in the real settings  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane C (B-077/B-083 review)
- Done when: the real preferences file is identical before and after a Mac -demo run in which the window is resized; normal runs still remember their window; both builds pass.
- Notes: macOS stores the main window frame in the app's standard preferences, outside the demo suite; a demo run changed it from 1000x680 to 1100x900 on 2026-12-22.
- Sharpened: the real prefs plist is identical before and after a -demo run with a window resize and a sidebar resize; normal runs' window memory proven with a throwaway build on a scratch domain.
- Done: 2026-12-22 · evidence: lead on merged main cd70f3b: session 261222-ivory-lagoon data/prefs real-before.plist and real-after.plist cmp-identical around a -demo run with window and sidebar resized (the real settings are the sandbox container's ~/Library/Containers/be.csworkx.tabletop/Data/Library/Preferences/be.csworkx.tabletop.plist; ~/Library/Preferences/be.csworkx.tabletop.plist is a stale file of 21 Dec); before the fix a scratch bundle id wrote the frame and split keys; normal runs on a scratch bundle id still reopen at the resized size (lane); fix only under macOS + DEBUG + demo run (TabletopApp.init replaces setFrameAutosaveName, saveFrameUsingName and NSSplitView autosaveName; read by the lead); side effect: demo windows open at default size; swift test 347/347, Mac and iOS builds succeed · commit 1655d18 (merge cd70f3b)
- Changelog: none, internal
- Released: v0.10.0

### B-120 Put a version number on the BACKLOG.md format  `P2`
- Added: 2026-12-22 · source: B-070 comparison, Steff 22 Dec 18:46 (via orchestrator 261222-silver-dusk), docs/backlog-md-comparison.md "What to learn"
- Done when: BACKLOG.md frontmatter carries a format version (key and value written down in SPEC.md); TabletopKit reads files with and without it, writes it on a new file and leaves an existing file's value alone unless the user upgrades it; a file with a newer version than the app knows opens read-only with a plain message and makes zero writes (kit tests for all four cases); the global backlog skill's format section names the same key and version in the same change set; both builds pass.
- Notes: touches the global backlog skill (format section) as well as Tabletop; that skill change follows the skills repo's own protocol.
- Decision: Steff 22 Dec 18:52 (3b, via orchestrator 261222-zesty-flow): designed and tested only. One switch in TabletopKit, BacklogFormat.writesNewFormat, false in every real build and true only in kit tests and -demo; the version key is written on a new file only with it on. Reading is always on. Nothing new reaches a real repo this sprint.
- Skill criterion: waiting on Steff (skills repo). The backlog skill's format change is kept as a patch in docs/proposals/ (orchestrator 261222-zesty-flow, 22 Dec 19:00); applied and pushed only on her yes.
- Sharpened: key `format_version`, known version 1 (covers the depends line and both checklists); no key reads and saves as today; any other value (2+, 0, empty, text, duplicates) opens read-only through the existing unreadable state with zero writes and every BacklogOp throwing; BacklogFormat(writesNewFormat:) injected, false by default, true only under #if DEBUG with -demo itself (not -demoSetup); an ordinary edit never adds the key, an explicit upgrade op does and only with the switch on; kit tests for switch on and off (off gives text byte-identical to today); every fixture and this repo's BACKLOG.md round-trip byte for byte; captures Mac and iPhone EN and NL via -demoFormat newer with write count 0; skill patch applies with git apply --check.
- Done: 2026-12-22 · evidence: lead on merged main b9397ea: SPEC.md 'Format version' holds the design (key format_version, value 1, missing key, unknown values read-only, upgrade op, the switch); swift test 347/347 in 33 suites, FormatVersionTests 10/10 (with and without the key, new file with switch on and off, upgrade, 14 unknown forms refuse every op with 0 stub writes; 4 fixtures and this repo's BACKLOG.md round-trip byte for byte); switch default false (kit test) and set once at AppModel.swift:144 under #if DEBUG to demo && the exact -demo argument (read by the lead); captures read by the lead (session 261222-fleet-zinc data/caps): mac-newer-en-0.png and ios-newer-nl.png show 'Made for a newer version of Tabletop' / 'Gemaakt voor een nieuwere versie van Tabletop', the file's text, Try again and Open on GitHub, no edit control; the demo provider logs 'writes: 0' and a refused write when the file turned newer; Mac AX reads the heading in NL; xcstrings +80/-0; Mac and iOS builds succeed. Skill criterion: docs/proposals/backlog-skill-B-120.diff passes git apply --check on ~/.agents/skills HEAD; applying it waits on Steff, tracked as B-126 · commit ef3531c, 63163f4 (merge b9397ea)
- Released: v0.10.0

### B-114 Turn autocorrection off for the check commands on iPhone  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane C (B-077/B-083 review)
- Done when: the autopilot check Command fields behave like the deploy command fields (no autocorrection or capitalisation), shown by typing a command autocorrect would change; both builds pass.
- Notes: from reading AutopilotView.swift, not reproduced.
- Sharpened: a throwaway UI test types a command that autocorrect or capitalisation changes into a check Command field: changed on main, unchanged on the branch; check and deploy fields share one modifier with both off; other fields and the Mac unchanged.
- Done: 2026-12-22 · evidence: lead on merged main 84e9979: UI test logs read by the lead (session 261222-slim-garnet data/test-main.log, test-b114.log, iPhone 17 Pro simulator, -demo, typed 'teh ok' on the software keyboard): check Command main 'The ok' vs branch 'teh ok'; deploy field main 'Teh ok' vs branch 'teh ok'; Reason 'The ok' on both (other fields unchanged); one shellInput() modifier in AutopilotView.swift turns autocorrection and (iOS) capitalisation off for check and deploy fields; on the Mac the check fields now also have autocorrection off, like the Mac deploy fields already had; swift test 337/337, Mac and iOS builds succeed · commit c336092 (merge 84e9979)
- Released: v0.10.0

### B-109 Ignore a settings read that is older than the last save  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane C (B-102 review, code reading, not reproduced)
- Done when: a settings read that returns after a save has finished changes neither the revision nor the base, so Settings does not show "not saved" after a successful save; test; both builds pass.
- Sharpened: a read started before a save finished changes neither revision, base, followed list nor status; a read started after it still applies; the test forces the order.
- Done: 2026-12-22 · evidence: lead on merged main 6736696: swift test 337/337 incl. aReadFromBeforeASaveIsNotCurrentAndOneAfterItIs; SettingsSaves marks each read and AppModel drops a read (also its error) that a finished save overtook (diff read by the lead); session 261222-golden-bison data/logs after-stale.log in sync after the late read; Mac and iOS builds succeed · commit 7d54406 (merge 6736696)
- Released: v0.10.0

### B-108 Keep settings entries this version cannot read  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane C (B-102 review, code reading, not reproduced)
- Done when: a followed-list id this version cannot read survives a follow, an unfollow and a conflict in the shared settings file, so an older app never drops a newer app's repos; tests; both builds pass.
- Sharpened: an unknown id survives follow, unfollow, conflict, the B-107 retry and a relaunch, stays under the same key, and never shows in the UI.
- Done: 2026-12-22 · evidence: lead on merged main 6736696: swift test 337/337 incl. the anUnreadableEntry tests (follow, unfollow, conflict, retry); SharedSettings keeps unreadable ids in repos/otherRepos under the key they came from and never as repos (diff read by the lead); session 261222-golden-bison data/logs after-unread.log, after-unread-fail.log, after-unread-relaunch.log; Mac and iOS builds succeed · commit dc37be8 (merge 6736696)
- Released: v0.10.0

### B-107 Save unsaved follows by itself at the next refresh  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane C (B-102 review, code reading, not reproduced)
- Done when: after a failed save of the followed list, the next refresh that reads the settings file writes the pending change once; no write when nothing is pending; stub tests; both builds pass.
- Sharpened: the retry goes through SharedSettings.write, merged on the file just read; at most one save per refresh (no loop on failure, Settings keeps saying not saved); no write when nothing is pending, when the file cannot be read or parsed, or in demo or sample runs.
- Done: 2026-12-22 · evidence: lead on merged main 6736696: swift test 337/337 in 32 suites incl. anUnsavedChangeIsSavedAfterAReadOfTheFile, nothingPendingWritesNothing; stub run logs (session 261222-golden-bison data/logs) read by the lead: after-retry.log shows one PUT per refresh while the save keeps failing and status stays Could not save settings, then in sync; after-badjson.log and after-nofile.log no retry write; writeSharedSettings keeps its !sample, !demo guard (read in the diff); Mac and iOS builds succeed. Behaviour to know: picking a settings repo that has a file, with local follows never synced, now writes the merged list at once · commit 385f593 (merge 6736696)
- Released: v0.10.0

### B-118 Look up GitLab's default branch once per board  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane B (B-099 review)
- Done when: a kit test shows one default-branch lookup per board load on GitLab (today GitLabClient.readFile asks for it per file, so 100 tasks cost 200 requests); native backlogs behave as before.
- Sharpened: one UpstreamTaskStore.load over a stubbed GitLab board of 100 tasks sends exactly 1 GET /projects/<project> and 100 file GETs (main: about 100 lookups); a new load looks it up again; a failed or cancelled lookup is not kept; two projects on one client never share a branch; writes still ask fresh with unchanged method, path, body and conflict behaviour; existing GitLab tests pass unchanged.
- Done: 2026-12-22 · evidence: lead on merged main 11a7989: swift test 328/328 in 31 suites; GitLabBranchTests 7/7, aBoardOfAHundredTasksAsksForTheBranchOnce counts 1 default-branch lookup and 100 task reads for one load (lane: 100 with the old call in a scratch copy), aNewClientAsksAgain, aFailedLookupIsSharedButNotKept, eachProjectHasItsOwnBranch, aWriteAsksForTheBranchFresh (branch renamed between read and write; PUT path and body checked); existing GitLab tests unedited; diff read by the lead (GitLabClient.swift only); Mac and iOS builds succeed · commit 8745fb6 (merge 11a7989)
- Released: v0.10.0

### B-106 Check that saving a very large BACKLOG.md works or fails clearly  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage (B-105 worker note)
- Done when: for GitHub, Forgejo and GitLab the size limit of a file write is cited from official docs; a write above it is refused before sending with a plain message, or proven to work with a stub; kit test; both builds pass.
- Notes: writes send the whole file back; B-105 made reading files over 1 MB work, write limits were not checked.
- Sharpened: (1) limit per service cited with its official URL, or stated as not documented or server-configurable; (2) with a fixed documented limit, a write at the limit is sent and one byte over sends nothing (kit test); without one, a stubbed server refusal becomes a plain message; (3) the message exists in EN, NL and FR and the unsaved edit is kept.
- Done: 2026-12-22 · evidence: lead on merged main 9cd82dc: swift test 321/321 in 30 suites incl. WriteSizeTests (github.com write at 100 MiB sent, one byte over sends nothing; 413 and 422 too large on GitHub, Forgejo, GitLab become RepoError.tooLarge; 30 MB GitLab write sent); limits cited in code with URLs (github.com 100 MiB docs.github.com about-large-files; Forgejo none documented; GitLab 300 MB default, configurable, docs.gitlab.com instance_limits); message 'too large to save … your changes are still here' in EN/NL/FR in Localizable.xcstrings; AppModel.write's catch leaves the session and its edits untouched (read by the lead); Mac and iOS builds succeed · commit edcfb97 (merge 9cd82dc)
- Released: v0.10.0

### B-069 Stop the notifier tests leaving preference files on the Mac  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-036 live check)
- Done when (sharpened 2026-12-22 by the lane, accepted by the lead): The set of NeedsYouNotifierTests-*.plist names before and 60 s after a full swift test is identical; cleanup also runs when a test fails. The 192 existing files (exact UUID pattern) are listed, moved to a folder in the Trash, count 0 after.
- Done: 2026-12-22 · evidence: lead final sweep on main aceb75b after every branch had merged: 12 leftover NeedsYouNotifierTests-<UUID>.plist (written by branches without the fix) moved to ~/.Trash/NeedsYouNotifierTests-plists-20261222-final/, 0 left; swift test 313/313, then 0 such files 65 s later; earlier 252 files moved to ~/.Trash/NeedsYouNotifierTests-plists-20261222/ (list in session 261222-sunny-mountain data/needsyou-plists-list.txt); the four tests keep their suite in the temporary folder and remove it with defer, also on failure · commit 5490739
- Changelog: none, internal
- Released: v0.9.0

### B-089 Remove unused strings from the string catalogue  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-066 review)
- Done when: Localizable.xcstrings holds no key the app no longer uses (about 11 after B-066, minus Follow all and Unfollow all which B-088 uses again, plus "Follow all shown" and "Unfollow all shown", the old Send answer hint from B-080, and the old missing-scopes text from B-092), in one commit that only removes keys; EN, NL and FR spot-checked; both builds pass.
- Done: 2026-12-22 · evidence: xcodebuild -exportLocalizations on main c00b6ef marked 13 keys stale (old variants of the sidebar and setup hints, Follow all shown, Unfollow all shown, Only with backlog, Refresh, the old Send answer hint, the old missing-scopes text, two B-098 screen strings, the old Settings repos hint); each grepped absent from Tabletop/ and TabletopKit/Sources; the commit only removes them (214 deletions, 0 additions, 502 to 489 keys); a second export after the removal finds 0 stale and adds no key, and every remaining key has nl and fr; the kept key '%@ Pick the same repo on every device…' is still used; Mac and iOS builds pass; EN, NL and FR spot-checked on the iPhone simulator with -demo (session 261222-strong-sage data/b089/ios-en.png, ios-nl.png, ios-fr.png). The Mac Debug build opened no window in -demo during this check, so the Mac spot check was not done · commit 3bdd8e3
- Changelog: none, internal
- Released: v0.9.0

### B-100 Remove the false disclosure action from search results  `P3`
- Added: 2026-12-22 · source: usability and interoperability review
- Done when (sharpened 2026-12-22 by the lane, accepted by the lead): Search with matches in two sections: each group header shows name and matching count, no chevron, and no button or press action in the AX tree (Mac) or accessibility tree (iPhone); it reads as a heading. After clearing the search the sections are collapsed and open exactly as before, and a header toggles by click, touch and accessibility activation; Mac and iPhone evidence. swift test and both builds pass.
- Checked: 2026-12-22, BacklogList.header always draws a chevron button but its action returns immediately during search.
- Done: 2026-12-22 · evidence: lead re-ran on the merge: swift test 313/313, Mac and iOS builds pass, baseline warning only; lead read mac/final-3-search.ax: searching 'the' gives AXHeading 'Doing, 2', 'Ready, 1', 'Blocked, 1', 'Done, 3', 'Dropped, 1' with no actions (buttons with AXPress on main); iPhone header trait, no button (ios/p100final-b100.log); after clearing, sections return as they were and toggle by AXPress, accessibility activation and a synthetic mouse click; no real finger tap tried (no touch in the simulator here); evidence in session 261222-wild-waterfall data · commit c00b6ef
- Released: v0.9.0
- Checked by hand: 2026-12-22 18:29, Steff on v0.9.0 (iPhone: tap an item, tap a section title, swipe an item; Mac: drag an item to Blocked and Cancel), via orchestrator 261222-silver-dusk: "1a tried it, seems to work".

### B-074 Let VoiceOver open a backlog row on the Mac  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-063 review)
- Done when (sharpened 2026-12-22 by the lane, accepted by the lead): On the Mac every backlog row exposes AXPress, and performing it opens that item; its spoken text still has ID, title, priority and the stale, sprint and agent notes. Click, context menu and drag to move still work on the Mac; tap, swipe actions and VoiceOver activation still work on iPhone. Rows look the same in captures. swift test and both builds pass.
- Notes: rows use onTapGesture (BacklogView.swift:236) and expose no AXPress.
- Done: 2026-12-22 · evidence: lead re-ran on the merge as above; lead read mac-b074-pid.txt: on main every row is NO PRESSABLE, on the branch AXPress opens all 12 demo rows in six sections (locked B-005 included); spoken text keeps ID, title, priority and notes; click, context menu and drag (into Blocked, Done, Dropped, cancel changes nothing) still work with synthetic mouse events sent by a test copy, not a real cursor (mac-gestures.txt, mac-drops.txt); iPhone rows are one VoiceOver stop with swipe actions kept, no finger tap tried; rows 0 pixels different from main; evidence in session 261222-wild-waterfall data · commit c00b6ef
- Released: v0.9.0
- Checked by hand: 2026-12-22 18:29, Steff on v0.9.0 (iPhone: tap an item, tap a section title, swipe an item; Mac: drag an item to Blocked and Cancel), via orchestrator 261222-silver-dusk: "1a tried it, seems to work".

### B-099 Read upstream tasks without converting their IDs or status  `P2`
- Added: 2026-12-22 · source: usability and interoperability review
- Done when (sharpened 2026-12-22 by lane B, accepted by the lead): (1) An upstream-only fixture opens on Mac and iPhone as a read-only list and detail. ID, title and custom status equal the values upstream's CLI JSON gives. Expected values are derived from upstream's source and tests at 6225062, not from running its CLI (no install); the evidence says so per value. (2) Fixtures cover custom prefix, custom statuses, zero-padded and sub-task IDs, folded YAML titles (`title: >-`, 64 of them upstream), quoted titles, block and inline lists, and a malformed task file, which is shown as unreadable instead of dropped. (3) Acceptance criteria and Definition of Done are two separate lists with checked states; dependency IDs are shown as written; each task links to its original file on its service (spaces and subfolders in the path work). (4) Statuses are shown as written, in the config's order, never mapped to Doing/Ready/Open. (5) No edit, add, promotion, drag, sprint or autopilot control in the read-only board (accessibility tree on both platforms). Native boards keep all of theirs. (6) Zero write requests from opening list and detail (HTTP-level stub), and a local git fixture has the same HEAD, tree and clean status afterwards. (7) A large board stays usable: task files are read only when the board is opened, a few at a time, and when not all are shown the screen says how many are. (8) Both builds and `swift test` pass.
- Checked: 2026-12-22, Review of upstream BACK-1106 and config.yml at 6225062: custom prefixes/statuses, separate acceptance criteria and Definition of Done; native B-IDs and Ready have different semantics. Follows the format detection item.
- Done: 2026-12-22 · evidence: lead re-ran on the merge: swift test 313/313 (UpstreamTaskTests, UpstreamTaskStoreTests: expected ID, title and custom status derived from upstream source at 6225062, custom prefix and statuses, zero-padded and sub-task IDs, folded and quoted titles, both list forms, malformed files listed as unreadable, HTTP stub sees only GET for GitHub, Forgejo and GitLab, local git fixture unchanged, 100 at a time with Show more and at most 6 requests at once), Mac and iOS builds pass, baseline warning only; lead saw mac-detail-en.png (read-only detail: status as written, dependencies as written, acceptance criteria with checked states, Close only) and iphone-list-nl.png (statuses in config order, read-only note, link to GitHub, no edit controls); worker parsed all 293 real upstream task files; French translated, not captured; not tried against a live board; captures in session 261222-high-lynx data/captures/b-099 · commit 861ce37
- Released: v0.9.0

### B-078 Keep -demo runs away from the real Keychain  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-072 review)
- Done when (sharpened 2026-12-22 by the lane, accepted by the lead): Login Keychain, attributes only: item count for service be.csworkx.tabletop and each item's modification date are the same before and after -demo, -demoStart and -demoSample runs in which a token is saved and removed and a connection added and removed. A temporary log of the service name on every Keychain call in those runs shows only the demo service. -demoSetup alone (not in isDemoRun) is closed the same way. Normal and Release runs keep service be.csworkx.tabletop.
- Notes: from code reading, not tried. B-066 (merged 2026-12-22) gives -demo, -demoStart and -demoSample runs their own Keychain service (Tabletop/Keychain.swift), so what is left is the proof by item count and any other route. B-065 review confirms it on the Mac: in -demo, Remove token, Save token and Remove connection in Settings reach the real Keychain.
- Done: 2026-12-22 · evidence: lead re-ran on the merge: swift test 286/286, Mac and iOS builds pass, baseline warning only; lead diffed session 261222-apt-thunder data/before.txt and after.txt (3 real Keychain items for be.csworkx.tabletop, creation and modification dates identical across -demo, -demoStart and -demoSample runs that saved and removed a token and added and removed a connection), counted the logged Keychain calls in mac/*.log (18, all be.csworkx.tabletop.demo), and read the login Keychain now: 3 real items, 0 demo items; -demoSetup was the route left (sim/before-setup-paste.log wrote the real service) and now counts as a demo run (one line in AppModel.isDemoRun; sim/after-setup-paste.log demo only); a normal Debug run still reads be.csworkx.tabletop, the Release binary holds no demo service name. Runs used a throwaway copy with logging and stubbed token checks · commit 8abb5af
- Changelog: none, internal (Debug-only demo runs)
- Released: v0.9.0

### B-077 Label the autopilot fields on iPhone  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-061 review)
- Done when (sharpened 2026-12-22 by the lane, accepted by the lead): On iPhone every filled text field of the autopilot panel shows a visible label (Runner, At, Hours, each check Command, Deploy, Live version, Deploy check, Rollback, Model, Reason, Paused at, Paused by); captures before and after, EN and NL, one at a large text size. Values stay editable and readable, a long command not cut to a few characters. VoiceOver reads each label once (accessibility tree dump). The Mac panel is pixel-identical before and after.
- Notes: from source only (AutopilotView.swift uses bare TextFields); not yet seen on screen.
- Done: 2026-12-22 · evidence: lead re-ran on the merge: swift test 286/286, Mac and iOS builds pass, baseline warning only; lead saw ios/m-after-nl.png (every filled field of the autopilot panel shows its label: Runner, Uren, Commando, Deploy, Liveversie, Deploycheck, Rollback, Model, Reden, Gepauzeerd op, Gepauzeerd door); before/after EN and the largest text size (m-after-xl.png) per the lane; VoiceOver reads one label per field (after-ap-en.log); Mac panel BMP-identical before and after at three scroll positions; long commands keep the full row and are cut after about 24 characters as before; captures in session 261222-sharp-sage data · commit 1548bc4
- Released: v0.9.0

### B-083 Drop the stray space before the Sync text in Mac Settings  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-065 review)
- Done when (sharpened 2026-12-22 by the lane, accepted by the lead): Mac: the Sync explanation starts without a leading space in EN, NL and FR when there is no status yet; captures before and after and the string read through AX. With a status, exactly one space between status and explanation. The iPhone Settings footer gets the same fix.
- Notes: seen by the B-065 worker, not yet by the lead.
- Done: 2026-12-22 · evidence: lead re-ran on the merge as above; lead saw mac/m-settings.png: EN, NL, FR rows, before has a leading space, after has none, with a status one space between the sentences; iPhone footer fixed the same way (ios/m-settings.png); captures in session 261222-sharp-sage data · commit 1548bc4
- Released: v0.9.0

### B-096 Keep draft edits when starting a status action  `P2`
- Added: 2026-12-22 · source: usability and interoperability review
- Done when (sharpened 2026-12-22 by the lane, accepted by the lead): Mac and iPhone, from the item sheet, for Block, Done and Drop each: change title and Notes, choose the action, complete the prompt; the item then has the new title, Notes and section, read from the backlog and shown in a capture. Cancel in the prompt returns to the item sheet with every typed field intact; saved item and its edits unchanged. A refused transition (e.g. emptied title) shows the reason on top of the open sheets, draft and prompt text stay, zero edits added; same for a refused Move to from the item sheet. Same from Waiting on me; Mac context menu, iPhone swipe and drag work as before. Kit tests for draft plus transition (all applied; refused leaves the document equal); swift test and both builds pass.
- Checked: 2026-12-22, ItemDetailView dismisses on a prompt change; Block, Done and Drop set the prompt without applying ItemEdit. Source finding, not a live reproduction.
- Done: 2026-12-22 · evidence: lead re-ran on the merge: swift test 286/286 (ItemTransitionTests: draft plus transition applied together, refusals leave the document equal), Mac and iOS builds pass, baseline warning only, after the lead resolved a merge conflict with B-068 (keepsBoard in WaitingView and AutopilotOverviewView now follows the open item only, since the prompt now opens inside the item sheet); lead read mac/work-c1-done-closed.state (B-006 has the new title, new Notes and is in Done) and saw mac/work-c3-block-alert-1.png ('A title cannot be empty.' on top of the prompt and the sheet, draft kept); Cancel returns intact (work-c2-*); Waiting on me, context menu and iPhone swipe through accessibility actions per the worker; a real mouse or finger drag was not done (list move handler unchanged); captures and read-back files in session 261222-young-creek data · commit efe5a61
- Released: v0.9.0
- Checked by hand: 2026-12-22 18:29, Steff on v0.9.0 (iPhone: tap an item, tap a section title, swipe an item; Mac: drag an item to Blocked and Cancel), via orchestrator 261222-silver-dusk: "1a tried it, seems to work".

### B-073 Show the question beside its answer  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-063 review)
- Done when (sharpened 2026-12-22 by the lane, accepted by the lead): An answered item outside Blocked (Ready, Doing, Done) shows its Waiting on question directly above its Answer, once each, not also under Record; Mac and iPhone captures, EN and NL. A Blocked item still shows the editable question; an item with no Answer looks as before. An item answered twice shows its current question with the newest answer; older answers stay readable. swift test and both builds pass.
- Notes: ItemViews.swift:81 hides Waiting on once the item is Ready.
- Done: 2026-12-22 · evidence: lead re-ran on the merge as above (AnsweredQuestionTests); worker captures work-c6-* (Ready, Doing, Done, EN and NL, both platforms: question directly above the answer, once), work-c7-* (Blocked and no-answer as before), work-c8-* (answered twice: newest answer with the question, older under Record) in session 261222-young-creek data · commit efe5a61
- Released: v0.9.0

### B-068 Refuse a BACKLOG.md with no recognisable structure instead of writing to it  `P2`
- Added: 2026-12-22 · source: live sitting 2026-12-22 (sprint 261222-apt-amber, B-054)
- Done when (sharpened 2026-12-22 by lane B, accepted by the lead): (1) Kit: a file with no frontmatter and no section titled as one of the six is unreadable. Tests: the whole file as one JSON string with literal \n (the 546ea72 case), plain prose, foreign `##` sections only. Still readable: an empty or blank file, frontmatter only, one known section without frontmatter, every existing fixture. (2) The app shows it as unreadable with a plain message (EN, NL, FR), on Mac and iPhone, with "Try again", a link to the file on its service, and one explicit choice to keep the text and add Tabletop's sections, which asks for confirmation. Until that confirmation: zero write requests, shown with a request-counting stub. (3) The same rule holds after loading: when a refresh or a save conflict meets an unreadable remote file, nothing is merged or written, unsaved edits stay, and the user is told. (4) Kit: a new item's ID never equals an ID that appears anywhere in the file (preamble, notes, unknown sections, headings of foreign shape). The next free number is taken; a high number merely mentioned does not make the numbering jump. IDs given while merging follow the same rule. (5) An accepted "keep the text" write keeps every original line. (6) Both builds and `swift test` pass. The confirmation names in plain words what will be written.
- Notes: 2026-12-22 a malformed web edit (whole file saved as a JSON string with literal \n) was read as an empty backlog; Tabletop kept the text as preamble and wrote a second "B-001" with new frontmatter on top (Codeberg tabletop-test commit 546ea72).
- Done: 2026-12-22 · evidence: lead re-ran on the merge plus a one-line lead fix giving .unreadable its reason in Waiting on me: swift test 276/276 (UnreadableBacklogTests: JSON-string, prose and foreign-section files unreadable, blank/frontmatter-only/one-section and all fixtures readable, mentioned IDs never reused, keep-the-text write keeps every line), Mac and iOS builds pass, baseline warning only; lead saw mac-confirm-en.png (confirmation names the header and six sections added, all text stays) and mac-refresh-7-message-en.png (refresh finding the file unreadable keeps the edits, nothing written); 0 writes before the confirmation counted by the demo service, not over HTTP; captures in session 261222-high-lynx data/captures/b-068 · commit e0a5387
- Released: v0.9.0

### B-098 Recognise an existing Backlog.md task directory before offering Create  `P2`
- Added: 2026-12-22 · source: usability and interoperability review
- Done when (sharpened 2026-12-22 by lane B, accepted by the lead): (1) Kit fixtures through a stubbed service: native only; upstream only in backlog/, in .backlog/, and in a custom directory named by backlog.config.yml; both; neither; inconclusive (error, rate limit, truncated listing). Each gives the expected result. (2) Detection is by config (config.yml, config.yaml, backlog.config.yml) or by structure (a tasks/ folder holding task files), in upstream's own resolution order. A folder that is merely called backlog/ counts as neither. (3) Only "neither" gets the "No backlog yet" screen, tag, hide option and Create. Upstream only: a screen that names the format and folder, with a link and without Create. Both: the native board, plus a choice to look at the other. (4) Inconclusive offers "Try again" and never Create. A readable native board still opens when the check for the other format fails. (5) Detecting, browsing and choosing send zero writes: a stub at HTTP level records every request for GitHub, Forgejo and GitLab, and all are GET. (6) Cost: at most one extra request per repo without other files to check, so following 130 repos stays under the rate limits. (7) Screens on Mac and iPhone, EN and NL: unreadable, upstream only, both, inconclusive, neither. Both builds and `swift test` pass. Load result seam (lane B): BacklogState keeps its cases and gains .unreadable(UnreadableBacklog) and .upstream(UpstreamBoard); RepositoryProvider gains read-only listDirectory(_:path:).
- Checked: 2026-12-22, BacklogView treats a missing root BACKLOG.md as “No backlog yet”; upstream README and its backlog/config.yml at MrLesk/Backlog.md@6225062 describe a different store. Distinct from B-068 (malformed root file).
- Done: 2026-12-22 · evidence: lead re-ran on the merge: swift test 276/276 (BacklogFormatTests: native only, upstream in backlog/, .backlog/ and a configured folder, both, neither, inconclusive, through GitHub, Forgejo and GitLab HTTP stubs, every request GET; at most one extra request for a repo with nothing to look into), Mac and iOS builds pass; Create, the No backlog yet tag and the hide filter follow .missing only; lead saw iphone-upstream-nl.png (names the format and folder, link, no Create); five screens per platform EN and NL in session 261222-high-lynx data/captures/b-068; listDirectory not tried against a live service · commit e0a5387
- Released: v0.9.0

### B-102 Keep an unsaved follow through a refresh  `P2`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane C (B-090 review, conflict-follow-then-refresh.log)
- Done when: after a failed save of the followed list (conflict or offline), a follow and an unfollow both survive a refresh and a relaunch and go out with the next save; Settings does not say "In sync" while something is unsaved; another device's changes still come in; stub tests; both builds pass.
- Notes: today the next refresh (app to the front after 20 s) replaces the local list with the remote one and says "In sync"; pre-existing for offline saves.
- Done: 2026-12-22 · evidence: lead re-ran on the merge: swift test 249/249 (SettingsWriteTests: unsaved follow and unfollow survive a refresh, go out with the next save with the other device's change, nothing unsaved takes theirs over incl. removals), Mac and iOS builds pass, baseline warning only; lead read the kit diff and the status lines in after-offline.log ('Changes to your followed repos are not saved to stub/shared yet.' in EN NL FR); reproduced before on aec16a8 (before-conflict.log, before-offline.log); survives relaunch (new pids in the after logs); logs in session 261222-wild-elk data/logs. Behaviour: a never-synced local list is now added to the chosen settings repo's list instead of replaced by it · commit ed21324
- Released: v0.9.0
- Decision: Steff, 2026-12-22 18:29, via orchestrator 261222-silver-dusk: "2. a". A device whose followed list was never synced adds its list to the chosen settings repo's list instead of replacing it, so nothing disappears silently, even though a repo another device unfollowed can come back.

### B-105 Never open a BACKLOG.md over 1 MB as an empty backlog  `P1`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane B (B-098 review); confirmed by the lead in GitHubClient.readFile, an empty `content` decodes to an empty text
- Done when: a GitHub contents answer without content for a file that has a size (encoding "none", files over 1 MB) gives the real text (through the raw media type or the blob API) or a clear error, never a blank backlog, and sends no write; kit test with such an answer; Forgejo and GitLab checked for the same case, each with a test or a cited API reference; swift test and both builds pass.
- Notes: from reading the code and GitHub's documented 1 MB limit; not reproduced; there before this sprint.
- Done: 2026-12-22 · evidence: lead re-ran on the merge: swift test 243/243 (LargeFileTests: GitHub encoding none with size reads the blob with the raw media type, 500/404/empty/short follow-up give an error, only GETs, size 0 reads empty; Forgejo had the same fault above its 10 MiB blob limit, fixed and tested; GitLab has no cut-off, guard and tests), Mac and iOS builds pass, baseline warning only; lead read the GitHubClient diff; stubs only, no live server; sources docs.github.com/en/rest/repos/contents and /git/blobs, Forgejo services/repository/files/content.go, GitLab doc/api/repository_files.md · commit 5cbaca4
- Released: v0.9.0

### B-097 Distinguish an incomplete inbox from nothing waiting  `P2`
- Added: 2026-12-22 · source: usability and interoperability review
- Done when (sharpened 2026-12-22 by the lane, accepted by the lead): One loaded and one failed repo: Waiting on me shows the known questions plus the failed repo's name, the reason and Try again; with zero known questions the same warning and never "Nothing waiting on you". While any repo is loading or not started and none waiting so far, no all-clear in text or VoiceOver; with known questions the list says it is still loading. A successful Try again updates the list and sidebar count and clears the warning; a failed one keeps it; many failures give one Try again for all (existing limit of six loads at a time). The all-clear shows only when every followed repo is checked (a missing BACKLOG.md counts as checked). State logic in TabletopKit with tests; Mac and iPhone captures; NL and FR strings; swift test and both builds pass.
- Checked: 2026-12-22, WaitingView gathers loaded sessions only, counts loading only for the empty view, and gives failed or not-yet-loaded repos no indication.
- Done: 2026-12-22 · evidence: lead re-ran on the merge: swift test 235/235 (WaitingStatusTests 7, SharedLimitTests 1), Mac and iOS builds pass with the baseline warning; lead saw ios/probe-c1-noquestions-failed.png ("Could not check 1 repo", reason, Try again, no all-clear) and mac/probe-c1-questions-failed-nl.png (warning above the known questions, NL); worker evidence for loading state, retry count 1 to 2, 127 failures with one Try again and at most 6 loads, Mac byte-identical when all loaded; failures simulated with Debug -demoFail; captures in session 261222-ruby-delta data · commit 744ffad
- Released: v0.9.0

### B-090 Stop retrying the followed-list write without end  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-066 review)
- Done when (sharpened 2026-12-22 by the lane, accepted by the lead): The conflict loop lives in TabletopKit. With a stub that always conflicts on write it stops after exactly 3 writes (test). With a stub whose re-read fails after a conflict it stops at once (1 write) and returns the read's reason (test); a file that no longer parses is never written over (test). One conflict then success still merges follows and unfollows from both sides and keeps the file's other keys such as autopilot (test). Settings says it stopped, EN NL FR, Mac and iPhone; capture EN and NL. The follow made on this device stays in the local list when the write gives up. All: both Debug builds pass with no warning above the baseline, swift test passes, xcstrings diff additions only.
- Notes: from code reading (AppModel.writeFollowed), already on main before B-066.
- Done: 2026-12-22 · evidence: SettingsWriteTests (lead re-ran swift test on the merge: 227/227): always-conflicting stub stops after 3 writes, failed re-read 1 write with its reason, unparseable file never written over, one conflict then success merges both sides and keeps other keys; app request log 3 PUTs (conflict-follow-en.log); status line 'Saving your list has stopped' seen by the lead in conflict-follow-nl.png (iPhone; the Mac shows the same settingsStatus text, built not captured); follow kept locally until the next refresh (see B-102); Mac and iOS builds pass, 1 baseline warning; captures in session 261222-coral-cove data/caps · commit fa79e2a
- Released: v0.9.0

### B-076 Load followed backlogs at launch without a settings repo  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-060 review)
- Done when (sharpened 2026-12-22 by the lane, accepted by the lead): Reproduced first on f54d6cf with a stubbed GitHub (token, no settings repo, two followed repos): sidebar shows "…" (capture); if not reproduced, evidence and no code change. On the fix the counts show without a click or app switch (capture). The stub's request log shows each backlog fetched once at launch, also with a settings repo. A settings repo that cannot be read at launch still loads the locally known list.
- Notes: found by reading the code (loadSharedSettings returns early), not reproduced.
- Done: 2026-12-22 · evidence: reproduced on f54d6cf (before-none.png, lead saw '…' on both repos), fixed in after-none.png (counts, no click); after-none.log and after-readable.log each fetch both BACKLOG.md once; settings repo 500 still loads the known list (after-http500.log); captures in session 261222-coral-cove data/caps · commit fa79e2a
- Released: v0.9.0

### B-101 Stop retrying the pause-everywhere write without end  `P3`
- Added: 2026-12-22 · source: sprint 261222-strong-sage, lane C (code reading of AppModel.setGlobalPause)
- Done when: when the settings file keeps conflicting, Pause everywhere stops writing after 3 tries and says so in the app; a stub test that always conflicts; uses the same loop helper as B-090; both builds pass.
- Done: 2026-12-22 · evidence: SettingsWriteTests: 3 writes then stop; failed re-read or unparseable 1 write; conflict then success keeps newer repos and keys; app log 3 PUTs (conflict-pause-en.log); alert in conflict-pause-nl.png; captures in session 261222-coral-cove data/caps · commit fa79e2a
- Released: v0.9.0

### B-070 Compare Tabletop with Backlog.md (MrLesk)  `P3`
- Added: 2026-12-22 · source: Steff, via orchestrator 261221-noble-ember
- Done when (sharpened 2026-12-22 by lane B, accepted by the lead): (1) docs/backlog-md-comparison.md compares file layout, IDs, statuses, agent use and licence, each upstream claim with a file reference at 6225062 and each Tabletop claim with a file reference in this repo or the backlog skill. (2) It lists what to learn and what to avoid, each with a reason. (3) It answers yes or no, with the concrete case, whether the shared file name can confuse (a) people, (b) tools: a case-insensitive file system, upstream's own detection, an agent told to "use Backlog.md". (4) It has a section "Facts for detection and reading" that B-098/B-099 can build from: directory resolution order, config keys, task file naming, ID and status rules, checklist syntax, CLI JSON fields. (5) It keeps upstream CLI/JSON apart from our agent skills, and MIT upstream from the CC BY-SA public skill text. (6) `git diff --stat main` shows only files under docs/.
- Checked: 2026-12-22, compared tabletop@7a66ea1, backlog-sprint-skills@801b116 and MrLesk/Backlog.md@6225062. Keep the docs deliverable open. Recommend native read-only viewing first, no implicit conversion or second writable board; distinguish upstream CLI/JSON from our agent skills and MIT upstream from CC BY-SA public skill text.
- Done: 2026-12-22 · evidence: docs/backlog-md-comparison.md (300 lines, only file in the diff) covers layout, IDs, statuses, agent use, licence, learn/avoid with reasons, the shared-name answer (people yes; tools yes in named cases) and the detection facts; lead re-checked 3 upstream references against MrLesk/Backlog.md@6225062 (src/cli.ts:1288, :2447, src/constants/index.ts:3), all match · commit f20df7b
- Changelog: none, internal
- Released: v0.9.0

### B-088 Give Follow all and Unfollow all a place in Add repos  `P2`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-066 review)
- Done when: Add repos has Follow all and Unfollow all per service; Follow all asks first when it would follow more than a few repos (for example "Follow all 98 GitHub repos?"), Unfollow all always asks first (it would empty a curated list), and both write the followed list once; captures on Mac and iPhone (simulator), EN, NL, FR; both builds pass.
- Notes: they went away with the Settings repo list in B-066. Ask Steff first.
- Answer: Steff, 2026-12-22 15:50 (via orchestrator 261221-noble-ember): "1. a", bring back both, per service, in Add repos; confirm before Follow all when it would follow many, because her list is curated.
- Sprint: 261222-apt-amber · worker: 261222-apt-gecko · attempt: 1 · model: claude-opus-5-6 · branch b-088
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: 460e8e5: each service header in Add repos has Follow all and Unfollow all (hidden when they would do nothing, and during a search); Follow all asks above 5 repos not yet followed ("Follow all 8 GitHub repos?"), Unfollow all always asks ("Unfollow all 12 GitHub repos?", singular for one) with "This only changes your list in Tabletop. Nothing is deleted."; both call AppModel.setFollowed once (one write, by code reading); the alert sits on the sheet, in front of it on the Mac; EN, NL, FR on Mac and iPhone simulator (worker session 261222-apt-gecko data/mac/, data/ios/). 3 new RepoFilter tests. Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 218 pass.
- Changelog: Added
- Released: v0.8.3

### B-094 Show progress while connecting a service  `P2`
- Added: 2026-12-22 · source: Steff, live sitting 2026-12-22 15:10 (B-053)
- Done when: after Connect in Add a connection, the sheet shows at once that it is working (a spinner and "Connecting to GitLab…" or the service's name on or beside the button), Connect cannot be pressed twice, Cancel stays available, and the sheet ends in either Add repos or a clear error; Mac and iPhone, EN, NL, FR; captures of the in-between state (a Debug delay hook is fine); both builds pass.
- Notes: Steff, 15:10: "The issue is that when I clicked the 'connect' button, there was zero visual feedback." It did connect to GitLab after her paste in 0.8.1; her screenshot showed Connect looking grey, maybe the inactive-sheet look or the in-flight state. A real-paste check of B-064 is still worth doing.
- Sprint: 261222-apt-amber · worker: 261222-long-pearl · attempt: 1 · model: claude-opus-5-6 · branch b-094
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: 0ef87fd: after Connect a spinner and "Connecting to <service>…" show at once (Mac in the button bar, iPhone under Token, Connect becomes a spinner); Connect is disabled and a second press starts no second check; Cancel stays and also stops the check, so a cancelled token is not kept; ends in Add repos or an error; EN, NL, FR (mac/tile-a.png, tile-b.png, ios/tile1.png, ios/tile-end.png, logs). Service answers faked by a hook in a copy only. B-064 re-verified with a real paste on the Mac: dummy on the pasteboard, Cmd+V into the focused Token field, Connect enabled at once with 40 dots (also on 38d3d30). Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 215 pass. Evidence in worker session 261222-long-pearl data/.
- Changelog: Added
- Released: v0.8.2

### B-093 Show refusals on top of the Add item, Block, Done and Drop sheets  `P2`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-084 review)
- Done when: a refused action in the Add item, Block, Done and Drop sheets shows its message on top of that sheet on the Mac and keeps the sheet open on iPhone, as B-084 does for the item sheet; checked with a temporary hook; both builds pass.
- Notes: from code reading by the B-084 worker, not tried. Rare, since empty fields already disable their buttons.
- Sprint: 261222-apt-amber · worker: 261222-long-pearl · attempt: 1 · model: claude-opus-5-6 · branch b-094
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: fa771da: Add item, Block, Done and Drop show a refusal on top of their sheet on the Mac and stay open with the text on iPhone (mac/tile-refuse-before/after.png, ios/tile-refuse-before/after.png, refusal from a hook in a copy); the item sheet uses the same shared alert code. Not tried: tapping OK on iPhone. Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 215 pass. Evidence in worker session 261222-long-pearl data/.
- Changelog: Fixed
- Released: v0.8.2

### B-095 Keep the iPhone token field on one line  `P3`
- Added: 2026-12-22 · source: Steff, live sitting 2026-12-22 15:26 (B-054 on iPhone)
- Done when: on iPhone, a long pasted token in Add a connection (and the GitHub token fields) stays on one line beside its label (truncated or scrolling), label and field aligned; capture with a 40-character dummy token before and after; both builds pass.
- Notes: Steff's photo (lead session 261222-apt-amber data/iphone-token-wrap.png): the dots run past the row and wrap onto a second line under "Token". Dots only, the token is not readable.
- Sprint: 261222-apt-amber · worker: 261222-long-pearl · attempt: 1 · model: claude-opus-5-6 · branch b-094
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: 89b199d: a 40-character dummy token and a long address stay on one line beside their label in Add a connection on iPhone (ios/tile-token.png images 1 to 3); the GitHub token fields were already one line and are unchanged; VoiceOver labels unchanged. Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 215 pass. Evidence in worker session 261222-long-pearl data/.
- Changelog: Fixed
- Released: v0.8.2

### B-053 Connect GitLab.com and self-managed GitLab  `P2`
- Added: 2026-12-21 · source: Steff (session 261221-ready-beaver)
- Done when: a user can connect GitLab.com and a supported self-managed HTTPS instance, list accessible projects including nested groups, follow a repo, and create, open and save BACKLOG.md on its default branch from Mac and iPhone/iPad; tests against fixtures and disposable repos cover pagination, missing file, denied writes and a remote change that must not be overwritten.
- Checked: 2026-12-21, waits on B-052; API reference: https://docs.gitlab.com/api/repository_files/.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane B): adapter in TabletopKit in parallel, UI only after B-054 is on main. `GitLabClient` (provider `gitlab`, /api/v4 with optional subpath, Bearer via CredentialGuard, /projects?membership=true to the last page, nested groups -> RepoRef.namespace round-trip, URL-encoded project path; read on default_branch, POST create, PUT update with last_commit_id, changed-file answer -> conflict); GitLabTests with a named test each for pagination 3+ pages, nested groups, missing file, denied write 403, stale write -> conflict with no second write, credential never sent to another host incl. redirects, self-managed subpath, http refused, untrusted certificate -> readable error; lowest supported self-managed version and scope `api` in Settings help with doc link; GitLab kind in the add-connection flow (gitlab.com default or self-managed HTTPS), screenshots Mac and iPhone, NL/FR strings; tests and builds pass, warning count 1; live: create, open, save on gitlab.com from Mac and iPhone/iPad (self-managed live check not possible on this Mac: no container runtime, stays on fixtures).
- Started: 2026-12-21
- Notes: GitLab's write response carries no commit id, so the adapter reads the revision back after a write; prove with a test that a foreign write in between still conflicts on the next save, or document the window as accepted (lane B finding, 2026-12-21).
- Review: 2026-12-21 · merged as 62794e0 after lead review (`swift test` 176/176 in 10 consecutive runs incl. the fixed Forgejo stub race, Mac and iOS builds warning count 1, no trust bypass in code, GitLabTests 13 incl. the read-back race from the earlier note; lane B reviewed the screenshots); still open: the live gitlab.com check, which needs Steff's test project and token. Self-managed GitLab stays on fixtures (no container runtime on this Mac).
- Released: v0.5.0 (code; live check still open)
- Waiting on: Steff, a live check on a throwaway gitlab.com project from the Mac and her iPhone (connect, follow, create, save, and one conflict after a web edit). The code is merged and released in v0.5.0; only this live check is still to do.
- Checked: 2026-12-21, Steff chose to leave the live check open (no live sitting this sprint).
- Next: the live check is planned for the next sprint, 22 Dec 2026 (Steff, 2026-12-21 22:25). Her test tokens expire around 28 Dec.
- Next: 2026-12-22 this afternoon, after B-064 (paste fix) lands; Steff enters the token, the lead does the rest.
- Answer: Steff, 2026-12-22 11:56 (via orchestrator 261221-noble-ember): live sitting at 14:30, heads-up at 14:15, newest build on the Mac and iPhone just before. Keep Codeberg with the stricter terms note as merged (B-081). Use the Codeberg test repo CoachSteff/tabletop-test this afternoon and keep it.

- Checked: 2026-12-22 15:20, Mac live check PASSED on 0.8.1 with gitlab.com and the private test project csworkx-group/tabletop: Steff pasted the token and pressed Connect (accepted, no 401); the lead followed the project, created BACKLOG.md (e9618c4f), added B-001 (2d060b45); conflict test: Add item opened and typed, then B-001 renamed on gitlab.com (b0c0bc77), then Add: the app saved 96a7ce2c with the web rename kept (next_id 3, B-001 renamed, B-002 added). iPhone check next.
- Done: 2026-12-22 · evidence: live on 0.8.1 with gitlab.com and the private test project csworkx-group/tabletop. Mac: connect (Steff's paste), follow, create BACKLOG.md e9618c4f, add B-001 2d060b45, conflict after a web rename b0c0bc77 saved as 96a7ce2c with the rename kept. iPhone: Steff connected, followed and added "From the iPhone", commit dc361d41 "backlog: add B-003" (next_id 4). Self-managed GitLab, pagination, nested groups, missing file and denied writes are covered by GitLabTests (merged 62794e0); no self-managed instance was tried live.
- Follow-ups: B-094, B-095.

### B-054 Connect Codeberg repositories  `P2`
- Added: 2026-12-21 · source: Steff (session 261221-ready-beaver)
- Done when: a user can connect to Codeberg with scoped credentials, list accessible repos, follow one and create, open and save BACKLOG.md on its default branch from Mac and iPhone/iPad; fixtures and a disposable Codeberg repo verify missing file, denied writes and stale-revision conflict behaviour.
- Checked: 2026-12-21, waits on B-052; Codeberg docs: https://docs.codeberg.org/.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane B): owns the shared seam (Settings "Add a connection" flow, provider registry in AppModel). `ForgejoClient` (provider `forgejo`, Codeberg = forgejo:codeberg.org, API /api/v1, token only via CredentialGuard, blob sha as revision); ForgejoTests with a named test each for 3+ page pagination, missing file, denied write 403, stale revision -> conflict with no second write, credential never sent to another host incl. redirects, non-https or hostless URL refused, untrusted certificate -> readable error; `grep -rn "serverTrust\|didReceive challenge" TabletopKit Tabletop` empty; error texts name the host, github.com texts unchanged (test); token stored under `token:forgejo:codeberg.org`, github-token untouched, removing a connection removes only its credential (test); followed Codeberg repo stored as `forgejo:codeberg.org/<owner>/<name>` in followed and otherRepos (test); GitHub-only `-demo` screens match main apart from the new Settings section; minimum scopes read:user, write:repository named with doc link; screenshots Mac and iPhone (empty, filled, bad URL; EN plus one NL), NL/FR strings; builds with warning count 1; live: create, open, save and a stale-revision conflict on a disposable Codeberg repo from Mac and iPhone/iPad.
- Started: 2026-12-21
- Review: 2026-12-21 · merged as c81608a after lead review (`swift test` 150/150 incl. 12 ForgejoTests, Mac and iOS builds warning count 1, no-bypass grep empty, add-connection screenshots Mac and iPhone checked, live harness against local Forgejo 17.0.4 passed 11/11); still open: the live Codeberg check (criterion 9), which needs Steff's test repo and token.
- Released: v0.5.0 (code; live check still open)
- Waiting on: Steff, a live check on a throwaway Codeberg repo from the Mac and her iPhone (connect, follow, create, save, and one conflict after a web edit). The code is merged and released in v0.5.0; only this live check is still to do.
- Checked: 2026-12-21, Steff chose to leave the live check open (no live sitting this sprint).
- Live: 2026-12-22 Mac passed (sprint 261222-apt-amber, Debug build of main): connected with a scoped token (after B-064's paste workaround), followed CoachSteff/tabletop-test, Create backlog (8eec571), add item (2bd787e), then a stale-revision save: the app held the old file while B-001 was renamed on the web (a04ef2e), pressed Add, and its save landed on top as 2417cd3 with the web rename kept (raw file checked). iPhone still to do.
- Notes: Codeberg's Terms of Use (blog 23 July 2026, https://blog.codeberg.org/protecting-our-floss-commons-from-llms.html) say projects "created by LLM agents in autonomous ways" may no longer be welcome; human-run repos are fine. Question to Steff on a connect-time note.
- Next: the live check is planned for the next sprint, 22 Dec 2026 (Steff, 2026-12-21 22:25). Her test tokens expire around 28 Dec.
- Answer: 2026-12-22 Steff (10:09): keep Codeberg and show a short note with a link to its terms when connecting (B-081). Remaining live checks (GitLab Mac, both on iPhone) this afternoon, after B-064 lands.
- Answer: Steff, 2026-12-22 11:56 (via orchestrator 261221-noble-ember): live sitting at 14:30, heads-up at 14:15, newest build on the Mac and iPhone just before. Keep Codeberg with the stricter terms note as merged (B-081). Use the Codeberg test repo CoachSteff/tabletop-test this afternoon and keep it.

- Checked: 2026-12-22 15:22, iPhone live check PASSED on 0.8.1: Steff connected Codeberg, opened CoachSteff/tabletop-test and added "From the iPhone"; Codeberg shows dcbdce0a65 "backlog: add B-004" (next_id 5). The terms note (B-081) shows on iPhone. Found: no feedback while connecting (B-094), token dots wrap onto a second line (B-095).
- Done: 2026-12-22 · evidence: live on the Mac (this morning: connect, follow, create 8eec571, add 2bd787e, conflict after web rename a04ef2e saved as 2417cd3 with the rename kept) and on iPhone 0.8.1 (Steff connected Codeberg, added "From the iPhone": dcbdce0a65 "backlog: add B-004", next_id 5). The test repo CoachSteff/tabletop-test stays (Steff, 11:56).
- Follow-ups: B-081, B-094, B-095.

### B-084 Show why an edit was refused while the item sheet is open on the Mac  `P2`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-079 review)
- Done when: on the Mac, Send answer or Apply refused by a rule (for example an empty title) shows its message on top of the open item sheet, not hidden behind it; same checked on iPhone; capture before and after; both builds pass.
- Notes: seen by the B-079 worker (session 261222-first-heron data/mac-refused-2.png): the sheet stays open, nothing is saved, no message. Likely the alert sits on ContentView (Tabletop/ContentView.swift:91), behind the sheet.
- Sprint: 261222-apt-amber · worker: 261222-copper-jade · attempt: 1 · model: claude-opus-5-6 · branch b-084
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: f6a9b23: the item sheet shows its own refusal alert (ItemViews.swift). Mac: Apply and Send answer with an empty title now show the message on top of the sheet, which stays open with the typed answer (mac/before-*-0.png vs mac/after-*-0.png). iPhone was worse before (the refusal closed the sheet and lost the edits) and now keeps it open under the message (ios/before-refused-*.png, ios/after-refused-*.png). Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 215 pass. Evidence in session 261222-copper-jade data/.
- Changelog: Fixed
- Follow-ups: B-093.
- Released: v0.8.1

### B-087 Stop iPhone offering to save a service token as a password  `P2`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-075 review)
- Done when: after Connect in Add a connection on iPhone, no "Save Password?" prompt appears, so a token never lands in Passwords; the same for the GitHub token in Settings and setup; capture before and after; both builds pass.
- Notes: seen by the B-075 worker over the new Add repos list (session 261222-true-cherry data/ios/settings-connect-en.png).
- Sprint: 261222-apt-amber · worker: 261222-copper-jade · attempt: 1 · model: claude-opus-5-6 · branch b-084
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: 427b199: token fields on iOS use textContentType .oneTimeCode; the Save Password? prompt after Connect is gone (ios/before-connect.png vs ios/after-connect.png). For the GitHub token in Settings and setup the prompt could not be produced on the old code either, so no real before there; same field, same fix. The Passwords key above the keyboard is gone on token fields. Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 215 pass. Evidence in session 261222-copper-jade data/.
- Changelog: Fixed
- Released: v0.8.1

### B-091 Empty the GitHub token field after a refusal in setup  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-086 review)
- Done when: in GitHub setup on the Mac and iPhone, a refused token is cleared from the field like B-086 does in Add a connection, so the next paste replaces it; both builds pass.
- Notes: from code and session 261222-fair-ivy data/mac-setup-blur-probe-0.png; a second paste was not tried.
- Sprint: 261222-apt-amber · worker: 261222-copper-jade · attempt: 1 · model: claude-opus-5-6 · branch b-084
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: 22dab61: a refused token is cleared in GitHub setup; on iPhone a second entry gives 12 characters instead of 22 (ios/before-/after-setup-refused.log); on the Mac the field is empty after a refusal (mac/after-setup-Invalid-0.png). When GitHub knows the token but scopes are missing, Check again still uses it from memory. Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 215 pass. Evidence in session 261222-copper-jade data/.
- Changelog: Fixed
- Released: v0.8.1

### B-092 Fix the refusal text in Add a connection  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-086 review)
- Done when: a refused token in Add a connection says what to do in that sheet (paste a new token here), not "Add a new one in Settings"; EN, NL, FR; both builds pass.
- Sprint: 261222-apt-amber · worker: 261222-copper-jade · attempt: 1 · model: claude-opus-5-6 · branch b-084
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: 0cec806: the refusal now reads "Paste a new token here: Codeberg did not accept this one. It may have expired, been revoked or mistyped." (and the missing-scopes text likewise), EN, NL, FR on iPhone and EN on Mac (ios/after-conn-invalid-*.png, mac/after-conn-0.png). Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 215 pass. Evidence in session 261222-copper-jade data/.
- Changelog: Changed
- Released: v0.8.1

### B-081 Show Codeberg's terms when connecting Codeberg  `P2`
- Added: 2026-12-22 · source: Steff, 22 Dec 10:09 (answer to the Codeberg question)
- Done when: when the Add a connection sheet has Codeberg selected, a short note says Codeberg's terms discourage repos that AI agents run on their own, with a link to https://blog.codeberg.org/protecting-our-floss-commons-from-llms.html (or the terms page); EN, NL and FR; captures on Mac and iPhone; both builds pass.
- Sprint: 261222-apt-amber · worker: 261222-fair-ivy · attempt: 1 · model: claude-opus-5-6 · branch b-081
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: 400d6e7: with Codeberg selected, Add a connection shows "Codeberg discourages repos that AI agents run on their own, and its terms do not allow projects that are mostly AI-written code." and a link to the blog post, below the error row; not shown for GitLab. Wording is stricter than this item asked because Codeberg's TermsOfUse § 2 (1) 7 says "You must not share projects that mostly consist of code written by generative AI-tools (including services such as Claude, OpenAI Codex)" (lead checked the raw file 2026-12-22 10:42); Steff asked via the orchestrator. Captures EN, NL, FR on Mac and iPhone in session 261222-fair-ivy data/. Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 215 pass.
- Changelog: Added
- Released: v0.8.0

### B-085 Use the reliable token field for the GitHub token too  `P2`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-064 and B-065 reviews)
- Done when: every GitHub token field on the Mac (SettingsView.swift:55, SetupView.swift:152, the GitHub card in MacSettingsView.swift) uses TokenField, so text put in without an edit still enables Save; paste, typing and Return still work; AX check before and after; both builds pass.
- Notes: the same SwiftUI SecureField as B-064, not tested there. iPhone SecureField also misses text set by code (reproduced only with a hook; no real user route known).
- Sprint: 261222-apt-amber · worker: 261222-fair-ivy · attempt: 1 · model: claude-opus-5-6 · branch b-081
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: 400d6e7: the GitHub token fields in SetupView, SettingsView and the Mac GitHub card use TokenField; with the text set by AX on the unfocused Mac field, Save token and Check token go from disabled to enabled; paste, typing and Return unchanged; look unchanged (session 261222-fair-ivy data/mac-settings-ax-*, mac-setup-unfocused-*). Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 215 pass.
- Changelog: Fixed
- Released: v0.8.0

### B-086 Let a new paste replace a refused token  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-064 review)
- Done when: after a service refuses a token in Add a connection, the Token field is selected or cleared, so the next paste replaces it rather than appending; Mac and iPhone; both builds pass.
- Notes: the B-064 worker saw two pastes give 78 characters; one possible cause of the GitLab 401.
- Sprint: 261222-apt-amber · worker: 261222-fair-ivy · attempt: 1 · model: claude-opus-5-6 · branch b-081
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: 400d6e7: after a token is refused (invalid or missing scopes) the Token field is emptied, so a second paste gives only the new token (23 characters before, 12 after, Mac and iPhone, refusal from a temporary hook); kept when the service is offline; TokenCheck.refusesToken with a unit test (session 261222-fair-ivy data/mac-refused-*, ios-refused-*). Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 215 pass.
- Changelog: Fixed
- Released: v0.8.0

### B-066 Follow a repo in one step  `P1`
- Added: 2026-12-22 · source: Steff, live sitting 2026-12-22 (sprint 261222-apt-amber)
- Done when: a design proposal is approved by Steff first; then following a repo is one action from where the user finds it (the connection's repo list or the sidebar), with no separate follow toggle in Settings needed; a newly followed repo shows in the sidebar at once, including one without BACKLOG.md; captures of the flow on Mac and iPhone; `swift test` and both builds pass.
- Notes: Steff, 08:11: "I have to follow repos there, and again in the app sidebar." Live: after connecting Codeberg, tabletop-test only appeared once she switched its toggle on under Settings, Followed repos (design/references/sidebar-followed-repo-hidden-2026-12-22.png).
- Answer: 2026-12-22 Steff (10:09): build points 1 to 5 of the lead's proposal: an "Add repos" sheet from a + in the sidebar listing every connected service's repos with Follow buttons; sidebar search also finds unfollowed repos with Follow; "Add repos" opens on a new connection's repos (B-075); Settings keeps only the sync repo and "Manage followed repos"; unfollow from the sidebar row menu.
- Sprint: 261222-apt-amber · worker: 261222-true-cherry (B-066, B-067, B-075 together) · attempt: 1 · model: claude-opus-5-6 · branch b-066
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: ee2a4cb, 1bf4bee (with SPEC 4b06740): + at the top of the sidebar (ContentView.swift:220), ⇧⌘N and "Not followed" in the sidebar search open Add repos (Tabletop/AddReposView.swift); a followed repo shows in the sidebar at once; Settings keeps only "Manage followed repos" with Unfollow in the row menu. Captures on Mac and iPhone in EN and NL (worker session 261222-true-cherry data/mac/, data/ios/). Demo data only; the settings-repo write is now one at a time with a merge for follows made meanwhile, tested by the merge tests only, so it gets a live check in the afternoon sitting. Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 214 pass.
- Changelog: Changed
- Released: v0.8.0

### B-067 Stop hiding new and empty repos behind "Only with backlog"  `P2`
- Added: 2026-12-22 · source: Steff, live sitting 2026-12-22 (sprint 261222-apt-amber)
- Done when: the "Only with backlog" filter is no longer a sidebar checkbox (moved into Settings or replaced by a better design agreed with Steff), and a followed repo without BACKLOG.md is visible by default so Create backlog is reachable; captures on Mac and iPhone; both builds pass.
- Notes: Steff, 08:11: "the weird 'only with backlog' option in the sidebar, where I would have expected that in the settings."
- Answer: 2026-12-22 Steff (10:09): repos without a backlog always show, tagged "No backlog yet" with Create backlog one click away; "Hide repos without a backlog" moves to Settings > Lists, off by default.
- Sprint: 261222-apt-amber · worker: 261222-true-cherry (B-066, B-067, B-075 together) · attempt: 1 · model: claude-opus-5-6 · branch b-066
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: 1bf4bee: the sidebar checkbox is gone; "Hide repos without a backlog" is in Settings > Lists, off by default, same key; repos without a backlog carry a "No backlog yet" tag, and Create backlog is in the detail view and the row menu. AX on the Mac: on hides, off shows. Captures data/mac/list-en-1109x834.png, set-lists-en-760x620.png, data/ios/list-en.png, settings-lists-en.png (session 261222-true-cherry). Same gate as B-066.
- Changelog: Changed
- Released: v0.8.0

### B-075 Pick repos right after connecting another service  `P2`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-060 review)
- Done when: after a first non-GitHub connection the user can pick from that host's repos without opening Settings; captures on Mac and iPhone; both builds pass.
- Notes: overlaps B-066 (follow in one step); design them together.
- Sprint: 261222-apt-amber · worker: 261222-true-cherry (B-066, B-067, B-075 together) · attempt: 1 · model: claude-opus-5-6 · branch b-066
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: ee2a4cb, e7ea0b4: after Connect, Add a connection turns into Add repos with the new service on top (ConnectionsView.swift:68); also fixes Settings closing on iPhone when Add a connection was opened from it. Captures data/mac/connect-en-460x625.png, data/ios/connect-en.png, settings-connect-en.png (session 261222-true-cherry). Demo Connect only, no real service. Same gate as B-066.
- Changelog: Added
- Released: v0.8.0

### B-064 Enable Connect as soon as a token is pasted on the Mac  `P2`
- Added: 2026-12-22 · source: live sitting with Steff (sprint 261222-apt-amber, B-054)
- Done when: on the Mac, pasting a token into Add a connection's Token field (Cmd+V, no further key) enables Connect at once and Connect uses the pasted token; typing, Tab and Return still work; the same holds on iPhone; reproduced before the fix and passing after (AX: Connect enabled, live or with a Debug paste hook); both builds pass.
- Notes: 2026-12-22 08:00, Steff pasted her Codeberg token into the SecureField (Tabletop/ConnectionsView.swift:72); about 40 dots showed but Connect (disabled while `token` is empty, line 110) stayed grey and did nothing. After a further key (Tab/Return or typing) the connection went in. Likely the pasted text had not reached the `token` binding yet.
- Sprint: 261222-apt-amber · worker: 261222-azure-heron · attempt: 1 · model: claude-opus-5-6 · branch b-064
- Started: 2026-12-22
- Notes: 2026-12-22 GitLab live: after paste and Tab, Connect answered 401 twice while GitLab showed the token "Last used: Never", so the field may hold other text than shown.
- Done: 2026-12-22 · evidence: 791a623 adds Tabletop/TokenField.swift (an NSSecureTextField wrapper on the Mac that reports edits and text put in without an edit) used at ConnectionsView.swift:78; Credentials.cleaned trims spaces and newlines for the button, the check and the Keychain. Steff's grey Connect was reproduced only by setting the field's text from outside (AX), not by Cmd+V; that case fails before and passes after (worker session 261222-azure-heron data/before-outside.png, after-outside.png); paste, typing, Tab and Return pass; iPhone paste passes in the simulator. 1 new test. Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 204 pass. The GitLab 401 is not explained by it; retried in the afternoon sitting (B-053).
- Changelog: Fixed
- Released: v0.8.0

### B-079 Keep other edits when Send answer is pressed  `P2`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-071 review)
- Done when: a title, note or priority typed in the item sheet survives pressing Send answer (saved with it, or the sheet stays open), on Mac and iPhone; reproduced first; both builds pass.
- Notes: from code reading, not tested.
- Sprint: 261222-apt-amber · worker: 261222-first-heron · attempt: 1 · model: claude-opus-5-6 · branch b-079
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: a10ff58: Send answer now goes through Apply's path and saves at once (Tabletop/ItemViews.swift:135); ItemEdit sends only fields changed in the form, so a newer item version keeps its other fields. Reproduced before on Mac (AX) and iPhone; after, B-003 keeps new title, P1, Notes and Answer and moves to the top of Ready (worker session 261222-first-heron data/mac-after.md, iphone-after.md, captures). 2 new AnswerTests. Merged; lead gate on merged main: both builds pass (1 baseline warning), swift test 203 pass.
- Changelog: Fixed
- Released: v0.8.0

### B-080 Make the line under Send answer true for both buttons  `P3`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-071 review)
- Done when: the hint under Send answer no longer says "Saved as its own change" when Apply can also save the answer; EN, NL and FR updated; captures; both builds pass.
- Done: 2026-12-22 · evidence: done with B-079 in a10ff58; the new hint shows in EN, NL and FR on iPhone (captures in session 261222-first-heron data/iphone-after-nl-1-filled.png, -fr-) and EN and NL on the Mac by AX text. The old key is still in Localizable.xcstrings, unused.
- Changelog: none, part of B-079

### B-065 Restructure Mac Settings into sidebar sections with grouped cards  `P1`
- Added: 2026-12-22 · source: Steff, live sitting 2026-12-22 (sprint 261222-apt-amber)
- Done when: Mac Settings is a window with a left sidebar of icon sections (at least Connections, Repos, Lists, Notifications, Language, About) and each section shows grouped rounded cards with a bold title, a one-line explanation and its control on the right, matching the references in design/references/settings-reference-1..3.png; every current setting is still reachable and works; iOS Settings unchanged unless agreed; before and after captures on the Mac in EN and NL; both builds pass.
- Notes: Steff, 08:11: "the settings pane is confusing, with options all over the place, not clearly sectioned." References are her own apps Dayshade and Agentshade.
- Sprint: 261222-apt-amber · worker: 261222-broad-breeze · attempt: 1 · model: claude-opus-5-6 · branch b-065
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: 9e65da6 adds Tabletop/MacSettingsView.swift: a Settings window with a sidebar of icon sections (Connections, Repos, Lists, Notifications, Language, Help, About) and rounded cards with a bold title, a one-line explanation and the control on the right; every earlier setting is reachable. Worker captures before and after in EN and NL (session 261222-broad-breeze data/). iOS Settings unchanged. Merged as 2568a44 with `store: .app` added to its three @AppStorage lines after B-072; lead gate on merged main: Mac and iOS builds pass (1 warning, baseline), swift test 201 tests pass.
- Changelog: Changed
- Released: v0.8.0

### B-082 Install the tested build on the Mac after every release  `P2`
- Added: 2026-12-22 · source: Steff, 22 Dec 10:09 ("always")
- Done when: one script builds Release and replaces /Applications/Tabletop.app (old copy to the Trash, only the installed copy quit), AGENTS.md points at it, and v0.7.0 is installed.
- Done: 2026-12-22 · evidence: scripts/install-mac.sh ran twice; /Applications/Tabletop.app reads 0.7.0 built from 4cf1d00, signature verified (codesign --verify --deep --strict), old 0.1 in the Trash; AGENTS.md line added. Standing rule: run it after every release and every live sitting.
- Changelog: none, internal

### B-071 Keep a typed answer when Apply is pressed  `P2`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-063 review)
- Done when: in the item sheet, pressing Apply with text in Your answer sends the answer (or asks first) instead of dropping it silently, on Mac and iPhone; captures before and after; both builds pass.
- Notes: seen on the Mac, worker 261222-fine-whale data/mac-3-item-filled.png and mac-4-after-apply.png.
- Sprint: 261222-apt-amber · worker: 261222-vital-canyon · attempt: 1 · model: claude-opus-5-6 · branch b-071
- Started: 2026-12-22
- Done: 2026-12-22 · evidence (checked by the lead): Apply with text in Your answer now saves the answer with the other edits in one save (ItemEdit.swift:24, ItemViews.swift:134); if a rule refuses the answer the sheet stays open and nothing is applied. Mac via AX and iPhone via a throwaway hook: B-003 gets one `- Answer:` line right after `Waiting on:`, moves to the top of Ready, the note typed with it is kept (document diffs mac-before/after.md, captures in worker session 261222-vital-canyon data/). Send answer unchanged. Merged as d539519; gate on merged main: `swift test` 201/201 (2 new AnswerTests), Mac and iOS builds succeeded.
- Follow-ups: B-079, B-080.
- Released: v0.8.0

### B-072 Keep -demo out of the stored followed list  `P2`
- Added: 2026-12-22 · source: sprint 261222-apt-amber (B-063 review)
- Done when: the app's preferences plist is byte-identical before and after a -demo run (followed list and every other key), checked on the Mac; both builds pass.
- Notes: AppModel.swift:33 writes the demo repos into `followed`; the worker restored Steff's 131-repo list from its backup.

- Notes: 2026-12-22 B-060 (8a803c6) stopped -demo writing `followed` and `connections`; `followedBase` is still written unguarded (AppModel.swift:78), so check the whole plist before closing. Three workers had to restore Steff's list from backups during this sprint.
- Sprint: 261222-apt-amber · worker: 261222-witty-olive · attempt: 1 · model: claude-sonnet-5-6 · branch b-072
- Started: 2026-12-22
- Done: 2026-12-22 · evidence (checked by the lead): in Debug, -demo, -demoStart and -demoSample runs use their own defaults suite be.csworkx.tabletop.demo (UserDefaults.app in AppModel.swift, @AppStorage store: .app), so followed, followedBase, connections, settingsRepo, density, language, onlyWithBacklog and the notify keys stay out of the real plist; two Mac -demo runs with AX edits left the real plist `cmp`-identical (worker 261222-witty-olive); release builds always use .standard. Merged as 777060b; gate on merged main: `swift test` 199/199, Mac and iOS builds succeeded; Steff's plist still holds 131 followed repos.
- Changelog: none, internal (Debug-only demo runs)
- Follow-ups: B-078.

### B-061 Label the address and token fields in the iPhone add-connection sheet  `P3`
- Added: 2026-12-21 · source: sprint 261221-awake-wave (B-054 review, lane B)
- Done when: on iPhone the Address and Token fields show a visible label as on the Mac, and VoiceOver (AX label) reads it; the Mac sheet title aligns with the form; screenshots iPhone and Mac before and after; both builds pass.
- Sprint: 261222-apt-amber · worker: 261222-silver-pulsar · attempt: 1 · model: claude-opus-5-6 · branch b-061
- Started: 2026-12-22
- Done: 2026-12-22 · evidence (checked by the lead): on iPhone the Address and Token rows show visible labels with values on the right, as on the Mac (LabeledContent, ConnectionsView.swift `labeled(_:field:)`), and the fields' AX labels read Address and Token (NL: Adres, Token), dumped in the simulator; on the Mac the sheet title now lines up with the form edge (AX x 616 -> 588, card edge 588). Before/after captures iPhone EN/NL/FR, largest text, and Mac in worker session 261222-silver-pulsar data/. Merged as 0a5222a; gate on merged main: `swift test` 199/199, Mac and iOS builds succeeded.
- Follow-ups: B-077.
- Released: v0.7.0

### B-062 Give the work-by-hand switch its own VoiceOver label  `P3`
- Added: 2026-12-22 · source: sprint 261221-awake-wave review (B-033 follow-up)
- Done when: the work-by-hand pause control (repo backlog toolbar and the autopilot panel) has its own accessibility label and value that say what it does and whether the repo is paused, read from the AX tree on Mac and iPhone; visible text unchanged (screenshots before and after); both builds pass.
- Sprint: 261222-apt-amber · worker: 261222-early-woods · attempt: 1 · model: claude-opus-5-6 · branch b-062
- Started: 2026-12-22
- Done: 2026-12-22 · evidence (checked by the lead): the panel button reads label "Work by hand, pauses autopilot in this repo", value "Not paused" (paused: "Back to autopilot, lets sprints start in this repo again", value "Paused"); before it read only "Work by hand" with no value (Mac AX dumps ax-mac-before/after-*.txt, worker session 261222-early-woods data/). Toolbar menu items carry the state in the label, because iPhone menu items drop the value. iPhone read from the AX tree on the simulator, NL and FR spot-checked. Visible text unchanged: Mac captures pixel-identical. Merged as 4e7c58d; gate on merged main: `swift test` 199/199, Mac and iOS builds succeeded.
- Released: v0.7.0

### B-060 Let a user without GitHub start from another service  `P2`
- Added: 2026-12-21 · source: sprint 261221-awake-wave (B-054 review, lane B)
- Done when: the first-run screen offers "Use another service", which opens Add a connection; a user with only a Codeberg (or other non-GitHub) connection and no GitHub token lands on their repo list instead of the GitHub setup; screenshots on Mac and iPhone in EN; `swift test` and both builds pass.
- Sprint: 261222-apt-amber · worker: 261222-new-puma · attempt: 1 · model: claude-opus-5-6 · branch b-060
- Started: 2026-12-22
- Done: 2026-12-22 · evidence (checked by the lead): first-run screen offers "Use another service" on Mac (detail pane and sidebar) and iPhone, opening Add a connection; a Codeberg-only user lands on the repo list (StartScreen in TabletopKit Connections.swift with a test; Debug arg -demoStart setup|codeberg|codebergNew); removing the last connection returns to setup; worker captures in session 261222-new-puma data/ (mac-first-en-0, iphone-first-en, mac-codeberg-en-0, flow-1..7 against a local stub). Also: -demo no longer writes `followed` or `connections` prefs. Merged as 8a803c6; gate on merged main: `swift test` 199/199, Mac and iOS builds succeeded.
- Notes: nit seen in review: on the Mac detail pane the gap between "Set up GitHub" and "Use another service" is wider than between the other two buttons.
- Follow-ups: B-075, B-076.
- Released: v0.7.0

### B-063 Try the answer field in the running app  `P3`
- Added: 2026-12-22 · source: sprint 261221-awake-wave review (B-035 follow-up)
- Done when: in a running Debug build (-demo, no real write) an answer typed into a Blocked item waiting on Steff adds `- Answer: <date> <text>` after `Waiting on:` and moves the item to the top of Ready, seen in the item view and the Needs-you list on Mac and iPhone; screenshots before and after; any defect found becomes its own item.
- Sprint: 261222-apt-amber · worker: 261222-fine-whale · attempt: 1 · model: claude-opus-5-6 · branch b-063
- Started: 2026-12-22
- Done: 2026-12-22 · evidence (checked by the lead): answer typed in the running -demo build adds `- Answer: 2026-12-22 Semicolon, as in the last export.` right after `Waiting on:` on tabletop-demo B-003 and moves it to the top of Ready; it leaves Waiting on me and the Autopilot Needs-you list; Mac via AX on the real field and Send answer, iPhone via a temporary hook calling the button's code (removed). Screenshots in worker session 261222-fine-whale data/ (mac-1..9, iphone-*). Merged as 1f5c5e7 with a one-line guard (6acda7e): -demo never sends a save even with a real token in the Keychain. Gate on merged main: `swift test` 198/198, Mac and iOS builds succeeded.
- Follow-ups: B-071, B-072, B-073, B-074.
- Changelog: none, internal (a check, plus a Debug-only -demo guard)

### B-036 Notify Steff on the Mac when something needs her  `P3`
- Added: 2026-12-11 · source: Steff, autopilot design (session 261211-snug-meadow)
- Done when: while the Mac app runs it checks followed repos every 5 minutes and posts one macOS notification per newly blocked item (no repeats for the same item), clicking it opens that item; no paid-account entitlement needed; verified with a test repo; builds pass.
- Checked: 2026-12-21, waits on B-034. iPhone gets the badge only (free account, no remote push).
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane C): after B-034. Mac-only setting "Notify me when something needs me", off by default; while on, checks followed repos every 5 minutes and posts one local UNUserNotificationCenter notification per newly blocked Needs-you item, no paid entitlement or push capability; seen set keyed by repo id + item id, persisted, items already waiting at switch-on count as seen; kit tests with injected clock: notifies once, never again, again after leaving and re-entering Blocked; switching off stops the timer and removes pending and delivered notifications and the seen set (test and prefs check); clicking opens that repo and item, verified live with a Debug-only hook (no real write); the permission dialog is answered by Steff, never by CGEvent; Mac and iOS builds pass, iOS unchanged.
- Started: 2026-12-21
- Review: 2026-12-21 · merged as f951806 after lead review (`swift test` 198/198 in 3 runs, NeedsYouNotifierTests 12, Mac and iOS builds warning count 1; setting off by default; switching off removes timer, notifications and both prefs keys, live prefs evidence in worker session 261221-mild-tulip data/); still open: criterion 4, clicking a notification opens the item, which waits on Steff allowing notifications (the 21:29 request went unanswered).
- Released: v0.6.0
- Checked: 2026-12-21, Steff chose to leave the live check open (no live sitting this sprint).
- Done: 2026-12-22 · evidence: live sitting with Steff (sprint 261222-apt-amber). Last night's unanswered request had left notifications off; Steff switched Allow on in System Settings > Notifications > Tabletop. The Debug build of main (384c1bc) with -demo -demoNotify posted one notification at 07:26:50 (usernoted record); Steff clicked it and the test copy opened website B-004 "Add the client logos" in the item sheet (AX tree and window capture, lead session data b036-click-opened.png). Demo prefs keys removed afterwards; prefs match the 07:22 backup.
- Notes: the click also launched the old /Applications/Tabletop.app (0.1) because macOS routes the bundle id to the registered path; harmless with one copy installed.

### B-035 Answer a blocked question from Tabletop  `P2`
- Added: 2026-12-11 · source: Steff, autopilot design (session 261211-snug-meadow)
- Done when: on a Blocked item waiting on Steff, an answer field writes `Answer: <date> <text>` under the item and moves it to Ready in one commit; the item's other lines are unchanged (git diff); `swift test` and builds pass.
- Checked: 2026-12-21, waits on B-034.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane C): after B-034. On a Blocked item waiting on Steff (item view and Needs-you list) an answer field adds `- Answer: <YYYY-MM-DD> <text>` right after `Waiting on:` and moves the item to the top of Ready in one commit "backlog: answer <ID>"; a test shows only the moved block and the added line differ, Waiting on kept, no Promoted marker; revision-checked save, a remote change in between takes the conflict path (stub); empty answer refused; `swift test` and both builds pass.
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: BacklogOp.answer inserts `- Answer: <date> <text>` right after `Waiting on:` and moves the item to the top of Ready in one edit, committed as "backlog: answer <ID>" (test); answerAddsOneLineAndMovesToTopOfReady proves only that line is added, Waiting on kept, no Promoted line; empty answers refused, multi-line flattened; stub tests replay the answer on a newer file and turn a remote change to the same item into a conflict; answer field in the item view, reached from Waiting on me and the Autopilot Needs-you list; EN/NL/FR strings; `swift test` 186/186 in 3 lead runs, Mac and iOS builds warning count 1 on merged main · commit d7d552c, merge c701234
- Notes: the answer field was not exercised in the running app (no screenshot criterion).
- Released: v0.6.0

### B-056 Check that SourceHut can back Tabletop  `P2`
- Added: 2026-12-21 · source: Steff (session 261221-ready-beaver)
- Done when: SourceHut's official API docs (https://sourcehut.org/, git.sr.ht) are checked and a documented feasibility note confirms repository discovery, credential support, file reads and revision-safe writes (or names the missing capability) before an adapter is scoped.
- Checked: 2026-12-21, Steff confirmed the service is SourceHut (session 261221-agile-moor); waits on B-052 for the adapter itself.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane B): docs/sourcehut-feasibility.md answers repository discovery, credentials (personal access tokens, OAuth2 grants on meta.sr.ht, scopes), reading a file at the default branch, and a revision-safe write (API compare-and-swap or only git push), each yes/partial/no with the official doc link (man.sr.ht, git.sr.ht GraphQL schema) and the exact query or mutation; names what is lost against RepositoryProvider; ends with one recommendation (build, build with limits and which, or do not build); `git diff main --stat` shows only that file.
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: docs/sourcehut-feasibility.md answers discovery (partial: owned repos only), credentials (partial: personal token, OAuth confidential clients only), reads (yes: path(revspec, path) with blob id as revision) and revision-safe writes (no), each with official links and the exact query; per-method loss table against RepositoryProvider; lead checked the deciding claim against the live git.sr.ht schema: Mutation has only repository, ACL, deploy-key, artifact and webhook operations, no commit or file write · commit c3926db, merge plus a one-line stale-text fix
- Decision: do not build a SourceHut adapter (Steff, 2026-12-21 22:25): no API write and push is SSH only. Revisit only if SourceHut adds a way to save files over its API.
- Changelog: none, internal (a feasibility note).

### B-055 Connect self-hosted Forgejo repositories  `P2`
- Added: 2026-12-21 · source: Steff, self-hosted providers (session 261221-ready-beaver)
- Done when: a user can enter a trusted HTTPS base URL for a supported Forgejo release, including a deployment under a subpath, and follow, open and save BACKLOG.md independently of Codeberg; tests verify overlapping repo names stay distinct, invalid URLs or untrusted certificates show a useful error without bypassing certificate checks, and stale saves do not overwrite newer commits.
- Checked: 2026-12-21, waits on the Forgejo-compatible adapter from B-054; API reference: https://forgejo.org/docs/latest/user/api-usage/.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane B): starts after B-054 merges, reuses ForgejoClient. Base URL parser: https only, normalised host/port/subpath, distinct messages for http, missing host, query, fragment (tests); subpath API at https://host/sub/api/v1, id `forgejo:host%2Fsub/owner/name`, round trip and request URLs tested; same owner/name on codeberg.org and a self-hosted host keep distinct ids and Keychain accounts, both followable (test); GET /api/v1/version checked on add, below the stated minimum refused (test), minimum and doc link in Settings help; untrusted certificate gives a useful error and the no-bypass grep stays empty; stale saves never overwrite (test); screenshots of subpath URL, http error and certificate error on Mac and iPhone, NL/FR strings; tests and builds pass; live: against a local Forgejo 17.0.4 (Homebrew `forgejo`, 127.0.0.1 ports 4170-4172, approved by Steff 2026-12-21), removed after the sprint.
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: one https-only address parser for every service (distinct messages for http, no host, credentials, query, fragment; tests); subpath ids round-trip and requests stay under /forgejo/api/v1 (test); same owner/name on codeberg.org and a self-hosted host keep distinct ids and Keychain accounts (test); GET /api/v1/version gates the connection, below Forgejo 15.0 refused (test), minimum and release link in Settings; untrusted certificate shows a hint and sends nothing, no trust bypass in any .swift file; live on the local Forgejo 17.0.4 at the root (HTTPS 4171) and under a subpath (4172 proxy): version check, connect, list, read, create, save, stale save -> 409 with the newer commit kept, certificate refusal, all pass (worker session 261221-first-flow data/forgejo-b055-live-output.txt, read by the lead); screenshots Mac and iPhone EN/NL/FR reviewed by lane B, cert error on Mac by the lead; `swift test` 181/181 in 5 consecutive lead runs (10 by lane B), Mac and iOS builds warning count 1 on merged main · commit 0fd5ded, merge 5f8f851
- Released: v0.5.0

### B-034 Add an Autopilot view across all followed repos  `P2`
- Added: 2026-12-11 · source: Steff, autopilot design (session 261211-snug-meadow)
- Done when: one view lists, across followed repos, "Needs you" first (Blocked items waiting on Steff), then running sprints (Doing items with a `Sprint:` line), recently closed, and each repo's budget state ("budget reached, resumes tomorrow"); counts match the BACKLOG.md files on GitHub for a test set of three repos; the iPhone tab shows the "Needs you" count as a badge; screenshots Mac and iPhone; `swift test` and builds pass.
- Checked: 2026-12-21, waits on B-032.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane C): after B-032. One view: "Needs you" (reuses WaitingOnMe.gather), "Running" (Doing items with a `Sprint:` line, grouped by sprint id), "Recently closed" (Done within 7 days), and per repo its state: manual, paused (reason), budget 0, outside budget_hours ("resumes at 08:00"), or "budget reached, resumes tomorrow"; counts computed in TabletopKit and tested against three real BACKLOG.md files fetched read-only into fixtures (CoachSteff/tabletop plus two other followed repos), each asserted against an independent grep/awk count; Needs-you badge on the Autopilot entry on iPhone and Mac; screenshots Mac and iPhone in -demo with every section filled; `swift test` and both builds pass.
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: Autopilot view (sidebar entry with Needs-you badge on Mac and iPhone) lists Needs you (WaitingOnMe reused), Running grouped by sprint id, Recently closed (7 days) and each repo's state (manual, paused with reason, budget 0, outside hours, budget reached); counts computed in TabletopKit AutopilotOverview and tested against three real public backlogs (tabletop 13322b7, CoachSteff/creamymusic a52d63b, CoachSteff/dayshade bab8c29), each recounted independently with awk by lane C; a first fixture copied a private repo's backlog and was replaced before merge, branch history checked free of it; lead reviewed Mac -demo screenshot with every section filled, lane C the iPhone ones; `swift test` 163/163 three runs, Mac and iOS builds warning count 1 on merged main · commits 34fde1e, 86c0ba1, merge 220200b
- Released: v0.5.0

### B-033 Pause a repo to work by hand, and resume autopilot  `P2`
- Added: 2026-12-11 · source: Steff, autopilot design (session 261211-snug-meadow)
- Done when: a "Work by hand" button per repo writes `paused: manual` with time and device into the frontmatter, a "Back to autopilot" button clears it; a pause written by the dispatcher shows its reason; a global pause switch writes to the settings repo; screenshots Mac and iPhone; `swift test` and builds pass.
- Checked: 2026-12-21, waits on B-032.
- Sharpened: 2026-12-21 (sprint 261221-awake-wave, lane C): after B-032. Follows the spec, not the old wording: `paused` is boolean. "Work by hand" writes in one commit `paused: true`, `paused_reason: "working by hand on <Mac|iPhone|iPad>"`, `paused_at` ISO 8601 with offset, `paused_by: steff`, only those four lines (stub diff); "Back to autopilot" sets `paused: false`, one-line diff, keeps reason/at/by; a dispatcher pause (fixtures) shows reason, time and who in the panel and on the repo row; a global switch writes `autopilot.paused` plus reason/at/by into settings.json with every other key surviving (decoded JSON equal except those fields, stub), disabled with "Autopilot is off everywhere" when there is no `autopilot` key; screenshots Mac and iPhone (-demo) of a hand pause, a dispatcher pause and the global switch; `swift test` and both builds pass.
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: AutopilotPauseTests (stub-proven): Work by hand writes paused, paused_reason, paused_at (ISO with offset) and paused_by steff in one save, four-line diff, minimal block when none existed; Back to autopilot is a one-line diff keeping the record; dispatcher pauses show reason, time and who in the panel and in a note above the backlog; the global switch changes only the four pause fields of settings.json with every other key surviving, disabled when there is no autopilot key; lead reviewed Mac and iPhone -demo screenshots (dispatcher note, global pause, hand pause; NL/FR variants); the autopilot panel now opens with no field focused; -demo never writes shared settings; `swift test` 158/158, Mac and iOS builds warning count 1 on merged main · commits 6117789, c096f86, merge 66db918
- Notes: the global Toggle has no accessibility label of its own (seen by the worker via AX); retry after a conflict re-applies the pause without a retry limit.
- Released: v0.5.0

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
### B-153 Make the layered app icon crisper at 16 and 32 px on the Mac  `P3`
- Added: 2026-12-22 · source: sprint 261222-slim-salmon, B-152 worker 261222-grand-dolphin (session data/comparison.png)
- Done when: Steff has chosen whether the layered art may change at every size; if yes, the tabletop and legs in AppIcon.icon sit on whole pixels at 16 and 32 pt (thicker top, straight legs), captures at 16, 32 and 512 pt beside v0.12.0 show it reads at least as well as v0.11.0's small glyph, and make-app-icon.swift a reproduces it with identical checksums; both builds pass.
- Checked: 2026-12-22, the small sizes are blurred today; a design change, so it waits on Steff.
- Decision: Steff, 23 Dec 2026 09:21 via orchestrator 261222-smooth-carbon: "3. a", leave the small-size icon as it is.
- Dropped: 2026-12-23 · why: Steff chose to keep the layered icon unchanged at 16 and 32 px.

