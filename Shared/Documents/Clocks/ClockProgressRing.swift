import ChronoArchiveKit
import Foundation

/// A ring that fills clockwise from 12 o'clock and keeps filling on its own.
///
/// An archive can't animate how much of an arc is drawn, so the fill is revealed by two half-ring covers.
/// Each half of the ring sits in a static clip. A full-colored ring is drawn inside it, then a half-ring cover
/// in the track color rotates away to uncover it. The right cover reveals the first half of the cycle. A cover
/// that turns past 180° would swing back over the start of its half, so a second, opposite rotation begins when
/// the fill reaches 6 o'clock and cancels the first. The left cover waits, through the animation's delay, until
/// the fill reaches 6 o'clock and then reveals the second half.
nonisolated enum ClockProgressRing {
    /// How translucent the empty track is.
    static let trackAlpha = 0.2

    /// Draws a ring.
    /// - Parameters:
    ///   - center: The ring's center on the canvas.
    ///   - radius: The radius of the ring's center line.
    ///   - lineWidth: The ring's thickness.
    ///   - color: Six hex digits without `#`, for example `"FF9F0A"`.
    ///   - progress: How full the ring is when the entry starts, `0...1`.
    ///   - rate: How much of the ring fills per second.
    ///   - lifetime: How many seconds the entry lasts.
    static func nodes(
        center: (x: Double, y: Double),
        radius: Double,
        lineWidth: Double,
        color: String,
        progress: Double,
        rate: Double,
        lifetime: Double
    ) -> [ChronoNode] {
        let outer = radius + lineWidth / 2 + 1
        let height = outer * 2
        let end = progress + rate * lifetime
        let cover = ChronoColor.solid(ClockColor.overBlack(color, alpha: trackAlpha))
        let colored = ChronoColor.solid("#\(color)")
        // A cover slightly wider than the ring hides the colored edge underneath it.
        let coverWidth = lineWidth + 0.8

        // Right half: the cover starts over the right half and rotates clockwise out of it.
        let right = ChronoNode.effectGroup(
            x: center.x, y: center.y - outer, width: outer, height: height, clipCornerRadius: 0.5
        ) {
            ChronoNode.circle(.init(cx: 0, cy: outer, radius: radius, stroke: colored, lineWidth: lineWidth))
            rightCover(
                outer: outer, height: height, radius: radius, width: coverWidth, color: cover,
                progress: progress, rate: rate, lifetime: lifetime
            )
        }

        // Left half: the cover starts over the left half and begins to rotate once the fill passes 6 o'clock.
        let leftRotation = leftRotation(progress: progress, end: end, rate: rate, lifetime: lifetime)
        let left = ChronoNode.effectGroup(
            x: center.x - outer, y: center.y - outer, width: outer, height: height, clipCornerRadius: 0.5
        ) {
            ChronoNode.circle(.init(cx: outer, cy: outer, radius: radius, stroke: colored, lineWidth: lineWidth))
            ChronoNode.effectGroup(
                x: 0, y: 0, width: outer, height: height, clipCornerRadius: 0.5, rotationAnimation: leftRotation
            ) {
                ChronoNode.circle(.init(cx: outer, cy: outer, radius: radius, stroke: cover, lineWidth: coverWidth))
            }
        }

        return [
            .circle(.init(
                cx: center.x, cy: center.y, radius: radius, stroke: ChronoColor.solid("#\(color)33"), lineWidth: lineWidth
            )),
            right,
            left,
        ]
    }

    // MARK: - Private Helpers

    /// The cover over the right half. It turns with the fill until 180°, where a second rotation cancels it.
    private static func rightCover(
        outer: Double, height: Double, radius: Double, width: Double, color: ChronoColor,
        progress: Double, rate: Double, lifetime: Double
    ) -> ChronoNode {
        let ring = ChronoNode.circle(.init(cx: 0, cy: outer, radius: radius, stroke: color, lineWidth: width))

        func turn(from: Double, to: Double, delay: Double, duration: Double, content: ChronoNode) -> ChronoNode {
            ChronoNode.effectGroup(
                x: 0, y: 0, width: outer, height: height, clipCornerRadius: 0.5,
                rotationAnimation: .init(
                    fromDegrees: from, toDegrees: to, anchorX: 0, anchorY: 0.5, duration: duration,
                    easeInOut: false, autoreverses: false, repeatForever: false, delay: delay
                )
            ) { content }
        }

        // Already past 6 o'clock: the whole half is revealed.
        guard progress < 0.5 else { return turn(from: 180, to: 180, delay: 0, duration: lifetime, content: ring) }

        let turning = turn(from: progress * 360, to: (progress + rate * lifetime) * 360, delay: 0, duration: lifetime, content: ring)
        let cancel = (0.5 - progress) / rate
        guard cancel < lifetime - 0.1 else { return turning }
        return turn(
            from: 0, to: -360 * rate * (lifetime - cancel), delay: cancel, duration: lifetime - cancel, content: turning
        )
    }


    /// The left cover's rotation. It stays put until the fill reaches 180°, then follows it.
    private static func leftRotation(
        progress: Double, end: Double, rate: Double, lifetime: Double
    ) -> ChronoNode.RotationAnimSpec? {
        if progress >= 0.5 {
            return .init(
                fromDegrees: progress * 360 - 180, toDegrees: end * 360 - 180, anchorX: 1, anchorY: 0.5,
                duration: lifetime, easeInOut: false, autoreverses: false, repeatForever: false
            )
        }
        let delay = (0.5 - progress) / rate
        guard delay < lifetime - 0.1 else { return nil }
        return .init(
            fromDegrees: 0, toDegrees: (end - 0.5) * 360, anchorX: 1, anchorY: 0.5, duration: lifetime - delay,
            easeInOut: false, autoreverses: false, repeatForever: false, delay: delay
        )
    }
}
