# Features

## Animated Test Widgets

Four Home Screen widgets (small + medium) that animate continuously at 60/120fps with zero timeline reloads, built with [ChronoArchiveKit](https://github.com/OpenSwiftUIProject/ChronoArchiveKit) `0.0.1`. Widgets are authored with the `@ChronoNodeBuilder` Swift DSL and compiled into `.chrono-timeline` archives, bypassing SwiftUI's `ViewGraph`.

| Widget | What it exercises |
| :--- | :--- |
| **Orbit** | Rotation loops at three speeds (one counter-rotating), breathing halo, twinkling stars |
| **Radar Pulse** | Scale + opacity with staggered delays, rotating sweep, blinking badge |
| **Liquid Blobs** | `compositingGroup` + blur + alpha threshold metaball fusion |
| **Glass Float** | Live `CABackdropLayer` glass over drifting orbs, `rotation3D` tilting card |

## Widget Gallery

The app's root screen. Shows an animated in-app preview of every test widget (small or medium), its effect list, and the size and validity of its compiled archive. Tapping a widget on the Home Screen opens the app via `testdrive://widget/<name>` and highlights that widget.

## Architecture Notes

- **`Shared/`** is compiled into both the app and the widget extension: `TestWidget` (the enum of widgets) and one document builder per widget.
- **`TestDriveWidgets/`** is the widget extension. Each widget is a zero-layout shell (`makeChronoShellWidgetConfiguration`); `ChronoArchiveExtensionRuntime` swaps in the compiled archive per widget kind.
- **Not App Store safe.** `ChronoArchiveExtension` hooks WidgetKit's internal extension XPC session at runtime. It is intended for local development and prototyping only.
- No App Group is used. Widgets are defined in code, and tapping one just deep-links into the app. Add an App Group if you want taps to mutate widget state (see the package's `Example/`).
