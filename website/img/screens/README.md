# Screenshots

Real screens of Tabletop 0.10.0 (commit f4ba394), captured on 2026-12-22 from Debug builds with the built-in
demo backlogs. English, default text size, nothing scaled up. PNG originals are kept outside the repository.

| File | Device | Appearance | State | Launch arguments | Pixels | Points |
|---|---|---|---|---|---|---|
| `mac-board.webp` | Mac, 2x | light | board of `tabletop-demo` with the sidebar | `-demo YES -NSRequiresAquaSystemAppearance YES -AppleAccentColor 4 -AppleLanguages "(en)" -AppleLocale en_GB` | 2880 x 1800 | 1440 x 900 |
| `mac-item.webp` | Mac, 2x | light | item B-008 open over the board | `-demoSample YES -demoOpen B-008 -NSRequiresAquaSystemAppearance YES -AppleAccentColor 4 -AppleLanguages "(en)" -AppleLocale en_GB` | 2880 x 1800 | 1440 x 900 |
| `mac-board-dark.webp` | Mac, 2x | dark | the same board as `mac-board.webp` | `-demo YES -AppleInterfaceStyle Dark -AppleAccentColor 4 -AppleLanguages "(en)" -AppleLocale en_GB` | 2880 x 1800 | 1440 x 900 |
| `iphone-board.webp` | iPhone 17 Pro simulator, iOS 27.0, 3x | light | board of `tabletop-demo` | `-demo YES` | 1206 x 2622 | 402 x 874 |
| `iphone-item.webp` | iPhone 17 Pro simulator, iOS 27.0, 3x | light | item B-008 open | `-demoSample YES -demoOpen B-008` | 1206 x 2622 | 402 x 874 |
| `ipad-board.webp` | iPad Pro 13-inch (M5) simulator, iPadOS 27.0, 2x, landscape | light | sidebar and board side by side | `-demo YES` | 2752 x 2064 | 1376 x 1032 |

## Alt text

- `mac-board.webp`: Tabletop on the Mac: a sidebar with four repositories beside the backlog of tabletop-demo, its items grouped under Doing, Ready, Open and Blocked, each with a priority from P1 to P3.
- `mac-item.webp`: An open item in Tabletop on the Mac, "Write a short user guide", with its status, priority, one of two acceptance criteria checked, and a definition of done.
- `mac-board-dark.webp`: Tabletop on the Mac in dark mode: a sidebar with four repositories beside a backlog grouped under Doing, Ready, Open and Blocked.
- `iphone-board.webp`: Tabletop on the iPhone: one repository's backlog as a list, with two items in Doing, two in Ready, and Open below them.
- `iphone-item.webp`: An open item in Tabletop on the iPhone, "Write a short user guide", with its priority set to P3 and one of two acceptance criteria checked.
- `ipad-board.webp`: Tabletop on the iPad in landscape: the list of repositories on the left, and on the right the chosen backlog with its sections from Doing to Dropped.

## Good to know when making them again

- The item screens use `-demoSample`, not `-demo`: `-demo` turns on editing of checklists, which released builds do not have.
- The Mac window corners are transparent. `-AppleAccentColor 4` gives the standard blue accent, whatever this Mac uses.
- iPad: a UI test launched the app in portrait and then set `XCUIDevice.shared.orientation = .landscapeLeft`. Launched
  in landscape, the selected repository shows as keyboard focused (blue). With only `-demoLandscape` the status bar
  overlaps the toolbar.
- The simulator draws a black dot of 3 x 3 pixels in the top left corner of iPhone captures; it was painted over in the WebP files.
- Converted to sRGB, then `cwebp -q 90 -m 6 -sharp_yuv`.
