# Spin and Win

Run the TestDrive scheme on a Metal-capable iPhone or iPad. Tap the purple button to spin. The fast-forward button lands on the selected tile immediately. The reel resets after the celebration.

The demo opens with seven Pay spins. Tap **×** while idle to see the last result, edit prizes, or switch to **Single spin**. The editor numbers tiles from 1. Enter 5000 as a single number. Clear the winning tiles for random draws.

## Combined Pay spins

Give each spin its own list of nonnegative point values. In the editor use one line per spin with commas between values. The badge counts spins. The minimum and maximum are the sums of the individual minimums and maximums.

```swift
SpinAndWinView(
    paySpins: [[10, 20], [5, 25, 100], [50, 75]],
    winningIndices: [1, 2, 0]
) { total in
    print("Combined award \(total)")
}
```

This example has a range of 65–195 points and awards 170. Supply at least two lists. Omit the indices for an independent draw from each list. Repeated entries keep their weight. Invalid indices, empty lists and totals exceeding the integer limit are rejected.

The reel samples 15 achievable totals, including both extremes. If needed, the actual sum takes an offscreen slot before the reel moves. The displayed samples have no effect on odds. Skipping and repeated taps preserve the draw. The game reports one combined result.

`PayExample` fixes seven prizes of 50, 500, 100, 250, 375, 1,000 and 2,000 for a 4,275-point win within a 75–7,500 range. The marquee lights one star per award, grouping larger batches into at most twelve steps. Reduce Motion shows a static win immediately.

## Single spin

```swift
SpinAndWinView(points: [17, 87_654, 17], winningIndex: 1) { points in
    print("Won \(points)")
}
```

- The first entry starts between the pointers. The rest follow in order, wrapping as needed to fill the reel.
- In Swift, `winningIndex` is zero-based. The example always awards 87,654. Omit the index to give each entry an equal chance, including repeated values.
- The callback receives the point value once when the reel lands. Changing the array starts a fresh wheel. Empty lists and out-of-range indices show an unavailable state.
- This demo awards points locally and makes no network requests.

## Rendering

`WheelSpin` computes the position from elapsed time. `SpinAndWinModel` chooses the outcome once and coordinates the reveal, score and reset. Reduce Motion skips the reel movement and coin flight.

`WheelRenderer` draws a full-screen triangle in an `MTKView`. The vertex shader interpolates Pointling’s flight, cape, and gaze. The fragment shader draws the character, pointing hand, button, and curtains over the stage, reel, and coins. The button position anchors both Pointling’s landing and the native hit target.

`PointLabels` uploads formatted numbers as glyph indices into a shared texture atlas. `PayArtwork` typesets the count, range and prize lettering once per configuration. The Pay and Jackpot shaders animate the lettering, ribbon, stars, fireworks, confetti and marquee. The shader source files use the `.metal.txt` extension so Xcode bundles them as resources for runtime compilation. SwiftUI handles button interaction, accessibility, the score, and the close and skip controls.

The TestDrive scheme runs the motion and renderer tests with **Product → Test**.
