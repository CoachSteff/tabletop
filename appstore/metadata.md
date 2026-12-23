# App Store Connect — Tabletop

Everything to paste into App Store Connect when the app record is created (B-042, B-043).
Limits are Apple's; counts were checked when written. English (U.K.) is the primary language;
Dutch and French listings can follow, the app itself is already localised.

## App record

| Field | Value |
|---|---|
| Platforms | iOS (iPhone and iPad) and macOS, one record |
| Name (30) | Tabletop *(no live app has this exact name in BE, NL, FR, DE, GB, US stores on 21 Dec 2026; App Store Connect confirms at creation. Fallback: "Tabletop by CoachSteff". Keep "GitHub" out of the name)* |
| Primary language | English (U.K.) |
| Bundle ID | be.csworkx.tabletop |
| SKU | tabletop |
| User access | Full access |
| Version | the release version from CHANGELOG.md (first upload: 0.2.0) |
| Price | Free, all territories |
| Primary category | Productivity |
| Secondary category | Developer Tools |
| Copyright | 2026 CS Workx (BE) |
| Support URL | https://tabletop.coachsteff.live/support.html |
| Marketing URL | https://tabletop.coachsteff.live/ |
| Privacy policy URL | https://tabletop.coachsteff.live/privacy.html |

## Listing

**Subtitle (30):** Your BACKLOG.md, every repo

**Promotional text (170):** All the BACKLOG.md files of your GitHub repositories in one native app. Move items along, add new ones, and every run of edits lands as one clean commit.

**Keywords (100):** backlog,github,markdown,kanban,tasks,todo,agile,sprint,developer,agents,repository,issues,planning

**Description (4000):**

Tabletop puts the BACKLOG.md of every GitHub repository you follow in one native app for iPhone, iPad and Mac.

Many people, and many AI coding agents, plan work in a plain Markdown backlog that lives in the repository itself. Tabletop reads that file, shows it as a tidy list and lets you change it without opening an editor.

WHAT YOU CAN DO
- See every followed repository's backlog in sections: Doing, Ready, Open, Blocked, Done and Dropped.
- Read each item's priority, done-criteria and notes.
- Move an item to another section, change its priority, or add a new one.
- See in one list everything that is waiting on you: the app looks for the name you enter in Settings.
- Undo what you just did.

SAVES ITSELF
A run of quick edits becomes one commit on GitHub, with a message that names the items you touched. Leaving the app saves at once.

NEVER LOSES A CHANGE
If someone else, or an agent, changed the same backlog in the meantime, Tabletop merges your changes per item. It asks you only when both sides changed the same item.

MADE FOR EACH DEVICE
Native on iPhone, iPad and Mac, with keyboard shortcuts on the iPad and Mac and lists in compact, normal or spacious density. The interface speaks English, Dutch and French.

PRIVATE BY DESIGN
No account, no analytics, no tracking. Your GitHub token stays in your device's Keychain and your backlogs travel only between you and GitHub.

YOU NEED
A GitHub account and a classic personal access token with the "repo" scope. The support page explains how to make one.

**What's New:** First release on the App Store.

## App Privacy

Data collection: **Data Not Collected.** (The token and backlog contents go only to GitHub, never to the developer; display settings stay on the device.)

## Age rating

Every content question: None / No. Unrestricted web access: No. Result: 4+.

## Export compliance

Uses only Apple's standard HTTPS. `ITSAppUsesNonExemptEncryption = NO` is in the build, so App Store Connect asks nothing.

## App Review

Sign-in required: **No** (the app needs a GitHub token for real use, but offers sample backlogs).

Review notes:

> Tabletop edits BACKLOG.md files in the user's own GitHub repositories, using a GitHub personal access token the user pastes in Settings. To review without a GitHub account, tap "Try with sample backlogs" on the first screen (iPhone: in the list; iPad and Mac: in the main area). It opens three sample repositories. Every feature works there: open an item, move it, change its priority, add one, see "Waiting on me" (the app looks for the user's name from Settings; the sample backlogs use a sample name and need none). Edits are kept in memory only and nothing is sent anywhere. Contact: help@coachsteff.live.

## Screenshots

In `appstore/screenshots/`: iPhone 6.9" (1320 x 2868), iPad 13" (2064 x 2752), Mac (2880 x 1800).
