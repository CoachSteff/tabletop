---
title: Backlog — dayshade
project: dayshade
next_id: 40
last_groomed: 2026-12-15
---

## Doing
### B-039 Animate the website hero preview to show the main features  `P2`
- Added: 2026-12-21 · source: Steff ("The website main preview should have a (subtle) animation showcasing the main app features", 20:15, via coordinator 261221-ready-leaf)
- Done when: (1) the hero `<figure class="screen">` on `website/index.html` plays a quiet loop of three to five scenes that simulate Dayshade's behaviour in HTML/CSS/SVG and small inline JS, no screenshots or app renders as frames: a mock desktop whose wallpaper really shades through the day (gradient built from the scheme colours in `Sources/Palette.swift`), the status menu drawn in markup with the real item names (Hide Desktop Icons), generic SVG desktop icons that really fade away, and Settings drawn as markup; a scene that cannot be simulated convincingly is dropped and named, never replaced by a screenshot; no video, no external request; (2) `prefers-reduced-motion: reduce` shows one static frame of the simulation (midday in light, night in dark), and the loop pauses while the hero is off screen or the tab hidden; (3) light and dark each have their own look, following `prefers-color-scheme`; (4) added weight at most 400 KB in total, the figure keeps its 2400 × 1558 aspect box (CLS 0), nothing flashes more than three times a second; (5) checked in Chrome, Firefox and Safari (or WebKit) at desktop and about 390 px wide, light and dark, with frame captures and a short screen recording saved in the sprint session data; (6) `./test.sh` passes. Deploy waits on Steff's yes after she has seen the captures.
- Notes: Steff, 20:19: "It shouldn't be built from screenshots, but simulate the behaviour (if possible)". Today's hero is a static `hero-midday.jpg`/`hero-night.jpg` under an HTML menu bar mock-up (`website/index.html:70-92`). Subtle means slow cross-fades (about 1 s), each scene a few seconds, total loop about 20 s.
- Sprint: 261221-strong-cherry · worker: 261221-amber-cypress · attempt: 1 · model: claude-opus-5-5 · branch b-039

## Ready
## Open
### B-025 Draw vibrant controls in dark page snapshots  `P3`
- Added: 2026-12-21 · source: sprint 261221-sharp-gem, B-012 worker
- Done when: `-snapshotSettings -settingsPane general -forceAppearance dark` shows toggles and accent buttons in the accent colour like the real dark window (compared with a `screencapture -l`), light page output byte-equal to before; `./test.sh` passes.
- Notes: same cause as B-012 (vibrant layers skipped by `cacheDisplay`); the B-012 fix runs only with `-snapshotSidebar`.
- Checked: 2026-12-21

### B-026 Honour -forceAppearance for the Settings window on a normal launch  `P3`
- Added: 2026-12-21 · source: sprint 261221-sharp-gem, B-012 worker
- Done when: `-openSettings YES -forceAppearance dark` opens a dark Settings window while the system is light, so live checks can capture dark without touching the system setting; normal launch without the argument unchanged.
- Notes: macOS 27 ignores `-AppleInterfaceStyle Dark`; `Sources/App.swift` applies `forceAppearance` only to snapshots.
- Checked: 2026-12-21

### B-024 Move the DMG step from hdiutil to diskutil image  `P3`
- Added: 2026-12-21 · source: session 261221-lean-bamboo, B-018
- Done when: `./build.sh release` builds and mounts no image with `hdiutil` (macOS 27 prints "'hdiutil create' is deprecated, use 'diskutil image create'"), and the resulting DMG still passes B-018's checks 2 and 4.
- Checked: 2026-12-21

## Blocked
## Done
### B-034 Offer Dayshade through Homebrew  `P2`
- Added: 2026-12-21 · source: Steff
- Done when: (1) a tap repository `homebrew-tap` holds `Casks/dayshade.rb` pointing at `https://github.com/CoachSteff/dayshade/releases/download/v<v>/Dayshade-<v>.dmg` with its sha256, plus `depends_on macos:` matching the README's minimum, a `livecheck` on GitHub releases and a `zap` for the defaults domain; in this run it is prepared locally at /Users/steffvanhaverbeke/Developer/homebrew-tap as a git repo with no remote push; (2) on a Mac without Dayshade (a Tart macOS 15 clone, Gatekeeper on), `brew tap coachsteff/tap <tap repo>` then `brew install --cask coachsteff/tap/dayshade` installs a notarized app (`spctl -a -vv` accepted, Notarized Developer ID) that launches, and `brew upgrade --cask dayshade` moves it from v1.7.0 (published DMG) to the v1.9.0 build (a local file:// cask variant for the test only); (3) `brew audit --cask --strict` on the cask passes, except checks that need the v1.9.0 URL to be live, listed by name; (4) `./build.sh release` writes the new version and sha256 into the tap's cask and commits it in the tap repo, and fails the release when the tap is missing or the update fails; it never pushes; (5) README has an Install with Homebrew section; `./test.sh` passes. Publishing the tap (create the public GitHub repo, push) waits on Steff.
- Notes: own tap first; the official homebrew/cask has notability rules (stars, forks) a young self-submitted app may not meet. Own tap `CoachSteff/homebrew-tap` approved by Steff (2026-12-21); creating the public repo is covered by that. Consider whether the in-app update notice should say `brew upgrade --cask dayshade` for brew installs.
- Promoted: 2026-12-21 · by: session 261221-deep-clay · confirmed: 2026-12-21 (Steff, in session)
- Sprint: 261221-strong-cherry · worker: 261221-copper-ocean · attempt: 1 · model: claude-sonnet-5-5 · branch b-034
- Evidence (2026-12-21): (1) tap at /Users/steffvanhaverbeke/Developer/homebrew-tap, commit 0ea1573, no remote; `Casks/dayshade.rb` v1.7.0 with arm64, :sequoia, livecheck :github_latest, zap; lead ran `brew style` on it: no offenses; (2) worker, fresh Tart macOS 15.7.7 clone with Gatekeeper on: install of published 1.7.0 accepted as Notarized Developer ID and launched; `brew upgrade --cask` to a notarized 1.8.0 file:// test build; zap worked; clone deleted (worker evidence); (3) worker: `brew audit --cask --strict --online` passed; (4) `tools/update-tap.sh`, called from `build.sh` (early check and after the DMG); `./test.sh` covers update and missing tap; (5) README Install with Homebrew; lead merged b-034 (60f18fd), `./test.sh` 460 passed, tap check passed.
- Was blocked: waits on Steff to publish: create the public repo CoachSteff/homebrew-tap, push the tap (after v1.9.0 is on GitHub, so the cask moves to 1.9.0 by `./build.sh release`). Follow-up idea: the update notice could say `brew upgrade --cask dayshade` when a Caskroom entry exists.
- Released: v1.9.0
- Done: 2026-12-21 · evidence: Steff's grant (19:07, via coordinator): tap pushed after the v1.9.0 release; public https://github.com/CoachSteff/homebrew-tap main 094a9be, `Casks/dayshade.rb` version 1.9.0, sha256 e1bdef7d…0b0a equal to `build/Dayshade-1.9.0.dmg` and to the published file; on the host `brew fetch --cask coachsteff/tap/dayshade` downloaded 1.9.0 from the release and `brew audit --cask --strict --online` exited 0; install and upgrade on a fresh macOS 15 VM by the worker (see Evidence line). Agentshade cask untouched.

