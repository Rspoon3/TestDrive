# Features

## Confetti Tab
An iMessage-style confetti burst, copied from PhotoRanker's Results Confetti. Tap "Fire Confetti" and colored rectangles and circles tumble out from the center, then fall. Tapping again replaces any burst still falling. It uses the EmitterBehaviors package (pinned at 1.0.0) for the emitter behaviors that Core Animation keeps private, and is skipped when Reduce Motion is on.

## SwiftUI Confetti Tab
The same confetti burst rebuilt with only SwiftUI, for comparison with the Core Animation tab. A `TimelineView` drives a `Canvas`, and each piece's position is a closed-form function of time: a drag-damped outward blast, gravity that ramps up to a terminal fall speed, a sideways sway, and a cosine squash that fakes the tumble. A dimmer, smaller background layer fakes depth. It has no private emitter behaviors, so the motion is an approximation. It is skipped when Reduce Motion is on.

## Metal Confetti Tab
The same confetti burst computed on the GPU with Metal. `ConfettiShaders.metal` draws one instanced quad per piece, and the vertex shader places every piece with the same closed-form motion as the SwiftUI tab, so the CPU only uploads the particles once and then sends the elapsed time each frame. The fragment shader trims circles with a soft edge and darkens edge-on pieces so the tumble reads as light and shadow. It renders into a transparent `MTKView`, pauses the display link when the burst is over, and is skipped when Reduce Motion is on.
