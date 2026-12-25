# TestDrive

A multi-platform Xcode project for experimenting with various iOS, iPadOS, watchOS, and macOS development concepts.

## Overview

This repository serves as a testing ground for different development ideas across Apple's platforms. Each branch contains specific experiments or feature implementations.

## How the widgets animate

Add **Animated Widget** to the Home Screen, then use **Edit Widget** to choose a design. [ChronoArchiveKit](https://github.com/OpenSwiftUIProject/ChronoArchiveKit) packages the artwork and animation instructions for WidgetKit to play.

A **flipbook** reveals pre-rendered frames in sequence. A **sprite sheet** stores those frames in a grid inside one image. A **sprite** is an individual image that can move, resize, or fade independently.

| Widget | Technique | How it works |
| --- | --- | --- |
| Ambient Fireplace | Flipbook | Masks reveal 48 frames of Metal-rendered flames over 2.4 seconds. The first frame stays underneath to cover gaps. |
| Above the Clouds | Layered flipbooks | Three flocks follow separate 160-frame flight paths over a looping sky. Boids steering and animated wings give each bird its own motion. |
| Hourglass | Flipbook + particles | A 300-frame dial ticks once a second. Glass-shaped masks contain the moving sand piles and falling grains. |
| City Fireworks | Sprites | Six bursts expand, fall, and fade above the skyline. Flattened copies animate their reflections. |
| Aquarium | Sprites | Fish glide across the tank and flex as they swim. Bubbles rise independently. |
| Halloween Moon | Sprites | Two cloud banks drift in opposite directions and change opacity to reveal the moon. |
| Snowy Cabin | Sprites | Snowflakes fall at different speeds while smoke drifts and the windows glow. |
| Miniature Japanese Garden | Sprites | The bonsai sways, the lantern pulses, and ripples expand and fade on the pond. |
| Living Weather | Particle layers | Rain and snow crossfade. Different particle sizes and speeds create depth. |
| Lava Lamp | Blur + alpha threshold | Blurred wax shapes rise and sink. An opacity cutoff joins them wherever their edges overlap. |
| Liquid Blobs | Blur + alpha threshold | Moving circles blur together, then an opacity cutoff gives the merging droplets a sharp outline. |
| Orbit | Rotation | Planets circle a pulsing sun at different speeds. In the medium layout, one moves against the others. |
| Radar Pulse | Scale + rotation | Staggered rings grow and fade while a sweep line rotates. |
| Glass Float | Backdrop blur + 3D rotation | Frosted glass blurs the moving orbs behind it while a card tilts in perspective. |
| Midnight Flaps | Split-flap timeline | A timeline entry each second folds the changing digits around a horizontal hinge. |
| Midnight Flaps · Metal | Split-flap + lighting | The same flip animation blends pre-rendered Metal highlights as each flap tilts. |
| Green Digits | Digit wheels | Strips of seven-segment digits step down once a second. A blurred copy creates the glow. |
| Aperture Countdown | Digit wheels | Seconds step through fixed slots while timeline entries update the larger units until New Year. |
| Ticking Dial | Digit wheels + rotation | The seconds wheels tick as a light steps counterclockwise around the 60-mark rim. |
| Classic Clock | Rotating hands | A white dial with numerals 1 to 12. The hour and minute hands turn slowly, and the orange second hand sweeps once a minute. |
| Circular Rings Clock | Half-ring covers + digit wheels | Hour, minute and second rings fill clockwise. Two half-ring covers rotate away from each ring, and the digital seconds are digit wheels. |
| Progress Bar Clock | Sliding fills + digit wheels | Each bar's fill slides inside a clipped track at the pace of its cycle. The seconds value is a digit wheel. |
| Rectangular Path Clock | Chained turns + digit wheels | Hour and minute balls sit on a numbered rounded rectangle. The seconds ball laps it once a minute through a chain of straight and corner animations. |

### How the real-time clocks work

Classic Clock, Circular Rings Clock, Progress Bar Clock and Rectangular Path Clock show the local time. They are ported from the SwiftUI experiments on `appIdeas/watch-faces`. A widget can't run `TimelineView`, so each one is rebuilt as an archive. Physics Balls (SpriteKit and device motion) was not ported.

- **Entries re-sync the clock, they aren't frames.** `ClockTimeline` plans a few short entries at ten-second boundaries to reach the first minute, then one entry per minute (30 minute entries, so about 31 minutes before WidgetKit reloads). Each entry rebuilds the face from the true time. Its animations start when the entry starts and end when the next entry takes over, so nothing needs to repeat or hold a final value.
- **Hands and bars:** each hand (`AnalogClockDocument`) is one linear rotation, and each bar fill (`ProgressBarsClockDocument`) is one linear slide inside a clipped track. Both run for the whole entry at the exact pace of their cycle.
- **Rings:** an archive can't animate how much of an arc is drawn. `ClockProgressRing` draws a full colored ring in each half of the dial, then covers it with a half-ring in the track color. The cover rotates away as time passes and reveals the ring clockwise from 12 o'clock.
- **The seconds ball:** `EdgeBallMotion` wraps the ball in one group per leg of the rounded rectangle. A straight leg slides it along the edge, and a corner rotates it about the corner's center. Each leg uses two animations, one that starts when the leg begins and an opposite one that starts when it ends. Their sum ramps and then stays flat, so no animation has to hold a final value. The one thing they do rely on is that a delayed animation holds its starting value until the delay ends.
- **Digital seconds:** each seconds digit is a `DigitWheel` that counts up, with its glyphs remapped (`ClockReadout`).
- **Stepped parts:** digits step once a second by design. The hour and minute balls on the rectangular clock move once per entry rather than continuously.
- **Device status.** Classic Clock is confirmed working on a device. The other three clocks have not been checked yet. The previews in the app gallery only show a still frame, redrawn each second.

### Where Metal fits

No widget renders Metal live. A widget extension has no live render surface, so it can only hand WidgetKit a finished archive, and the system plays that archive back.

- **Offline baking:** the scripts in `Tools/` (`BakeAmbient`, `BakeFireworks`, `BakeFlapLighting`) run on a Mac, render with Metal, and write images into `Shared/`. The `.metal` shaders in `Tools/Scenes/` are only read as text by those scripts. They are not compiled into the app. The widget loads the finished images.
- **Live in the app only:** the gallery's City Fireworks and Midnight Flaps previews draw with Metal in `MTKView` and SwiftUI. This is why the gallery can look richer than the Home Screen.
- **Flocking:** `Tools/Boids.swift` simulates the 14 birds on the Mac, and `Flock.metal` draws each pose into a sheet. Nothing is simulated on the device.

### Smooth or stepped

How an animation plays back depends on its technique:

- **Sprites, blur + threshold, rotation, and digit wheels** are moved, scaled, rotated, or faded by the system, so they run at the display's refresh rate (60 or 120 fps).
- **Flipbooks** show one pre-rendered frame at a time, so their motion steps at the frame rate they were baked at. The bird flaps run at roughly 15 frames per second and the Flock sky at about 4.
- **Decoded size:** a flipbook sheet is a large image, such as 2880×3360 for each bird sheet (about 39 MB decoded). Sprites are small images placed over one still photo. Prefer sprites for new scenes.

## Platforms

- **iOS** - Primary development platform
- **iPadOS** - Tablet-optimized features and layouts
- **watchOS** - Apple Watch companion features (occasional)
- **macOS** - Desktop application experiments (occasional)

## Branch Structure

Different branches are used to isolate and test various concepts. Check the branch list to explore specific features or experiments.

**Important:** Never commit directly to `main`. The main branch serves as a clean starting point for new experiments. Always create a new branch for your work.

## Getting Started

1. Clone the repository
2. Open the `.xcodeproj` file in Xcode
3. Select your target platform and device
4. Build and run

## Requirements

- Xcode (latest version recommended)
- macOS development environment
- iOS/iPadOS Simulator or physical device for testing
