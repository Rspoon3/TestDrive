import ChronoArchiveKit
import Foundation

/// Moves a node around a ``ClockEdgePath`` at a steady speed, using only archive animations.
///
/// An animation interpolates from one value to another, so a path with corners is built from legs. The ball sits
/// inside one wrapper group per leg, innermost first. A straight leg slides it along the edge. A corner turns it
/// about the corner's center. Every wrapper's frame is the whole canvas, so each leg works in canvas
/// coordinates, whatever the legs inside it did.
///
/// A leg's motion must stop when the leg ends, but that would rely on the host holding a finished animation's
/// final value. Instead each leg uses two animations that never end inside the entry: one starts the motion when
/// the leg begins, and a second, opposite one starts when the leg ends and cancels it. Their sum ramps up and then
/// stays flat. An animation's delay holds its starting value until the leg begins.
nonisolated enum EdgeBallMotion {

    /// Wraps a node so it travels along the path.
    /// - Parameters:
    ///   - node: The node, drawn at the path point at `distance`.
    ///   - path: The outline to follow.
    ///   - distance: Where on the outline the node starts.
    ///   - speed: How fast it moves, in points per second.
    ///   - lifetime: How many seconds the motion lasts.
    ///   - canvas: The canvas size.
    static func wrap(
        _ node: ChronoNode,
        along path: ClockEdgePath,
        from distance: Double,
        speed: Double,
        lifetime: Double,
        canvas: (width: Double, height: Double)
    ) -> ChronoNode {
        var result = node
        var (index, offset) = path.segmentIndex(at: distance)
        var elapsed = 0.0

        func group(_ node: ChronoNode, offset: ChronoNode.OffsetAnimSpec? = nil, rotation: ChronoNode.RotationAnimSpec? = nil) -> ChronoNode {
            ChronoNode.effectGroup(
                x: 0, y: 0, width: canvas.width, height: canvas.height,
                offsetAnimation: offset, rotationAnimation: rotation
            ) { node }
        }

        while elapsed < lifetime - 0.1 {
            let segment = path.segments[index]
            let duration = (segment.length - offset) / speed
            if duration > 0.02 {
                let remaining = lifetime - elapsed
                let leftover = lifetime - elapsed - duration
                switch segment.kind {
                case .straight(_, let direction):
                    result = group(result, offset: line(direction, speed: speed, delay: elapsed, duration: remaining))
                    if leftover > 0.1 {
                        result = group(result, offset: line(direction, speed: -speed, delay: elapsed + duration, duration: leftover))
                    }
                case .corner(let center, _):
                    let anchor = (x: center.x / canvas.width, y: center.y / canvas.height)
                    let turn = speed / path.radius * 180 / .pi
                    result = group(result, rotation: turning(turn, about: anchor, delay: elapsed, duration: remaining))
                    if leftover > 0.1 {
                        result = group(result, rotation: turning(-turn, about: anchor, delay: elapsed + duration, duration: leftover))
                    }
                }
            }
            elapsed += max(duration, 0)
            index = (index + 1) % path.segments.count
            offset = 0
        }
        return result
    }

    // MARK: - Private Helpers

    private static func line(
        _ direction: ClockEdgePath.Point, speed: Double, delay: Double, duration: Double
    ) -> ChronoNode.OffsetAnimSpec {
        .init(
            fromX: 0, fromY: 0, toX: direction.x * speed * duration, toY: direction.y * speed * duration,
            duration: duration, easeInOut: false, autoreverses: false, repeatForever: false, delay: delay
        )
    }

    private static func turning(
        _ degreesPerSecond: Double, about anchor: (x: Double, y: Double), delay: Double, duration: Double
    ) -> ChronoNode.RotationAnimSpec {
        .init(
            fromDegrees: 0, toDegrees: degreesPerSecond * duration, anchorX: anchor.x, anchorY: anchor.y,
            duration: duration, easeInOut: false, autoreverses: false, repeatForever: false, delay: delay
        )
    }
}
