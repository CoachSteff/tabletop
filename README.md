<p align="center">
  <img src="website/img/icon.png" alt="Tabletop icon" width="128">
</p>

<h1 align="center">Tabletop</h1>

<p align="center">
  Every backlog on your table. By Steff Vanhaverbeke, <a href="https://coachsteff.live">CoachSteff.live</a>.
</p>

> **An educational example, not a project to contribute to.** Tabletop is published so you can read it, copy it and adapt it under the MIT licence, without the CoachSteff brand or the Tabletop name and icon, which are reserved ([TRADEMARKS.md](TRADEMARKS.md)). Please do not open issues or pull requests; they are closed without review. See [CONTRIBUTING.md](CONTRIBUTING.md).

<p align="center">
  <a href="https://github.com/CoachSteff/tabletop/releases"><img alt="Release" src="https://img.shields.io/github/v/release/CoachSteff/tabletop?label=release"></a>
  <a href="LICENSE"><img alt="Licence: MIT" src="https://img.shields.io/badge/licence-MIT-blue"></a>
  <a href="TRADEMARKS.md"><img alt="Brand: all rights reserved" src="https://img.shields.io/badge/brand-all%20rights%20reserved-393939"></a>
  <a href="CONTRIBUTING.md"><img alt="Purpose: educational example" src="https://img.shields.io/badge/purpose-educational%20example-393939"></a>
  <a href="CONTRIBUTING.md"><img alt="Contributions: not accepted" src="https://img.shields.io/badge/contributions-not%20accepted-393939"></a>
  <br>
  <img alt="Swift and SwiftUI" src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white">
  <img alt="Platforms: macOS, iOS, iPadOS" src="https://img.shields.io/badge/platforms-macOS%20%7C%20iOS%20%7C%20iPadOS-000000?logo=apple&logoColor=white">
  <a href="CHANGELOG.md"><img alt="Keep a Changelog" src="https://img.shields.io/badge/changelog-keep%20a%20changelog-393939"></a>
</p>

## What it is

Tabletop is a native app that reads and edits the `BACKLOG.md` files of your repositories, so you and your AI agents
know what comes next. You follow the repositories you choose, move an item along or add a new one, and the change lands
in the repository as a commit. It works with repositories on GitHub, Codeberg, GitLab and Forgejo servers, and shows
boards kept with [Backlog.md](https://github.com/MrLesk/Backlog.md) read-only. There is no Tabletop server and no
Tabletop account. The interface speaks English, Dutch and French.

## Download

The Mac app (macOS 15 or later) is on [tabletop.coachsteff.live](https://tabletop.coachsteff.live). The iPhone and iPad
versions are in this repository but are not offered as a download there yet.

## Build and test

Tests for the part that reads, merges and writes backlogs:

```bash
cd TabletopKit && swift test
```

The app: open `Tabletop.xcodeproj` in Xcode and run the scheme `Tabletop`. To sign a build of your own, choose your
own team and bundle identifier. To see the screens without GitHub, run a Debug build with the launch argument `-demo`.

## More

- [CHANGELOG.md](CHANGELOG.md): what changed in each version
- [SPEC.md](SPEC.md): what it is meant to do, and the product decisions
- [BACKLOG.md](BACKLOG.md): the work still to do, in the format Tabletop reads
- [tabletop.coachsteff.live](https://tabletop.coachsteff.live): the website
