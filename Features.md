# Features

## Animated Test Widgets

Seven Home Screen widgets (small + medium) that animate continuously at 60/120fps with zero timeline reloads, built with [ChronoArchiveKit](https://github.com/OpenSwiftUIProject/ChronoArchiveKit) `0.0.1`. Widgets are authored with the `@ChronoNodeBuilder` Swift DSL and compiled into `.chrono-timeline` archives, bypassing SwiftUI's `ViewGraph`.

| Widget | What it exercises |
| :--- | :--- |
| **Orbit** | Rotation loops at three speeds (one counter-rotating), breathing halo, twinkling stars |
| **Radar Pulse** | Scale + opacity with staggered delays, rotating sweep, blinking badge |
| **Liquid Blobs** | `compositingGroup` + blur + alpha threshold metaball fusion |
| **Glass Float** | Live `CABackdropLayer` glass over drifting orbs, `rotation3D` tilting card |
| **Green Digits** | Glowing seven-segment `HH:MM:SS` countdown ported from PhotoRanker's clock |
| **Aperture Countdown** | `DAYS / HOURS / MINUTES / SECONDS` readout over PhotoRanker's emerald aperture |
| **Ticking Dial** | PhotoRanker's original clock: green digits, "RANKING ENDS IN" header, 60-mark rim whose current second lights up |

## Countdown Widgets

The last three widgets never expire: **Aperture** counts down to the next January 1st, and the two `HH:MM:SS` clocks count down to midnight 48–72 hours away (PhotoRanker's longest ranking window is 72 hours, and their digits only show two hour digits). They are the clock designs from PhotoRanker's collaborative ranking, minus the video-style intro and audio.

**They tick through archive animations, not timeline reloads.** Each seconds digit is a *digit wheel* (`DigitWheel`): a clipped strip of glyphs moved by two linear offset animations, one drifting the strip up a slot per step over the whole cycle and one snapping it back a slot per step. The two sum to an exact staircase (`-h·(floor(t/step)+1)`), so the digit holds for a full step and then jumps, with no easing and no phase tricks. CoreAnimation in the host runs this continuously at 60/120fps. The Ticking Dial's lit mark uses the same trick on a rotation (`-6°/s` drift plus a `+6°` snap-back).

- **Entries re-sync; they aren't frames.** Hours, minutes and days are static inside an entry, so entries start where those can't change before the next one (`CountdownTimeline`): a few short entries at ten-second boundaries bridge from an arbitrary start to the first minute boundary, then one entry per minute (`TestWidget.timelineLength` = 30, so about 31 minutes before WidgetKit must reload). A finished countdown ends on a frozen entry at `00`.
- **Whole-second alignment.** Wheels step on exact second boundaries, so `TestWidget.compile` rounds the request's base date down to a whole second.
- **Cost.** Measured in release builds, a 30-minute timeline is 0.7–1.5 MB and compiles in about 1.2–1.4 s. The old one-entry-per-second design lasted 60 seconds for about the same cost.
- **Caveats.** Animations start when the host presents an entry, not at its date, so the clock can run up to about a second behind and re-syncs every minute. If the host rebuilds a layer tree mid-entry the animations restart from the entry's start values, which is at most a minute stale. Glows are static (`RadialGlow` stacks translucent circles) except Green Digits', which is a blurred live copy of the digits.
- **Layer dedupe.** The compiler stores identical image layers once. `LayerSeparator` splits each clock into a constant layer (dial, labels) and per-entry digit layers.
- **Gallery previews** (`CountdownPreview`) rebuild a single entry every second, since the preview renderer animates against an absolute clock rather than an entry's start.

## Real-Time Clocks

Four clocks that tell the local time, ported from the `appIdeas/watch-faces` SwiftUI experiments. A widget can't run `TimelineView`, so each one is rebuilt for ChronoArchiveKit. Physics Balls (SpriteKit and device motion) was not ported.

| Widget | What it shows |
| --- | --- |
| **Classic Clock** | White dial, numerals 1 to 12, black hour and minute hands, orange sweeping second hand |
| **Circular Rings Clock** | Orange hour, blue minute and green second rings with a digital `H:MM:SS` readout |
| **Progress Bar Clock** | Three bars for hours, minutes and seconds with values such as `41 / 60` |
| **Rectangular Path Clock** | Balls riding a rounded rectangle numbered 1 to 12 |

- **Same entry design as the countdowns.** `ClockTimeline` plans a few ten-second opening entries and then one entry per minute, all starting on clock boundaries. Every animation runs from its entry's start and ends exactly when the next entry takes over, so nothing needs to hold a final value or repeat.
- **Hands and bars** are one linear rotation or offset per entry (`AnalogClockDocument`, `ProgressBarsClockDocument`).
- **Rings** can't animate how much of an arc is drawn, so each ring is a colored ring behind a track-colored half-ring cover per half, and the covers rotate away (`ClockProgressRing`). A second opposite rotation cancels the right cover at 6 o'clock.
- **The seconds ball** (`EdgeBallMotion`) is wrapped in one group per leg of the outline. A straight leg slides it and a corner turns it about the corner's center. Each leg uses two animations, one starting when the leg begins and an opposite one starting when it ends, so their sum ramps and then stays flat.
- **Digital seconds** are `DigitWheel`s that count up, via glyph remapping (`ClockReadout`).
- **Caveats.** Hours and minutes advance continuously inside an entry, but the minute and hour balls on the rectangular clock step once per entry. Delays are assumed to hold an animation's starting value until they begin. This is unverified on a device.

## One Configurable Widget

The widget picker shows a single **Animated Widget**, in small and medium. Touch and hold it, tap **Edit Widget**, and choose which animated widget it displays. The list is built from `TestWidget.allCases`, so adding a widget to that enum adds it to the picker.

- **How it works.** The widget is an `AppIntentConfiguration` shell (`ConfigurableWidget`) whose only content is `.widgetURL(<chosen widget's deep link>)`. WidgetKit writes that URL into the template archive the hook receives, and `TestWidget(templateArchive:)` reads it back out to decide what to compile. The same URL is what opens the app on that widget when tapped.
- **Fallback.** If the link can't be read, the hook compiles the featured widget (`TestWidget.featured`, the first case) instead of leaving the widget blank.
- **Reload.** Each choice sets its own reload interval, so a countdown asks for a fresh timeline when its archive runs out.
- **Replaces** the 19 separate per-widget kinds. Widgets already placed from the old list will show as unavailable and need re-adding.
- **Not verified on a device.** The link-in-template channel depends on WidgetKit storing the URL as plain text in the template. The selection logic is unit tested, but confirm on a device that changing Edit Widget changes the animation.

## Widget Gallery

The app's root screen. Shows an animated in-app preview of every test widget (small or medium), its effect list, and the size and validity of its compiled archive. Tapping a widget on the Home Screen opens the app via `testdrive://widget/<name>` and highlights that widget.

## Architecture Notes

- **`Shared/`** is compiled into both the app and the widget extension: `TestWidget` (the enum of widgets), one document builder per widget, and `Documents/Countdown/` (countdown math, timeline planner, digit wheels, seven-segment digits, layer separator).
- **`TestDriveWidgets/`** is the widget extension. Each widget is a zero-layout shell (`makeChronoShellWidgetConfiguration`); `ChronoArchiveExtensionRuntime` swaps in the compiled archive per widget kind.
- **Not App Store safe.** `ChronoArchiveExtension` hooks WidgetKit's internal extension XPC session at runtime. It is intended for local development and prototyping only.
- No App Group is used. Widgets are defined in code, and tapping one just deep-links into the app. Add an App Group if you want taps to mutate widget state (see the package's `Example/`).
