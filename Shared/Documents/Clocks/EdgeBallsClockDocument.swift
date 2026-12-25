import ChronoArchiveKit
import Foundation

/// Builds the "Rectangular Path Clock" widget: balls ride a rounded rectangle, with 1 to 12 around the edge.
///
/// The hour and minute balls sit at their exact place and step forward with each entry. The seconds ball laps
/// the outline once a minute through archive animations (see ``EdgeBallMotion``), and its digits are wheels.
nonisolated enum EdgeBallsClockDocument {
    private static let hours = "FF9F0A"
    private static let minutes = "0A84FF"
    private static let seconds = "30D158"

    /// Creates the document.
    /// - Parameters:
    ///   - deepLink: The URL opened when the widget is tapped.
    ///   - now: The time the timeline starts.
    ///   - entryCount: How many one-minute entries to include.
    static func make(deepLink: String, now: Date, entryCount: Int) -> ChronoDocument {
        ClockTimeline.document(
            id: "edgeBallsClock", title: "Rectangular Path Clock", subtitle: "Balls travel along a rounded rectangle",
            deepLink: deepLink, now: now, entryCount: entryCount,
            background: ChronoGradient(colors: ["#000000", "#000000"]),
            medium: { face(
                step: $0, canvas: (338, 158), rect: (x: 16, y: 16, width: 306, height: 126), cornerRadius: 44,
                balls: (12, 8.5, 5.5), numeralSize: 13, readoutSize: 26, includesSeconds: true
            ) },
            small: { face(
                step: $0, canvas: (158, 158), rect: (x: 16, y: 16, width: 126, height: 126), cornerRadius: 40,
                balls: (11, 8, 5), numeralSize: 12, readoutSize: 20, includesSeconds: false
            ) }
        )
    }

    // MARK: - Face

    private static func face(
        step: ClockTimeline.Step,
        canvas: (width: Double, height: Double),
        rect: (x: Double, y: Double, width: Double, height: Double),
        cornerRadius: Double,
        balls: (hour: Double, minute: Double, second: Double),
        numeralSize: Double,
        readoutSize: Double,
        includesSeconds: Bool
    ) -> [ChronoNode] {
        let path = ClockEdgePath(rect: rect, cornerRadius: cornerRadius)
        var nodes: [ChronoNode] = [
            .roundedRect(.init(
                x: rect.x, y: rect.y, width: rect.width, height: rect.height, cornerRadius: path.radius,
                stroke: "#FFFFFF33", lineWidth: 1.5
            )),
        ]
        for hour in 1...12 {
            let point = path.hourPosition(for: hour)
            nodes.append(.text(.init(
                text: String(hour), x: point.x, y: point.y - numeralSize * 0.62, fontSize: numeralSize,
                weight: .bold, design: .rounded, align: .center, color: "#FFFFFF"
            )))
        }

        // The balls and digits change every entry, so keep the constant outline in its own shared layer.
        nodes.append(LayerSeparator.node)
        nodes.append(contentsOf: ball(at: path.timePosition(for: step.hourProgress), radius: balls.hour, color: hours))
        nodes.append(contentsOf: ball(at: path.timePosition(for: step.minuteProgress), radius: balls.minute, color: minutes))

        let cells = ClockReadout.timeCells(step: step, includesSeconds: includesSeconds)
        let cellWidth = readoutSize * 0.6
        nodes.append(contentsOf: ClockReadout.row(
            cells, step: step, x: rect.x + rect.width / 2 - Double(cells.count) * cellWidth / 2,
            y: rect.y + rect.height / 2 - readoutSize * 0.65, cellWidth: cellWidth, fontSize: readoutSize,
            color: "#FFFFFF"
        ))

        let distance = path.topCenterOffset + step.secondProgress * path.perimeter
        let start = path.point(at: distance)
        let moving = ChronoNode.effectGroup(x: 0, y: 0, width: canvas.width, height: canvas.height) {
            ball(at: start, radius: balls.second, color: seconds)
        }
        nodes.append(EdgeBallMotion.wrap(
            moving, along: path, from: distance, speed: path.perimeter * ClockTimeline.secondRate,
            lifetime: Double(step.lifetime), canvas: canvas
        ))
        return nodes
    }

    // MARK: - Ball

    /// A ball with a soft halo.
    private static func ball(at point: ClockEdgePath.Point, radius: Double, color: String) -> [ChronoNode] {
        [
            .circle(.init(cx: point.x, cy: point.y, radius: radius * 1.9, fill: ChronoColor.solid("#\(color)22"))),
            .circle(.init(cx: point.x, cy: point.y, radius: radius * 1.4, fill: ChronoColor.solid("#\(color)40"))),
            .circle(.init(cx: point.x, cy: point.y, radius: radius, fill: ChronoColor.solid("#\(color)"))),
        ]
    }
}
