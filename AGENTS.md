# AGENTS.md — Tabletop

> Pointers only. Rules live in LeftBrain `_RULES.md`; workspace conventions in `~/Developer/CLAUDE.md`.

- What it is and every product decision: [SPEC.md](./SPEC.md)
- Work not done yet: [BACKLOG.md](./BACKLOG.md), kept with the global `backlog` skill
- Backlog parsing, rules, merge, repository connections (`Repository.swift`, `Credentials.swift`) and the GitHub adapter: `TabletopKit/` (tests: `swift test` in that folder)
- SwiftUI app for macOS and iOS: `Tabletop/`, project `Tabletop.xcodeproj`
- See the screens without GitHub: run a Debug build with the launch argument `-demo`
- Install on the iPhone by cable (signature lasts a year): `bash scripts/install-iphone.sh`
- Install on this Mac after every release and every live sitting (Steff, 22 Dec 2026): `bash scripts/install-mac.sh`
- Changes ship as releases: BACKLOG.md, CHANGELOG.md, the release skill.
