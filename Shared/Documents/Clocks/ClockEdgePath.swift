import Foundation

/// A rounded rectangle that balls travel around, measured in distance along its outline.
///
/// Distance zero is the left end of the top edge, and distance grows clockwise. A ball at 12 o'clock is half a top
/// edge along. Positions are exact, and ``segments`` lets a moving ball be split into its straight and curved legs.
nonisolated struct ClockEdgePath {

    // MARK: - Types

    /// A point on the canvas.
    struct Point {
        var x: Double
        var y: Double
    }

    /// One leg of the outline.
    struct Segment {
        enum Kind {
            /// A straight edge starting at `from` and heading along the unit vector `direction`.
            case straight(from: Point, direction: Point)

            /// A quarter-circle around `center`, starting in the direction of the unit vector `start`.
            case corner(center: Point, start: Point)
        }

        let kind: Kind

        /// The distance along the outline at which this leg begins.
        let start: Double

        /// How long the leg is.
        let length: Double
    }

    // MARK: - Properties

    /// The legs in clockwise order: top, top-right, right, bottom-right, bottom, bottom-left, left, top-left.
    let segments: [Segment]

    /// The corner radius after clamping to the rectangle's size.
    let radius: Double

    /// The total length of the outline.
    let perimeter: Double

    /// The distance to the middle of the top edge, where 12 o'clock sits.
    let topCenterOffset: Double

    // MARK: - Initializer

    /// Creates the outline.
    /// - Parameters:
    ///   - rect: The rectangle's origin and size.
    ///   - cornerRadius: The requested corner radius. It is clamped so the corners fit.
    init(rect: (x: Double, y: Double, width: Double, height: Double), cornerRadius: Double) {
        let radius = min(cornerRadius, min(rect.width / 2, rect.height / 2))
        let top = rect.width - 2 * radius
        let side = rect.height - 2 * radius
        let arc = radius * .pi / 2
        let left = rect.x, right = rect.x + rect.width, upper = rect.y, lower = rect.y + rect.height

        let kinds: [(Segment.Kind, Double)] = [
            (.straight(from: Point(x: left + radius, y: upper), direction: Point(x: 1, y: 0)), top),
            (.corner(center: Point(x: right - radius, y: upper + radius), start: Point(x: 0, y: -1)), arc),
            (.straight(from: Point(x: right, y: upper + radius), direction: Point(x: 0, y: 1)), side),
            (.corner(center: Point(x: right - radius, y: lower - radius), start: Point(x: 1, y: 0)), arc),
            (.straight(from: Point(x: right - radius, y: lower), direction: Point(x: -1, y: 0)), top),
            (.corner(center: Point(x: left + radius, y: lower - radius), start: Point(x: 0, y: 1)), arc),
            (.straight(from: Point(x: left, y: lower - radius), direction: Point(x: 0, y: -1)), side),
            (.corner(center: Point(x: left + radius, y: upper + radius), start: Point(x: -1, y: 0)), arc),
        ]
        var start = 0.0
        var segments: [Segment] = []
        for (kind, length) in kinds {
            segments.append(Segment(kind: kind, start: start, length: length))
            start += length
        }
        self.segments = segments
        self.radius = radius
        self.perimeter = start
        self.topCenterOffset = top / 2
    }

    // MARK: - Public Helpers

    /// The point at a distance along the outline, wrapping around.
    /// - Parameter distance: How far along, in points.
    func point(at distance: Double) -> Point {
        let wrapped = (distance.truncatingRemainder(dividingBy: perimeter) + perimeter).truncatingRemainder(dividingBy: perimeter)
        let segment = segments.last { $0.start <= wrapped } ?? segments[0]
        return position(in: segment, offset: wrapped - segment.start)
    }

    /// The point `fraction` of the way around, counted from 12 o'clock.
    /// - Parameter fraction: A value in `0..<1`.
    func timePosition(for fraction: Double) -> Point {
        point(at: topCenterOffset + fraction * perimeter)
    }

    /// The point for an hour label, with 12 at the top.
    /// - Parameter hour: `1...12`.
    func hourPosition(for hour: Int) -> Point {
        timePosition(for: Double(hour % 12) / 12)
    }

    /// The leg containing a distance, and how far into it the distance is.
    func segmentIndex(at distance: Double) -> (index: Int, offset: Double) {
        let wrapped = (distance.truncatingRemainder(dividingBy: perimeter) + perimeter).truncatingRemainder(dividingBy: perimeter)
        let index = segments.lastIndex { $0.start <= wrapped } ?? 0
        return (index, wrapped - segments[index].start)
    }

    // MARK: - Private Helpers

    private func position(in segment: Segment, offset: Double) -> Point {
        switch segment.kind {
        case .straight(let from, let direction):
            return Point(x: from.x + direction.x * offset, y: from.y + direction.y * offset)
        case .corner(let center, let start):
            // Rotate the start vector clockwise on screen, where y grows downward.
            let angle = radius > 0 ? offset / radius : 0
            return Point(
                x: center.x + radius * (start.x * cos(angle) - start.y * sin(angle)),
                y: center.y + radius * (start.x * sin(angle) + start.y * cos(angle))
            )
        }
    }
}