### B-035 Update the website for opt-in update checks and Homebrew  `P2`
- Added: 2026-12-21 · source: Steff
- Done when: (1) the download section shows `brew install --cask coachsteff/tap/dayshade` beside the DMG download, with a copy button that copies exactly that line (checked by a click in a local preview); (2) any website text about update checks says they are off by default and opt-in (`grep -ri update website/` reviewed); (3) local preview of `website/` checked in light and dark at desktop and phone width, screenshots reviewed; (4) after the tap is public: `tools/deploy-website.sh` succeeds and `--check` confirms live equals `website/`. In this run (1) to (3) only; (4) waits on Steff publishing the tap and the release.
- Notes: after B-033 and B-034; the brew line must not go live before the tap works.
- Promoted: 2026-12-21 · by: session 261221-deep-clay · confirmed: 2026-12-21 (Steff, in session)
- Sprint: 261221-strong-cherry · worker: 261221-plain-pond · attempt: 1 · model: claude-sonnet-5-5 · branch b-035
- Evidence (lead, 2026-12-21): (1) website/index.html:195-196 shows the brew line with a Copy button; worker read 43 bytes, exactly the command, from the clipboard after a click; (2) the only update text, index.html:197, says off by default and opt-in under Settings › General (the toggle is in GeneralPane, SettingsView.swift:800); (3) lead viewed desktop/phone light/dark captures in sprint session data `b-035/`; merged at the B-035 merge commit, `./test.sh` 455 passed.
- Was blocked: (4) waits on Steff publishing the tap (B-034) and the v1.9.0 release; then run `tools/deploy-website.sh`. Do not deploy before the tap is public.
- Released: v1.9.0
- Done: 2026-12-21 · evidence: `tools/deploy-website.sh` passed its live check ("Website live and in step: https://dayshade.coachsteff.live/ shows v1.9.0 and the download link"); live page contains the brew line and "Update checks are off by default" (curl); light/dark checked on the local preview, live equals `website/` per the script.

### B-030 Show the selected sidebar row's name in Settings snapshots again  `P3`
- Added: 2026-12-21 · source: sprint 261221-broad-puma, B-028 review
- Done when: `-snapshotSettings x.png -settingsPane logos -snapshotSidebar YES` in light and in dark shows the selected row with its name and highlight like the real window (compared with a `screencapture -l`), not a black block; `./test.sh` passes.
- Notes: B-012 fixed this; on main 11cbebe (macOS 27.0.1) the selected row is a solid black block again in both appearances, label gone (lead capture in session data `b-028/lead-main-sidebar-dark.png`). Unselected rows are fine.
- Checked: 2026-12-21
- Sprint: 261221-strong-cherry · worker: 261221-misty-stream · attempt: 1 · model: claude-opus-5-5 · branch b-030
- Done: 2026-12-21 · evidence: cause: on macOS 27 the selected row's highlight is a black fill with a vibrant compositing matrix that `cacheDisplay` skips; fix `Sources/VibrantSnapshot.swift` (bakes the highlight matrix, applies label matrices to the backdrop), sidebar only (`Sources/App.swift:49-55`); lead viewed sprint session data `b-030/compare-after-real.png`: logos, colours, about in light and dark show the selected name on a grey highlight like the worker's real-window `screencapture -l` (dark pixels within 4 levels; light snapshot sidebar on white 255 vs real 242); page snapshots byte-equal to main (worker `cmp`); tests `Tests/VibrantSnapshotTests.swift`; merged b-030 (da85679), `./test.sh` 551 passed.
- Released: v1.9.0

### B-037 Add recordable shortcuts for more actions  `P3`
- Added: 2026-12-21 · source: Steff
- Done when: (1) after B-036, Settings › General lists recorders for Pause, Next colour scheme and Open Settings next to Hide desktop icons, each off (empty) by default; (2) each recorded combination works system-wide and shows in its menu item; (3) the same combination cannot be given to two actions (visible message); (4) tests cover storage and the duplicate check; README updated; `./test.sh` passes; General snapshots in light and dark reviewed.
- Notes: builds on B-036's recorder and `HotKey`; one Carbon hot key id per action.
- Promoted: 2026-12-21 · by: session 261221-deep-clay · confirmed: 2026-12-21 (Steff, in session)
- Sprint: 261221-strong-cherry · worker: 261221-jade-flint · attempt: 1 · model: claude-opus-5-5 · branch b-037
- Done: 2026-12-21 · evidence: (1) "Keyboard shortcuts" card with four recorders (`Sources/SettingsView.swift:844`), new ones unset by default and for older blobs (tests `Tests/ShortcutTests.swift:66`); lead viewed empty/all/duplicate snapshots light and dark in sprint session data `b-037/`; (2) lead, live on main build under the desktop lock with ⌃⌥⌘J/L/U seeded: menu showed J and U with ctrl-opt-cmd on Pause Animation and Settings…, L on the new Next Colour Scheme item; system-wide ⌃⌥⌘J ticked and unticked Pause Animation, ⌃⌥⌘L moved the scheme from Night to Day Cycle (wrap), ⌃⌥⌘U opened the Settings window; settings restored equal; one Carbon id per action (`Sources/Shortcut.swift:164`); (3) duplicate refused with a message naming the holder (`Sources/WallState.swift:73`, test `ShortcutTests.swift:125`, visible in `general-dup-*.png`); (4) README, ARCHITECTURE, CHANGELOG; merged b-037 (828162b), `./test.sh` 541 passed.
- Released: v1.9.0

### B-031 Show the pane name as the Settings window title from the first moment  `P3`
- Added: 2026-12-21 · source: sprint 261221-broad-puma, B-027 review
- Done when: launched with `-openSettings YES -settingsPane colors`, the real window's title reads "Colours" before any pane switch (a `screencapture -l` under the desktop lock), as it already does after a switch; `./test.sh` passes.
- Notes: the B-027 capture `1-colors-scrolled-before.png` (session data of 261221-broad-puma) shows the title "Dayshade" on the first pane until the user switches.
- Checked: 2026-12-21
- Sprint: 261221-strong-cherry · worker: 261221-eager-deer · attempt: 1 · model: claude-opus-5-5 · branch b-031
- Done: 2026-12-21 · evidence: worker live under the desktop lock: opened with `-openSettings YES -settingsPane colors`, kCGWindowName "Colours" before any switch, "About" after About Dayshade (same window id); lead viewed both captures (session 261221-eager-deer data `b031-open-colours.png`, `b031-after-about.png`), title bar reads Colours and About; `SettingsNavigator.windowTitle` (`Sources/SettingsNavigator.swift:18`), `Sources/App.swift:256`; README live-check scripts now pick windows by pid and subrole, checked live; merged b-031 (3faf3bd), `./test.sh` 512 passed.
- Released: v1.9.0

### B-032 Let Reset All Settings start from the time-zone place too  `P3`
- Added: 2026-12-21 · source: sprint 261221-broad-puma, B-029 worker question
- Done when: after Settings › General › Reset All Settings, the place is `ZonePlace.forZone(TimeZone.current.identifier)` as on a fresh install, not always Brussels; a test covers it; `./test.sh` passes.
- Notes: B-029 limited the time-zone place to fresh installs; Reset still uses `WallSettings()` (Brussels).
- Checked: 2026-12-21
- Sprint: 261221-strong-cherry · worker: 261221-high-leaf · attempt: 1 · model: claude-sonnet-5-5 · branch b-032
- Done: 2026-12-21 · evidence: Reset uses `WallSettings.fresh(zone: TimeZone.current.identifier)` (`Sources/SettingsView.swift:878`), the fresh-install path; tests in `Tests/ZonePlaceTests.swift` (current zone, New York, UTC gives Brussels); CHANGELOG Fixed line; merged b-032 (51398b6), `./test.sh` 505 passed. Not clicked live (one-line view change).
- Released: v1.9.0

