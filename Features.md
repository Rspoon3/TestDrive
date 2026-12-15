# Features

## Linear Node Slider

A port of the "connected track" from the PhotoRanker settings mockups. A green bar sweeps left
to right along a line of numbered nodes (Off, 1, 3, 5) with small dots at 2 and 4. Each circle
and its outline fill in from the left as the bar passes through it, and the last full node pops.
The demo has buttons that animate the fill over 0.5, 1 and 3 seconds, and a slider to set the
fill to any percentage.

Files: `TestDrive/Views/NodeSliderView/`

The demo has a picker for three ways of animating the fill:

- **Frame loop** steps the value every frame and computes each circle's fill by hand (`NodeSliderTrack`).
- **Mask** draws the track twice and reveals the filled copy through a growing mask, animated with
  one `withAnimation(.linear)` (`NodeSliderMaskTrack`).
- **Shape** paints the fill with a custom animatable `Shape` whose path is cut off at the leading
  edge, animated with one `withAnimation(.linear)` (`NodeSliderShapeTrack`).
