# The AppKit list warning on the Mac

Checked on 23 December 2026 for B-133, on macOS 27.3 with Xcode 27.3.

A Debug build of the Mac app logs this once per launch:

> WARNING: Application performed a reentrant operation in its NSTableView delegate. This warning will become an assert in the future.

The fault is in AppKit and SwiftUI, not in Tabletop. A small app without any Tabletop code logs the same warning from the same place. Today it is only a line in the log, so the app was not changed.

## What happens

SwiftUI draws a `List` on the Mac with AppKit's `NSTableView`. When the rows change, SwiftUI hands AppKit the difference. While AppKit fills its cache of row heights, it resizes the table, and that asks the same half-filled cache for the total height. AppKit notices that it has called itself and logs the warning. It logs it once per process, so one launch can hide later cases.

The call stack at that moment, shortened, with the latest call at the top:

```
Foundation  NSLog
AppKit      -[NSTableRowHeightData _cacheRowSpansInRange:heightProvider:]    second time, logs
AppKit      -[NSTableRowHeightData computeTotalRowsSpanAssumingNumberOfRows:]
AppKit      -[NSTableView _updateTableViewSize]
AppKit      -[NSTableRowHeightData _adjustRowSpansStartingAtRow:]
AppKit      -[NSTableRowHeightData _cacheRowSpansInRange:heightProvider:]    first time
AppKit      -[NSTableRowData endUpdates]
AppKit      -[NSTableView endUpdates]
SwiftUI     OutlineListCoordinator.diffRows(of:to:transaction:)
```

In the full stack the only Tabletop frame is `main`.

## The smallest app that does it

```swift
import SwiftUI

@main
struct Minimal: App {
    @State private var loaded = false

    var body: some Scene {
        WindowGroup {
            List {
                if loaded { Text("New row above the header") }
                Section("Header") {
                    if loaded { Text("New row below the header") }
                }
            }
            // With `-fix YES` the list is made anew instead of updated, and nothing is logged.
            .id(UserDefaults.standard.bool(forKey: "fix") && loaded)
            .task { loaded = true }
        }
    }
}
```

One update that adds a row above a section header and a row below it is enough. Adding only one of the two logged nothing.

## Where Tabletop meets it

- **The repo list**, when the first repo is followed: the group with "Waiting on me" appears above the "Repositories" header, and the repo appears below it. The demo data arrives that way at every `-demo` launch. By the code, a launch with repos already followed starts with the group in place and does not make this change.
- **The task board for a Backlog.md repo**, while its tasks load. The stack shows the same AppKit fault. Which rows set it off was not worked out.

## The runs

Each run is one launch, with a window on screen, counted from the app's log.

| Build and launch | Runs that logged it |
|---|---|
| Tabletop, unchanged source, `-demo YES -followed "()" -AppleLanguages "(en)"` | 10 of 10 |
| Tabletop, the group above "Repositories" always present | 0 of 10 |
| Tabletop, the repo list made anew when the first repo arrives | 0 of 10 |
| Tabletop, the same change, `-demoFormat upstream` (task board) | 9 of 10 |
| The app above | 10 of 10 |
| The app above, optimised build | 3 of 3 |
| The app above with `-fix YES` | 0 of 10 |

With the repo list out of the way, eleven other demo launches logged nothing in two runs each. That is too few to call them clear.

## When it becomes an assert

An assert would stop the app at the moments above, so check this with every new macOS beta: launch a Debug build with `-demo`, and with `-demo YES -demoFormat upstream`.

1. Run the small app first. If it logs nothing, Apple fixed it and there is nothing to do.
2. If it stops, give the repo list a new identity when the first repo arrives: `.id(model.followed.isEmpty)` on the `List` in `RepoListView` (`Tabletop/ContentView.swift`). SwiftUI then makes a new list instead of updating the old one. This stopped the warning in 10 of 10 launches; how it affects the search field and keyboard focus was not checked.
3. The task board needs its own answer, starting with which rows set it off.
4. Send the small app to Apple through Feedback Assistant. This has not been done.
