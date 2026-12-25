import ChronoArchiveKit
import Foundation

/// A digit that steps down on its own, driven entirely by archive-level animations.
///
/// The host renderer (CoreAnimation) runs the animations continuously at 60/120fps with no timeline reloads.
/// A step-down needs no easing tricks, because two linear animations cancel into an exact staircase:
///
/// - the **drift** group slides the glyph strip up one slot per step, over the whole cycle (`0 → -slots·h`), and
/// - the **snap-back** group slides it down `h` over one step and then restarts (`-h → 0`).
///
/// Their sum is `-h·(floor(t / step) + 1)`: flat for one step, then an instant jump to the next glyph. The strip
/// holds one glyph per slot, so slot `j` is on screen during step `j`. A separate, static, clipping group
/// shows just one slot. The clip can't share a group with the animations, or it would slide away with them.
nonisolated enum DigitWheel {

    /// Builds a wheel.
    /// - Parameters:
    ///   - viewport: The visible window, one glyph cell. Its height is also the slot pitch.
    ///   - startDigit: The digit shown for the first step.
    ///   - modulus: How many digits the wheel cycles through before repeating, for example `10` or `6`.
    ///   - stepSeconds: How long each digit stays on screen.
    ///   - glyph: Draws one digit. Receives the digit and the strip y-coordinate of its slot's top edge.
    static func node(
        viewport: (x: Double, y: Double, width: Double, height: Double),
        startDigit: Int,
        modulus: Int,
        stepSeconds: Double,
        glyph: (_ digit: Int, _ slotTop: Double) -> [ChronoNode]
    ) -> ChronoNode {
        let slots = max(1, modulus)
        let slotHeight = viewport.height
        let stripHeight = slotHeight * Double(slots + 1)

        // Slot 1 is on screen first. Each later slot counts one digit down, wrapping at `modulus`.
        var strip: [ChronoNode] = []
        for slot in 1...slots {
            let digit = ((startDigit - (slot - 1)) % slots + slots) % slots
            strip.append(contentsOf: glyph(digit, Double(slot) * slotHeight))
        }

        return ChronoNode.effectGroup(
            x: viewport.x, y: viewport.y, width: viewport.width, height: viewport.height,
            clipCornerRadius: 0.5
        ) {
            ChronoNode.effectGroup(
                x: 0, y: 0, width: viewport.width, height: stripHeight,
                offsetAnimation: .init(
                    fromX: 0, fromY: 0, toX: 0, toY: -slotHeight * Double(slots),
                    duration: stepSeconds * Double(slots), easeInOut: false, autoreverses: false
                )
            ) {
                ChronoNode.effectGroup(
                    x: 0, y: 0, width: viewport.width, height: stripHeight,
                    offsetAnimation: .init(
                        fromX: 0, fromY: -slotHeight, toX: 0, toY: 0,
                        duration: stepSeconds, easeInOut: false, autoreverses: false
                    )
                ) {
                    strip
                }
            }
        }
    }
}