### B-038 Open Settings › About from "About Dayshade" instead of the standard About panel  `P3`
- Added: 2026-12-21 · source: Steff
- Done when: (1) the menu's "About Dayshade" opens the Settings window on the About pane and brings it to front, also when Settings was already open on another pane, and selects About in the sidebar; (2) `NSApp.orderFrontStandardAboutPanel` is no longer called (`grep -r orderFrontStandardAboutPanel Sources` empty); version, credits and copyright the standard panel showed are in the About pane; (3) a `screencapture -l` under the desktop lock shows the About pane after clicking the menu item, once from closed and once from Settings open on Colours; README menu list updated; `./test.sh` passes.
- Notes: allowed by Apple's guidelines: the HIG's About-window advice is for the app menu, which a menu bar (accessory) app does not have, and Dayshade is not in the App Store. Today `showAbout()` in `Sources/App.swift` opens the standard panel.
- Promoted: 2026-12-21 · by: session 261221-deep-clay · confirmed: 2026-12-21 (Steff, in session)
- Sprint: 261221-strong-cherry · worker: 261221-proud-thistle · attempt: 1 · model: claude-opus-5-5 · branch b-038
- Done: 2026-12-21 · evidence: (1) lead, live on main build 130 under the desktop lock: "About Dayshade" clicked through System Events with Settings closed opened the window on About with About selected (`b038-from-closed.png`); launched with `-settingsPane colors` the same window (id unchanged) switched from Colours to About (`b038-before-colours.png`, `b038-from-colours.png`), all in sprint session data `lead-live/`; the window is ordered front but not key when the click comes from osascript; (2) `grep -r orderFrontStandardAboutPanel Sources` empty; About pane shows version, designer, © 2026 Steff Vanhaverbeke, licences; `SettingsNavigator` (Sources/SettingsNavigator.swift), tests `Tests/PaneTests.swift`; (3) README menu list; merged b-038 (1f1888a), `./test.sh` 460 passed.
- Released: v1.9.0

### B-036 Let the user choose their own keyboard shortcuts  `P2`
- Added: 2026-12-21 · source: Steff
- Done when: (1) Settings › General has a shortcut recorder for *Hide desktop icons* (today fixed at ⌃⌥⌘P), default ⌃⌥⌘P, with a clear button that leaves it unset; Esc while recording cancels and keeps the old value; (2) a recorded combination works system-wide through the existing Carbon `HotKey` (re-registered on change, no Accessibility permission) and the menu item shows it as its key equivalent; (3) a combination without ⌘, ⌃ or ⌥, or one `RegisterEventHotKey` refuses (e.g. held by another app), is rejected with a visible message and the old value stays registered; (4) the choice survives a restart, settings saved before this version load as ⌃⌥⌘P, a cleared shortcut stays cleared; tests cover encoding, display string and the load; (5) README updated; `./test.sh` passes; `-snapshotSettings -settingsPane general` in light and dark reviewed, plus a live check under the desktop lock that the recorded combination toggles the desktop icons.
- Notes: scope is the one shortcut that exists. More actions follow in B-037. Lead decision 2026-12-21 (sprint 261221-strong-cherry): the old ⌃⌥⌘P switch was opt-in and off by default, not fixed, so criteria (1) and (4) read: fresh installs unset (opt-in, as before); old settings with the switch on load as ⌃⌥⌘P, with it off or missing load unset. Nobody gets a global hot key they did not choose.
- Promoted: 2026-12-21 · by: session 261221-deep-clay · confirmed: 2026-12-21 (Steff, in session)
- Sprint: 261221-strong-cherry · worker: 261221-silver-wren · attempt: 1 · model: claude-opus-5-5 · branch b-036
- Done: 2026-12-21 · evidence: (1) recorder in General (`Sources/SettingsView.swift` ShortcutRecorder), lead viewed light/dark snapshots unset (hint) and set (⌃⌥⌘P with ✕) in sprint session data `b-036/`; (2) lead, live on main build under the desktop lock: settings seeded with ⌃⌥⌘K, the menu item showed K with ctrl-opt-cmd (AXMenuItemCmdModifiers 6); a system-wide ⌃⌥⌘K from System Events ticked Hide Desktop Icons and a second press unticked it; settings restored byte-equal by parsed export; (3) rejection of no-modifier and refused combinations unit-tested (`Tests/ShortcutTests.swift`), not tried live; (4) load rule per the lead decision: old switch on gives ⌃⌥⌘P, off or missing gives unset, fresh installs unset (`Sources/Settings.swift:111,161`), tests in ShortcutTests; (5) README, ARCHITECTURE, CHANGELOG; merged b-036 (0349543), `./test.sh` 502 passed.
- Released: v1.9.0

