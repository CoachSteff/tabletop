# App icon candidates (B-142)

`contact-sheet.png` shows the three candidates, the old icon, Dayshade and Agentshade side by side, on light and dark.

**Picked: A, cards on the table.** A table with a small backlog on it and one card being picked up.

- **Legibility at 16 px:** at 32 px and below a simpler glyph is drawn on whole pixels. The table, two columns and the lifted card stay separate and fully white. B shrinks to a generic board, and C's check blurs.
- **Family fit:** the same continuous-corner tile, soft mesh gradient and plain white glyph as Dayshade. The tabletop is the same long bar as Dayshade's horizon.
- **Distinctiveness:** teal to lime sits apart from Dayshade's violet and pink and Agentshade's navy. It is also the only one that shows a table; C could be any to-do app, and B's dark tile disappears on a dark Dock.

## Switching

One command, from the repo root. Each rebuilds the Mac and iOS app icon and the three website icons.

| Icon | Command |
|---|---|
| A (current) | `swift scripts/make-app-icon.swift a` |
| B, the lifted card | `swift scripts/make-app-icon.swift b` |
| C, the checked stack | `swift scripts/make-app-icon.swift c` |
| Old plaid TT | `swift scripts/make-app-icon.swift old` |

A also writes the layered icon below; the other three remove it, so their flat icon shows everywhere.

`sh scripts/make-icon-from-png.sh` still rebuilds the old app icon exactly as it shipped, without the website files.

`swift scripts/make-app-icon.swift candidates` redraws the images in this folder. The sibling icons on the contact sheet come from the `dayshade` and `agentshade` folders next to this repo; without them those rows are left out.

## The layered icon (B-148)

`Tabletop/AppIcon.icon` is an Icon Composer file. macOS 26, iOS 26 and later draw it in Liquid Glass and use its own light, dark, tinted and clear looks. The script writes it from the same measurements as the flat icon, so change the art in `scripts/make-app-icon.swift` and run `a` again; edits made in Icon Composer are overwritten.

- **Layers, front to back:** the lifted card, the table with its cards (both white SVG), and the background gradient (PNG, with a deep version for dark). The system leaves out the background in the tinted and clear looks.
- **In the project:** the `Tabletop` folder is synchronised with Xcode, so the file joins the app by being there. It must keep the name `AppIcon`; Xcode then uses it instead of the flat `AppIcon` set in the asset catalog.
- **Older systems:** for macOS 15 and iOS 18 Xcode makes flat images from the layered file. They look almost the same as the flat set, but at 16 and 32 px they lack its simpler small glyph.
- **Preview a look without building:** `"/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool" Tabletop/AppIcon.icon --export-image --output-file /tmp/icon.png --platform macOS --rendition Dark --width 512 --height 512 --scale 1`. Other renditions: `Default`, `TintedLight`, `TintedDark`, `ClearLight`, `ClearDark`.
- **Still the old icon after a rebuild?** macOS caches icons per app path and bundle ID.


## Why 16 and 32 px do not get the small glyph (B-152)

As long as the app has a layered icon, macOS draws every size from its layers. The simpler small glyph can only come back by giving up the layered icon, which we do not do. Tested on 22 December 2026 with macOS 27.3 (26C5056a) and Xcode 27.3 (27C47), through `NSWorkspace.shared.icon(forFile:)` at 16 and 32 pt, 1x and 2x. macOS 26 itself was not tested.

- **The `.icon` format has no size variants.** Icon Composer's variants go by appearance, platform and language. An `image-name-specializations` entry with an added `"size": 16` or `"size": "16x16"` is not refused, but `ictool` ignores the size and draws that image at 1024 px too. Apple describes the same: ["the system automatically renders your app icon for the different platforms, appearances, and sizes from your single Icon Composer file"](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer).
- **Xcode never compiles both under one name.** `assetutil --info` on the built `Assets.car`:

  | Input to `actool` | Layers (`IconImageStack`) | Flat images named `AppIcon` | Small sizes show |
  |---|---|---|---|
  | `.icon` and flat set, either order (today) | 3 | 7, generated from the layers | layers |
  | `.icon` moved inside `Assets.xcassets` | 0 | 10, ours | small glyph, but the layered icon is gone |
  | flat set renamed, `--include-all-app-icons` | 3 | 7 generated, plus ours under the other name | layers |

- **macOS would not use them anyway.** Our ten flat images, 16 and 32 px at 1x and 2x included, were put beside the layers in a test app's `Assets.car` with private CoreUI calls. The icon stayed the same as today's (at most 3 of 255 levels apart, the rounding seen between identical builds). With the layers then taken out of that same file, the small glyph appeared. So the images were good, and the layers win at every size. Taking out all flat images changed nothing either.
- **The loose `AppIcon.icns` is not used.** Replacing it with one made from the flat set changed nothing.
- **No build setting changes this.** Xcode's asset catalog settings have none for it. `--include-all-app-icons`, `--standalone-icon-behavior all`, `--minimum-deployment-target 26.0` and `--enable-icon-stack-fallback-generation=disabled` all still give layers plus generated flat images.

What remains possible is moving the layered art itself onto whole pixels (a thicker tabletop, straighter legs). That changes the design at every size, so it is a separate choice. Captures, probe scripts and `comparison.png` are in the data folder of session 261222-grand-dolphin.
