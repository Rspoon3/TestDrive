# Spin and Win

Run the TestDrive scheme on a Metal-capable iPhone or iPad. Tap the purple button to spin. The fast-forward button lands on the selected tile immediately. The reel resets after the celebration.

When the reel is idle, tap **×** to edit the point values, see the last result, or choose a winning tile. The editor numbers tiles from 1 and treats commas and spaces as separators. Enter 5000 as a single number. Leave the winning tile blank for a random draw.

## Supplying prizes in Swift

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

`PointLabels` uploads formatted numbers as glyph indices into a shared texture atlas. The shader source files use the `.metal.txt` extension so Xcode bundles them as resources for runtime compilation. SwiftUI handles button interaction, accessibility, the score, and the close and skip controls.

The TestDrive scheme runs the motion and renderer tests with **Product → Test**.