### B-033 Make the automatic update check opt-in, off by default  `P2`
- Added: 2026-12-21 · source: Steff
- Done when: (1) `WallSettings.checkForUpdates` defaults to false for fresh installs and for every settings blob saved before this version, including ones holding `true`; the switch-off runs once (a stored marker, e.g. a settings version field), so a user who turns it on afterwards keeps it on across restarts; tests cover all three cases; (2) with it off, `checkIfDue(automatic: false)` sends no request (a test through UpdateCheck's network seam counts zero requests) and a normal launch without `-simulatedLatestVersion` opens no connection to api.github.com (checked with `nettop -p <pid>` or `lsof -i -p <pid>` for 30 s after launch); "Check for Updates…" still sends exactly one request and shows its answer; (3) the Settings toggle text says it is off until turned on; README's Settings and "Update check" sections say off by default; CHANGELOG Unreleased notes the change and that existing users are switched off once; (4) `./test.sh` passes.
- Notes: Dayshade never installs anything; "automatic updates" here is the daily check from B-020. Existing users are switched off too (Steff, 2026-12-21): saved settings from before this change load with the check off, once; a test covers it.
- Promoted: 2026-12-21 · by: session 261221-deep-clay · confirmed: 2026-12-21 (Steff, in session)
- Sprint: 261221-strong-cherry · worker: 261221-windy-willow · attempt: 1 · model: claude-sonnet-5-5 · branch b-033
- Done: 2026-12-21 · evidence: (1) default false and a `schemaVersion` marker (`Sources/Settings.swift:115-118`); blobs without it load with the check off once (`Settings.swift:150-152`); tests `Tests/UpdateCheckTests.swift:143-162` cover fresh, old blob holding true, and on-after-switch kept over two restarts; (2) zero-request and one-request tests through the network seam green; worker's live launch under the desktop lock with an old blob holding true showed 0 sockets by `lsof -i` over 30 s (worker evidence, not re-run by the lead); (3) toggle text `SettingsView.swift:801`, README Updates and Update check, CHANGELOG Changed line; (4) lead merged b-033 (76e70b7), `./test.sh` 462 passed. Follow-up: Reset All Settings also gives off (consistent).
- Released: v1.9.0

### B-029 Pick the user's place from the time zone on first launch instead of Brussels  `P3`
- Added: 2026-12-21 · source: B-022 test on macOS 15; Steff chose the time zone (2026-12-21)
- Done when:
  1. A fresh install (no `settings.v1`) starts with a manual place derived from `TimeZone.current` (the zone's main city, its country, and its coordinates), not Brussels, and the sun and colours use those coordinates.
  2. Unchanged: existing saved settings, including ones written before this change, keep their place exactly; a test decodes a saved settings blob and checks the place is not replaced.
  3. The mapping is a pure function of a zone identifier outside the views; `Tests/` covers at least Europe/Brussels, Europe/London, America/New_York, Asia/Tokyo, Australia/Sydney, and an unknown zone (and `UTC`/`GMT`) falling back to Brussels.
  4. No network and no location prompt; the user can still switch to "Use my location" or search.
  5. Checked under the desktop lock: with the defaults domain backed up and emptied, `TZ=America/New_York` launch shows "New York" in Settings › Colours › Time of day (a `-snapshotSettings` of Colours and a `screencapture -l` of the real window); defaults restored afterwards; the lead reviews the pictures on Opus. README mentions the default.
  6. `./build.sh` 0 warnings, `./test.sh` passes.
- Notes: `Sources/Settings.swift:103-105` defaults to Brussels; macOS ships no zone-to-coordinate table, so a small built-in table of zone main cities is expected.
- Sharpened: 2026-12-21 by sprint 261221-broad-puma
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: (1) `WallSettings.load()` uses `fresh(zone:)` only when `settings.v1` is absent (`Sources/Settings.swift:118-136`); lead saw the real window launched under `TZ=America/New_York` with an empty domain show "New York, United States 40.71°, -74.01°", sunrise 7:18 and sunset 16:32 (New York's for today); (2) tests keep a saved Ghent place and keep Brussels for an old blob without a place; Steff's own domain read back after the run as Herzele, auto; (3) `Sources/ZonePlace.swift`, 243 zones, lead checked every coordinate falls in its region; tests cover the named zones, UTC, GMT, Etc and unknown; (4) no network or location API in the change, location and search tests unchanged; (5) snapshot and real-window pictures in sprint session data `b-029/`, README Time of day line; (6) after merge `./build.sh` 0 warnings, `./test.sh` 455/455 · commit 66606f2, merge 3fe407f
- Released: v1.8.0

### B-027 Open each Settings pane at its top  `P2`
- Added: 2026-12-21 · source: B-022 test on macOS 15
- Done when:
  1. After scrolling a pane's cards to the bottom, selecting another pane shows that pane from its first card; checked for Colours->Logos, Logos->General and General->Colours with a `screencapture -l` of the real Settings window before and after each switch (six captures), taken under the desktop lock; the lead reviews them on Opus.
  2. Unchanged: the pinned preview card above the cards keeps its place and does not reload or flash on a switch, and scrolling within one pane still works.
  3. `./build.sh` 0 warnings, `./test.sh` passes.
- Notes: `Sources/SettingsView.swift:64` shares one ScrollView across panes; `.id(pane)` on the ScrollView or a `ScrollViewReader` reset.
- Sharpened: 2026-12-21 by sprint 261221-broad-puma
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: (1) lead reviewed six real-window captures (worker run under the desktop lock): Colours, Logos and General scrolled down, then Logos, General and Colours each shown from the first card (Logos, Startup and menu bar, Appearance); (2) preview card in the same place in all six, sits outside the `.id(pane)` scope (`Sources/SettingsView.swift:83-85`), in-pane scroll read back 1; (3) after merge `./build.sh` 0 warnings, `./test.sh` 206/206 · commit d4a1a18, merge 371ac7f
- Released: v1.8.0

### B-028 Spell the Colours pane the British way  `P3`
- Added: 2026-12-21 · source: B-022 test on macOS 15
- Done when:
  1. The sidebar item and the window title read "Colours"; `Pane.rawValue` stays `colors`, so nothing saved or scripted changes.
  2. `-settingsPane colors` still opens that pane and `-settingsPane colours` does too; covered by a test in `Tests/`.
  3. `grep -rnw -e Colors -e Color Sources README.md website docs` finds no user-facing English text left (code identifiers and the scheme file's `"colors"` key stay); README line about "the Colors pane" reads "Colours".
  4. `-snapshotSettings` of the Colours pane and `-snapshotSidebar YES`, light and dark, show "Colours"; the lead reviews them on Opus.
  5. `./build.sh` 0 warnings, `./test.sh` passes.
- Notes: `Pane.title` is `rawValue.capitalized` (`Sources/SettingsView.swift:9`); pane read from defaults key `settingsPane` at line 37.
- Sharpened: 2026-12-21 by sprint 261221-broad-puma
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: (1) `Pane.title` gives "Colours" (`Sources/SettingsView.swift:9`), rawValue `colors`, test; (2) `Pane.parse` accepts `colours` (`:11-14`), `Tests/PaneTests.swift` 7 checks; lead snapshot with `-settingsPane colours` selects Colours; (3) grep leaves only `Color` type identifiers, README:179 "Colours pane"; (4) lead saw "Colours" in sidebar snapshots light and dark (selected-row black block is on main too, filed as B-030); (5) after merge `./build.sh` 0 warnings, `./test.sh` 206/206 · commit 4d26350, merge 11cbebe
- Released: v1.8.0

### B-022 Test the downloaded app on macOS 15 and on a Mac that never had Dayshade  `P2`
- Added: 2026-12-21 · source: readiness review, session 261221-lean-bamboo
- Done when: on a Mac (or VM) with macOS 15 and no Dayshade settings, the B-018 download opens after the normal first-open dialog, the wallpaper draws, the menu bar icon shows, location and manual place work, Settings opens on every pane; findings filed as items.
- Notes: only tested on the Mac Studio, macOS 27.0.1, so far.
- Promoted: 2026-12-21 · by: 261221-lean-bamboo
- Done when (sharpened 2026-12-21): in a Tart VM of macOS 15 (ghcr.io/cirruslabs/macos-sequoia-vanilla, TART_HOME on Small Beast SSD) with no Dayshade settings: (1) `Dayshade.dmg` from `releases/latest/download` with quarantine set passes `spctl` and `stapler validate`, (2) opening the app from /Applications shows only the standard first-open confirmation (screenshot), (3) wallpaper draws and the menu bar icon shows (screenshot), (4) a manual place is chosen and shown, (5) Settings opens on every pane (one screenshot each), (6) location prompt behaviour noted (VM has no real location); findings filed as items; the lead reviews the screenshots on Opus; VM deleted after.
- Started: 2026-12-21
- Sprint: 261221-sharp-gem · worker: 261221-sunny-robin · attempt: 1 · model: claude-opus-5-5
- Done: 2026-12-21 · evidence: Tart VM macOS 15.7.7, clean: (1) quarantined DMG from `releases/latest/download` passes spctl "Notarized Developer ID" and stapler validate, app 1.7.0 (90); (2) lead saw on Opus the standard first-open dialog only ("Apple checked it…"; Gatekeeper re-enabled in the image first); (3) wallpaper with logo and sun icon in the menu bar; (4) manual place Ghent chosen and shown; automatic location reports Location Services off, as the VM has them off; (5) all five panes open, About 1.7.0; (6) findings filed as B-027, B-028, B-029; (7) clone deleted, base image kept on Small Beast SSD. Report and screenshots in session 261221-sharp-gem data/b-022 · commit none (test only)
- Changelog: none, internal

### B-012 Make the sidebar snapshot readable in dark mode  `P3`
- Added: 2026-12-21 · source: sprint 261221-long-heron, review of B-010
- Done when: `-snapshotSettings out.png -settingsPane about -forceAppearance dark -snapshotSidebar YES` saves a sidebar with every pane name readable and the selected row showing its name, like the real window; light output is unchanged; the lead reviews both images.
- Notes: `Sources/App.swift` snapshot branch caches the sidebar's document view off screen; in dark the labels render black and the selected row blank, likely because vibrancy is not drawn by `cacheDisplay`. Capturing the real window with `screencapture -l` is the alternative.
- Done when (sharpened 2026-12-21, sprint 261221-sharp-gem):
  1. Dark sidebar snapshot: every pane name readable, the selected row shows name and highlight like the real window; compared side by side with a `screencapture -l` of the real Settings window in dark (taken under the desktop lock).
  2. Light sidebar snapshot looks the same as before the change (lead compares old and new images).
  3. `-snapshotSettings` page output (no `-snapshotSidebar`) unchanged in both appearances.
  4. `./build.sh` 0 warnings, `./test.sh` passes.
- Changelog: none, internal
- Promoted: 2026-12-21 · by: 261221-long-heron
- Started: 2026-12-21
- Sprint: 261221-sharp-gem · worker: 261221-wise-swan · attempt: 1 · model: claude-opus-5-5
- Done: 2026-12-21 · evidence: (1) cause: sidebar labels draw black and rely on the window server's `vibrantColorMatrix` filter, which `cacheDisplay` skips; `Sources/App.swift` snapshot branch applies each filter's matrix to the cached pixels; lead compared after-sidebar-dark with a `screencapture -l` of the real dark window on Opus: all names white, About selected blue with white text (real window adds a faint glass tint); (2) light sidebar byte-equal before and after (cmp, lead); (3) about and general page snapshots byte-equal in light and dark (cmp, lead); (4) after merge `./build.sh` 0 warnings, `./test.sh` 199/199, dark sidebar from main byte-equal to the worker's · commit acf22ee, merge on main
- Released: v1.7.0

### B-020 Tell the user in the app when a newer version is out  `P2`
- Added: 2026-12-21 · source: Steff (decision: update notice in the app)
- Done when:
  1. At most once a day, and on "Check for Updates…" in the menu, the app asks the GitHub API for the latest release; nothing else is sent, and failures stay silent.
  2. When the latest version is newer (semantic comparison, tested in `Tests/`), the menu shows "Update to x.y.z available…" and Settings › About shows the same with a button that opens the release page; no automatic install.
  3. Settings › General has "Check for updates automatically", on by default; README says what is requested and why.
  4. `./test.sh` passes; checked by running a build whose version is lower than the latest release.
- Done when (sharpened 2026-12-21, sprint 261221-sharp-gem):
  1. Version parsing, comparison (tags `v1.6.0`, `1.6`, `1.6.0-beta.1` lower than `1.6.0`, malformed gives no notice) and the once-a-day decision live in a type outside the views; `Tests/UpdateCheckTests.swift` covers them; the network sits behind a seam like `LocationBackend`.
  2. One GET to `https://api.github.com/repos/CoachSteff/dayshade/releases/latest` with a `User-Agent: Dayshade/<version>` header and a timeout; no other data sent; failure, non-200 and bad JSON change nothing visible; the last-check time is stored in user defaults.
  3. Menu: "Check for Updates…" item; when newer, an "Update to x.y.z available…" item opening the release page (`html_url`). About pane shows the same line with a button. No download or install.
  4. General pane toggle "Check for updates automatically", default on, stored in `WallSettings` (older saved settings load with it on); off stops the daily check, the menu item still works.
  5. Launch arguments `-simulatedAppVersion 1.5.0` and `-simulatedLatestVersion 9.9.9` (no network) exist for checks, listed in the README table; README says what is requested and why.
  6. `-snapshotSettings` of About (with an update shown) and General in light and dark, and a `screencapture -l` of the open menu under the desktop lock; the lead reviews them on Opus. One real run with `-simulatedAppVersion 1.5.0` against the live API shows "Update to 1.6.0 available…".
  7. `./build.sh` 0 warnings, `./test.sh` passes.
- Promoted: 2026-12-21 · by: 261221-lean-bamboo
- Started: 2026-12-21
- Sprint: 261221-sharp-gem · worker: 261221-fleet-slate · attempt: 1 · model: claude-opus-5-5
- Done: 2026-12-21 · evidence: (1) `Sources/UpdateCheck.swift` (AppVersion, UpdateCheck.isDue, UpdateBackend seam), `Tests/UpdateCheckTests.swift`; (2) one GET with User-Agent and 15 s timeout, ephemeral session, failures give no notice (read in the diff); (3) lead saw the live-API menu capture with "Update to 1.6.0 available…" (run as 1.5.0) and the About card with View Release on Opus; (4) General "Check for updates automatically" on, `WallSettings.checkForUpdates` default true, old settings load with it on (tests); (5) README "Update check" section and the two launch arguments; (6) About light/dark with and without update, General light/dark, menu captures under the desktop lock, defaults restored; (7) after merge `./build.sh` 0 warnings, `./test.sh` 199/199 · commit f3990fb, merge on main
- Notes: a manual "Check for Updates…" reports "Could not check" in an alert; only the automatic check is silent on failure (accepted by the lead).
- Released: v1.7.0

### B-023 Give the website the full "Designed by CoachSteff" signature  `P2`
- Added: 2026-12-21 · source: Steff
- Done when:
  1. The footer's last item is the signature copied from designed-by-coachsteff `components/html/designed-by.html` (mark, words and link to https://coachsteff.live together, ink not accent, "Designed by CoachSteff" in English), replacing today's words-only line.
  2. Above the footer a signature block in the style of the design system's About card: the CoachSteff wordmark, "Designed by CoachSteff" as heading, the sentence "Dayshade is designed and built by Steff Vanhaverbeke, aka CoachSteff, who builds tools with AI and teaches others to do the same.", and a pill link "Visit coachsteff.live".
  3. Both follow light and dark (mark in ink, wordmark masked to text colour); Dayshade's own colours stay (DESIGN_RULES rule 12); no third-party requests; renders reviewed in light, dark and at 390 px; deployed, live equals `website/`.
- Done when (sharpened 2026-12-21, sprint 261221-sharp-gem):
  1. Footer's last child is the `.designed-by` link from designed-by-coachsteff `components/html/designed-by.html`, its `<svg>` path identical to the snippet (a diff of the two `d` attributes is empty); the old words-only `<p>` is gone.
  2. The existing maker section (`#maker-title`) is the About-card signature block: wordmark from `assets/brand/coachsteff-mark.svg` (copied into `website/img/`), heading, the exact sentence from criterion 2 above, and a pill link "Visit coachsteff.live" to https://coachsteff.live.
  3. Mark and wordmark take the text colour (`currentColor` / CSS `mask-image`), never the accent; Dayshade's colour tokens unchanged (`git diff` of `style.css` touches no existing colour value).
  4. No third-party request: every `src`, `href` of stylesheets and `url()` in `website/` is relative, except plain links.
  5. Playwright renders (`playwright screenshot --channel=chrome --color-scheme=light|dark`) at 1280 px light, 1280 px dark and 390 px; the lead reviews all three.
  6. Deployed with `tools/deploy-website.sh`, which passes (live equals `website/`): only with Steff's grant for this sprint.
- Notes: rules in designed-by-coachsteff `ai-context/DESIGN_RULES.md` section 7; wordmark is `assets/brand/coachsteff-mark.svg` there. Copy the mark, never retype it.
- Promoted: 2026-12-21 · by: 261221-lean-bamboo
- Started: 2026-12-21
- Sprint: 261221-sharp-gem · worker: 261221-focal-orbit · attempt: 1 · model: claude-sonnet-5-5
- Review: 2026-12-21 lead checked (1)-(5): footer `.designed-by` last, svg path equal to the snippet; mark file byte-equal to designed-by-coachsteff; sentence and pill link; renders over http at 1280 light/dark and 390 show mark and wordmark in ink; no remote src/url(); `./test.sh` 134/134 after merge. (6) deployed under Steff's grant with `tools/deploy-website.sh`: live in step, live page has the `.designed-by` link, `img/coachsteff-mark.svg` 200.
- Done: 2026-12-21 · evidence: see Review line · commit 4b2ee0b, merge b787e2f
- Released: v1.7.0

### B-019 Offer the download on the website, with build from source for developers  `P1`
- Added: 2026-12-21 · source: Steff (decision: both)
- Done: 2026-12-21 · evidence: (1) hero primary "Download for Mac" and Install section's download point at `releases/latest/download/Dayshade.dmg` (200), with macOS 15, Apple silicon and the first-open dialog explained; version shown by the release pill rather than hard-coded; (2) "Build it yourself" below for developers, "no download yet" gone; (3) README Install leads with the download; renders reviewed at 1280 px light and dark and 390 px; `tools/deploy-website.sh` deployed and verified live equals `website/`, v1.6.0 and the download link present · commit 0a745ba

### B-018 Release 1.6.0 with the notarized app as a download  `P1`
- Added: 2026-12-21 · source: Steff (readiness review); DMG as default per Steff
- Done: 2026-12-21 · evidence: (1) `build.sh` 1.6.0, badges regenerated, `./test.sh` 134/134 and in step, CHANGELOG 1.6.0; (2) `./build.sh release` makes a DMG with the app and an Applications link, signed, notarized ("Accepted"), stapled, `spctl` open "Notarized Developer ID"; (3) tag v1.6.0 and release with `Dayshade.dmg`, `Dayshade-1.6.0.dmg`, `Dayshade-1.6.0.zip`; (4) curl of `releases/latest/download/Dayshade.dmg` 200, same bytes as the build, quarantined: `stapler validate` and `spctl` pass on DMG and the app inside, version 1.6.0 · commit release: v1.6.0
- Released: v1.6.0

### B-021 Replace the website hero's placeholder with a clean desktop mock-up  `P2`
- Added: 2026-12-21 · source: readiness review; Steff chose a mock-up over her real screenshot
- Done: 2026-12-21 · evidence: HTML menu bar over the render (Apple logo, Finder menus; Dayshade sun, Wi-Fi, battery, Control Centre, time; no Dock), 12:30 light and 21:30 dark, scales via container units, menus fold at narrow widths; reviewed at 1280 px light and dark and 390 px, and live in light; placeholder comment gone (0 on the live page); rsync checksum dry run lists nothing, `/` 200 · commit 026b107

- Released: v1.6.0
### B-017 Show the README's badges as pills on the website, kept in step  `P2`
- Added: 2026-12-21 · source: Steff
- Done: 2026-12-21 · evidence: (1) nine pills under the hero buttons with the README's links (GitHub URLs on the site), plain HTML/CSS with inline Simple Icons, no third-party requests; renders reviewed locally and live in light, dark and at 390 px; (2) `swift tools/badges.swift` regenerates the README block byte for byte and writes the site block, version from `build.sh`; (3) `./test.sh` 134/134 plus "Badges in step"; exits 1 with VERSION changed to 9.9.9; (4) rsync deploy, checksum dry run lists nothing, `/` and `style.css` answer 200, live page has 9 pills and v1.5.0 · commit 727a66d
- Notes: restyled the same day at Steff's request into quiet outlined chips in the site's design language (commit 2ba6eea), redeployed, live matches `website/`, reviewed live in dark.

- Released: v1.6.0
### B-015 Install Dayshade on the Mac Studio for human testing  `P2`
- Added: 2026-12-21 · source: Steff
- Done: 2026-12-21 · evidence: `~/Applications/Dayshade.app` 1.5.0 (61), same CDHash as the release build, `spctl` "Notarized Developer ID", `stapler validate` passes; Steff confirmed the sun icon shows in the menu bar, the app works and the location prompt works · commit a86ea14
- Changelog: none, internal

### B-014 Ship Dayshade signed with Developer ID and notarized  `P2`
- Added: 2026-12-21 · source: Steff
- Done: 2026-12-21 · evidence: (1) `./build.sh release` signs with "Developer ID Application: CS Workx (BE) (D285U6J897)", flags=0x10000(runtime), secure timestamp, location entitlement; `codesign --verify --deep --strict` passes; (2) notarytool submissions 790a5d23… and the install build both "Accepted", log has no issues; `stapler validate` passes; (3) `spctl` "accepted, source=Notarized Developer ID"; (4) quarantined copy of the zip opened through Launch Services shows only the standard "Apple checked it for malicious software and none was detected" confirmation, launches, and switching to "Use my location" brings up the location prompt with the app's text; (5) README "Release build", AGENTS.md pointer, plain `./build.sh` still ad hoc, `./test.sh` 134/134 · commit a86ea14
- Notes: notary credentials are the keychain profile `cs-workx-notary`, made from the App Store Connect API key superslide already uses. Attaching the zip to a GitHub release is the release skill's step.

- Released: v1.6.0
### B-013 Bring the website up to date with v1.5.0 and fully light/dark  `P2`
- Added: 2026-12-21 · source: Steff, session 261221-long-heron
- Done when:
  1. The two Settings screenshots exist in a light and a dark version made from the v1.5.0 build, and the page shows the light one in light mode and the dark one in dark mode (`<picture>` with `prefers-color-scheme`).
  2. The page text mentions v1.5.0's keyboard and VoiceOver placement; nothing on it contradicts the app.
  3. Rendered with Playwright `--color-scheme light` and `dark`, every section follows the scheme; the lead reviews both renders.
  4. The live files at dayshade.coachsteff.live equal `website/` (rsync checksum dry run lists nothing) and the page answers 200.
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: (1) four WebP pictures from the 1.5.0 build at 2x (`-snapshotScale 2`), in `<picture>` with `prefers-color-scheme`; (2) feature card and Logos caption mention keyboard and VoiceOver placement; (3) lead reviewed Playwright renders with colour scheme light and dark, locally and live: header, hero, cards, Settings pictures, install and footer all follow the scheme; (4) deployed with rsync; checksum dry run lists nothing, `/` and the four pictures answer 200, the old pictures 404 · commit 70a51f5
- Released: v1.6.0
### B-010 Add an About pane to Settings with the "Designed by CoachSteff" signature  `P2`
- Added: 2026-12-20 · source: Steff, session 261220-windy-puma
- Done when (original):
  1. `Pane` gains an `about` case, last in the sidebar, with its own symbol and tint; selecting it shows the app name, icon, version and build read from the bundle (no hard-coded version).
  2. The pane carries the same facts as `showAbout()` in `Sources/App.swift` (tagline, "Designed by CoachSteff", copyright, AGPL and CC BY-SA licences, logo exclusion, website and source links as clickable links) from one shared source, so the menu's About panel and the pane cannot drift.
  3. Signature and layout follow the Swift/macOS guidance of designed-by-coachsteff (its B-019) once that exists; until then they match the footer of dayshade.coachsteff.live in wording and link targets.
  4. `-snapshotSettings` renders the About pane in light and dark mode and the shots are checked.
  5. `./build.sh` and `./test.sh` pass with no new warnings.
- Done when (sharpened 2026-12-21, sprint 261221-long-heron):
  1. `Pane.about`, last in the sidebar, own symbol and tint; name, icon, version and build read from the bundle; no hard-coded version string in Swift.
  2. Pane and `showAbout()` read one shared source (tagline, signature, copyright, AGPL and CC BY-SA text, logo exclusion, website and source links); `Tests/AboutTests.swift` checks each fact and that version and build come from the dictionary passed in.
  3. Designed-by-coachsteff B-019 still open (checked 2026-12-21), so wording and links match the website footer: CoachSteff -> https://coachsteff.live, website, GitHub source, LICENSE, LICENSE-DOCS.
  4. `-snapshotSettings -settingsPane about -forceAppearance light|dark` and the general pane captured; the lead reviews the images on Opus.
  5. `./build.sh` 0 warnings (baseline 0), `./test.sh` passes.
- Notes: depends on designed-by-coachsteff B-019 for criterion 3; the menu's About panel already exists at `Sources/App.swift:222`.
- Promoted: 2026-12-20 · by: 261220-windy-puma
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: (1) `Pane.about` last, symbol info.circle.fill, amber tint; lead's capture of the real Settings window (`screencapture -l`, light) shows About last and "Version 1.4.1 (53)" read from the bundle; no version literal in `Sources/`; (2) `Sources/AboutInfo.swift` feeds `AboutPane` and `showAbout()` (credits text unchanged); `Tests/AboutTests.swift`; (3) links equal the website footer targets, asserted in the tests; (4) lead reviewed on Opus the about pane from main in light and dark (snapshot) and the real window in light: nothing clipped, links in link colour, readable; the new `-snapshotSidebar` capture is unreadable in dark, a capture fault, not the app (B-012); (5) `./test.sh` 134 passed, 0 failed and `./build.sh` 0 warnings on main after merge · commit 1226a4c, merge d2a9d37
- Released: v1.5.0

### B-011 Document how agents check the running app without a mouse  `P3`
- Added: 2026-12-20 · source: sprint 261220-calm-glade (B-004's worker could not do its live check; the lead did it with UI scripting)
- Done when (original): the README testing section describes, under the desktop lock with a `defaults export`/`import` round trip, how to (a) open Settings on a pane (`-openSettings YES -settingsPane colors`), (b) find and press Settings controls with System Events, (c) capture only Dayshade's windows with `screencapture -l <window id>`, never the full screen; and following it reproduces B-004's four checks (slider and Now, in Settings and on the desktop).
- Done when (sharpened 2026-12-21, sprint 261221-long-heron):
  1. The README testing section describes, in order: take the desktop lock, `defaults export`, (a) open Settings on a pane by launch arguments, (b) press controls and move the slider with System Events (osascript example), (c) capture only Dayshade's windows with `screencapture -l` and the command that finds the id, `defaults import`, quit, release the lock; and says never to capture the full screen.
  2. Following it literally on the branch build reproduces B-004's four checks (slider and Now, Settings and desktop) at a daylight hour, with four window captures; the lead reviews them on Opus.
  3. Defaults after the run equal the backup (diff of exports); no started instance left running.
  4. `./build.sh` 0 warnings, `./test.sh` passes; no Swift source changed.
- Notes: pick an hour in daylight for colour checks; in December 06:30 and 18:00 both render night colours. Accessibility names of SwiftUI buttons are empty, so controls are found by order.
- Promoted: 2026-12-20 · by: 261220-calm-glade
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: (1) README 'Checking the running app without a mouse' (lock, export, `-openSettings` launch, System Events script, window-id finder and `screencapture -l`, quit, delete-then-import restore, parsed comparison, unlock) and the `-openSettings` row, read by the lead; (2) worker ran the README blocks literally under the lock; lead reviewed the four captures on Opus: Settings and wallpaper window only, dawn colours at Now and midday colours at 13:00 in both; the restore step was corrected after the lead found `defaults import` keeps added keys; (3) domain empty before and after, no instance left (worker), and the lead's own run with the same restore compared equal; (4) README only, `./test.sh` 111 passed, 0 failed and `./build.sh` 0 warnings on main after merge · commit c205c28, merge db2d853
- Changelog: none, internal
- Released: v1.5.0

### B-007 Make logo and bar placement usable without a mouse  `P2`
- Added: 2026-12-20 · source: app review, session 261220-fluid-heron
- Done when (original): keyboard-only and VoiceOver users can select, precisely move, and resize a logo or custom bar within the same 24 × 16 bounds as dragging, and identify the current position and size; system-following bars remain read-only for placement.
- Done when (sharpened 2026-12-21, sprint 261221-long-heron):
  1. Move and resize clamping lives outside the views, shared by drag and keyboard; `Tests/GridPlacementTests.swift` covers all four edges, grid-edge and minimum-size resize, and a locked zone left unchanged.
  2. Keyboard only: logo and custom-bar rows reachable and selectable (Tab with Full Keyboard Access, Space/Return); with the grid focused, arrows move one cell and a documented modifier plus arrows resizes one cell, within 24 x 16.
  3. VoiceOver: label with the name, value with position and size, named move and resize actions; a system-following bar reads "follows the system" and has no such actions.
  4. Drag and snap presets unchanged; existing tests pass.
  5. `-snapshotSettings` of the logos and bars panes in light and dark; the lead reviews the images on Opus.
  6. README says how to move and resize with the keyboard.
  7. `./build.sh` 0 warnings (baseline 0), `./test.sh` passes.
- Notes: `Sources/GridPicker.swift` provides drag gestures and snap presets but no equivalent precise move or resize control; Settings rows use tap gestures for selection.
- Promoted: 2026-12-20 · by: 261220-fluid-heron
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: (1) `Sources/GridPlacement.swift` used by drag, snap, keys and actions; `Tests/GridPlacementTests.swift` edges, resize limits, locked and ghost zones; (2)(3) lead's live check of the b-007 build under the desktop lock, defaults restored and compared equal: the grid exposes label "CoachSteff, placement grid", value "column 10, row 7, 6 by 4 cells" and 8 named actions; Move right action, then Right, Down, Left, Up each move one cell, Shift-arrows resize one cell, 30x Left/Up stop at column 1 and row 1, 30x Shift-Right stops at 24 wide and Shift-Left at 1; the row Button for Tab/Space and the locked bar's "follows the system" with no actions checked in code and unit test only (no bars in the saved settings); (4) drag and snap call the shared maths, earlier tests pass; (5) lead reviewed /tmp/b007-{logos,bars}-{light,dark}.png on Opus: grid, hint, selection visible, nothing clipped; (6) README.md:96; (7) `./test.sh` 111 passed, 0 failed and `./build.sh` 0 warnings on main after merge · commit 1f0829e, merge 50f319e
- Released: v1.5.0

### B-008 Release display observers when wallpaper windows are rebuilt  `P3`
- Added: 2026-12-20 · source: app review, session 261220-fluid-heron
- Done when (original): repeated display connect/disconnect and layout changes leave one occlusion observer per current wallpaper window and none for retired windows; current windows still pause and resume as visibility changes.
- Done when (sharpened 2026-12-21, sprint 261221-long-heron):
  1. Observer tokens are kept per window and removed on rebuild and at termination; retired panels are closed.
  2. `Tests/WindowObserversTests.swift` rebuilds 2 -> 1 -> 3 -> 3 windows and checks the live observer count equals the window count each time; a retired window's notification no longer reaches a handler, a current one's does.
  3. `buildWindows()` uses that type; occlusion still sets visibility for current windows.
  4. `./build.sh` 0 warnings (baseline 0), `./test.sh` passes.
- Notes: `Sources/App.swift`, `buildWindows` registers block-based occlusion observers that capture per-display state but discards the tokens when window sets are replaced.
- Promoted: 2026-12-20 · by: 261220-fluid-heron
- Started: 2026-12-21
- Done: 2026-12-21 · evidence: (1) `Sources/WindowObservers.swift` keeps one token per window; `buildWindows` removes them and closes retired panels, `applicationWillTerminate` removes them (read in the diff); (2) `Tests/WindowObserversTests.swift` 2 -> 1 -> 3 -> 3 counts, retired windows get no delivery, current ones do; `./test.sh` 88 passed, 0 failed on main after merge; (3) `buildWindows` calls `occlusionObservers.observe` with the unchanged handler; (4) `./build.sh` 0 warnings · commit ee3da2a, merge 132236f
- Released: v1.5.0

### B-006 Report render command errors without crashing or launching the app  `P2`
- Added: 2026-12-20 · source: app review, session 261220-fluid-heron
- Done when (original): missing output, malformed or non-positive dimensions, and an unwritable destination produce actionable stderr and a non-zero exit without showing windows or crashing; a valid 640 × 400 render exits zero and writes a PNG of that size.
- Done when (sharpened 2026-12-20, sprint 261220-calm-glade):
  1. `--render` with no path, or a path that is another flag, prints usage to stderr and exits 2 without opening a window.
  2. `--size` values `abc`, `640`, `640x`, `0x400`, `-5x400` and `640x400x3` each print a clear stderr message and exit 2.
  3. An unwritable destination (`/nonexistent/dir/out.png`) prints the path and error to stderr and exits 1, not a crash.
  4. `--render /tmp/ds.png --size 640x400` exits 0 and `sips -g pixelWidth -g pixelHeight` reports 640 and 400.
  5. Argument parsing lives outside `main.swift` and `./test.sh` covers the cases above; `./build.sh` passes with no new warnings.
- Notes: `Sources/main.swift` falls through to normal launch if `--render` lacks a path, indexes dimensions unchecked, and force-tries the output write.
- Promoted: 2026-12-20 · by: 261220-fluid-heron
- Started: 2026-12-20
- Done: 2026-12-20 · evidence: lead ran each case on the b-006 build with a 5 s guard: (1) `--render` and `--render --dark` exit 2 with usage, no process left; (2) `--size` abc, 640, 640x, 0x400, -5x400, 640x400x3 each exit 2 with a message; (3) `/nonexistent/dir/out.png` exits 1 naming the path, no crash report; (4) `--size 640x400` exits 0, sips 640 × 400, rechecked on main after merge; (5) `Sources/RenderArguments.swift`, `./test.sh` 79 passed, 0 failed on main, `./build.sh` 0 warnings · commit c01231b, merge a68e520
- Released: v1.4.1

### B-003 Keep the selected location when an older request finishes  `P1`
- Added: 2026-12-20 · source: app review, session 261220-fluid-heron
- Done when (original): delayed automatic fixes, reverse lookups, and errors cannot overwrite a manually chosen place or its UI state; with two overlapping searches only the newest updates results, the spinner, or the message. Verify with out-of-order callback tests.
- Done when (sharpened 2026-12-20, sprint 261220-calm-glade):
  1. `LocationService` invalidates in-flight work on a mode change, a manual choice and every new search; a stale fix, reverse lookup, search result or error changes nothing (coordinate, place name, results, spinner, message).
  2. Core Location and geocoding sit behind a seam, so `./test.sh` drives out-of-order callbacks: a fix after a manual choice, a reverse lookup after a manual choice, an error after a manual choice, and two overlapping searches where the first finishes last. Each keeps the manual place or the newest search only.
  3. `TimeCard.modeBinding` switches through that invalidation.
  4. `./build.sh` passes with no new warnings.
- Notes: `Sources/Location.swift` and `TimeCard.modeBinding` do not invalidate in-flight work when the user changes modes or searches again.
- Promoted: 2026-12-20 · by: 261220-fluid-heron
- Started: 2026-12-20
- Done: 2026-12-20 · evidence: (1) generation token in `LocationService`, bumped by `setMode`, `choose` and every `search`; stale fixes and errors gated by `wantsFix`; (2) `LocationBackend` seam, `Tests/LocationTests.swift` drives fix, reverse lookup and error after a manual choice and overlapping searches in both orders; `./test.sh` 50 passed, 0 failed on main after merge; (3) `TimeCard.modeBinding` calls `location.setMode`; (4) `./build.sh` 0 warnings (baseline 2, both were in the rewritten location code) · commit dc96f68, merge 9273c62
- Released: v1.4.1

### B-005 Reject invalid colours instead of silently changing imported schemes  `P2`
- Added: 2026-12-20 · source: app review, session 261220-fluid-heron
- Done when (original): imports accept exactly nine six-digit hex colours with optional leading `#`, keep valid schemes in mixed batches, and report which files or entries were skipped and why. Verify valid single and list round trips, short and long palettes, and invalid hex.
- Done when (sharpened 2026-12-20, sprint 261220-calm-glade):
  1. An entry is valid when it is six hex digits with an optional leading `#`; a scheme is valid with exactly nine valid entries. Validation lives outside the views.
  2. A mixed import adds every valid scheme and shows one message naming each skipped file or scheme (name or position) with the reason (count, or which entry is not a colour).
  3. `./test.sh` covers: single and list files written by Export import back unchanged; 8 and 10 colours rejected; `GGGGGG`, `12345` and `#1234567` rejected; a mixed list imports only its valid schemes.
  4. Export output and the loading of saved schemes are unchanged; the README import paragraph matches the behaviour.
  5. `./build.sh` passes with no new warnings.
- Notes: `Sources/SettingsView.swift` imports any non-empty colour array; `Sources/Palette.swift` silently pads or truncates it and substitutes grey for unparsable colours.
- Promoted: 2026-12-20 · by: 261220-fluid-heron
- Started: 2026-12-20
- Done: 2026-12-20 · evidence: (1) `Sources/SchemeImport.swift`, no UI; (2) `importSchemes` collects skips from every file and shows one alert with a line per skipped file or scheme (position, name, reason), invalid JSON and unreadable files included (read in the diff); (3) `./test.sh` 20 passed, 0 failed on main after merge, `Tests/ImportTests.swift` covers round trips, 8 and 10 colours, GGGGGG, 12345, #1234567, mixed list; (4) `Palette(hexStrings:)` and export untouched, README import paragraph updated; (5) `./build.sh` 2 warnings (baseline) · commit 8eed572, merge 4832250
- Released: v1.4.1

### B-004 Make day preview stop when the user returns to Now or scrubs  `P2`
- Added: 2026-12-20 · source: app review, session 261220-fluid-heron
- Done when (original): while a day preview plays, Now is available and restores live colours immediately; moving the slider stops playback and shows the chosen time immediately. Verify on the desktop and in Settings with Day Cycle selected.
- Done when (sharpened 2026-12-20, sprint 261220-calm-glade):
  1. Moving the slider during a day preview stops playback and the shown time is the slider's hour at once; `./test.sh` checks `previewStart` is nil and the current date equals the scrubbed hour.
  2. Now is enabled while a preview plays, and pressing it stops playback and returns to live time; `./test.sh` checks both state flags are cleared and the date is the real time.
  3. Seen in the running app with Day Cycle selected, in Settings and on the desktop: both changes take effect immediately.
  4. `./build.sh` passes with no new warnings.
- Notes: `Sources/WallState.swift` checks playback before the scrubbed hour; `TimeCard` disables Now whenever no scrubbed hour is set.
- Promoted: 2026-12-20 · by: 261220-fluid-heron
- Started: 2026-12-20
- Done: 2026-12-20 · evidence: (1)(2) `./test.sh` 15 passed, 0 failed on main after merge (`Tests/WallStateTests.swift`); (3) lead's live check of the b-004 build under the desktop lock with settings backed up and restored, Day cycle selected, driven by UI scripting: during Play a day, Now is enabled and pressing it returns Settings preview and desktop window to the live night colours; moving the slider to 13:00 shows midday colours in both at once and they hold 4 s later; (4) `./build.sh` 2 warnings (baseline) · commit 59565ea, merge 003a340
- Released: v1.4.1

### B-002 Preserve the active wallpaper when a sync fails  `P1`
- Added: 2026-12-20 · source: app review, session 261220-fluid-heron
- Done when (original): forcing a write or wallpaper-apply failure leaves that display’s active still and backing file intact and reports the failure; a successful retry switches to the new still before cleaning up the previous file.
- Done when (sharpened 2026-12-20, sprint 261220-calm-glade):
  1. The write-then-apply-then-clean-up logic lives outside `AppDelegate`, with the file write and the wallpaper apply injectable, and `syncSystemWallpaper` uses it.
  2. `./test.sh` covers: a failed write leaves the previous still on disk and never calls apply; a failed apply leaves the previous still on disk and the display on it; a success applies the new still first and only then removes the previous one.
  3. Each failure is logged once per display with `os.Logger` (subsystem `io.github.coachsteff.dayshade`, category `wallpaper`), with the display id and the error; no dialog.
  4. `./build.sh` passes with no new warnings.
- Notes: `Sources/App.swift`, `syncSystemWallpaper` removes old stills before writing or applying their replacement, and ignores apply errors.
- Promoted: 2026-12-20 · by: 261220-fluid-heron
- Started: 2026-12-20
- Done: 2026-12-20 · evidence: (1) `Sources/WallpaperSync.swift`, called at `Sources/App.swift:214`; (2) `./test.sh` 10 passed, 0 failed on main after merge, covering write failure, apply failure, apply-before-cleanup; (3) `os.Logger` wallpaper category, one error per display, no dialog; (4) `./build.sh` 2 warnings (baseline) · commit 88ef19f, merge 7a57845
- Released: v1.4.1

### B-009 Add a test runner so logic can be checked from the command line  `P1`
- Added: 2026-12-20 · source: sprint 261220-calm-glade (no tests existed; B-002 to B-006 need them)
- Done when: `./test.sh` builds the sources without `main.swift` plus `Tests/*.swift` and exits 0 when all checks pass, non-zero when one fails; README and AGENTS.md point to it.
- Done: 2026-12-20 · evidence: `./test.sh` prints "1 passed, 0 failed", exit 0; a forced failing check exits 1; README section and AGENTS.md line added.
- Changelog: none, internal

### B-001 Bring the repo to the public-repo standard and switch to releases  `P2`
- Added: 2026-12-13 · source: Steff, rule R27 and the public-repo standard (session 261213-ivory-flint)
- Done when:
  1. The `go-public` skill's scan (secrets in tree and history, client and partner names, names of Steff's other apps, home paths) finds nothing, or what it found is removed.
  2. The existing copyleft licence stays (Steff, 13 Dec 2026: keep GPL/AGPL), in the name of Steff Vanhaverbeke, and `gh repo view --json licenseInfo` names it.
  3. `TRADEMARKS.md` reserves the CoachSteff name, logos, marks and the "Designed by CoachSteff" signature; bundled third-party code carries its own licence file, checked on its registry.
  4. `CONTRIBUTING.md` and a notice under the README title say: an example for educational purposes, copy and adapt freely, no issues or pull requests; GitHub issues are switched off.
  5. `CHANGELOG.md` follows Keep a Changelog, the manifest carries the version, and a first annotated tag with a GitHub release exists (`release` skill); `AGENTS.md` points to the release process.
- Notes: do this the next time someone works on this repo (Steff, 13 Dec 2026: no big-bang rollout). Reference: CoachSteff/designed-by-coachsteff.
- Done: 2026-12-15 · evidence: scan of tree and history found no secrets, emails or home paths; `LICENSE` (AGPL) and `LICENSE-DOCS` (CC BY-SA 4.0) unchanged; `TRADEMARKS.md`, `CONTRIBUTING.md`, README notice, `CHANGELOG.md` in Keep a Changelog, tags v1.3.0 and v1.4.0 with GitHub releases, issues off.
- Released: v1.4.0

## Dropped
### B-016 Find out why the menu bar icon does not appear on macOS 27  `P2`
- Dropped: 2026-12-21 · why: Steff sees the icon; the agent's window-list check was wrong, not the app.

