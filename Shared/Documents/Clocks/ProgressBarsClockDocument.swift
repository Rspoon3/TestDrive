import ChronoArchiveKit
import Foundation

/// Builds the "Progress Bar Clock" widget: horizontal bars for hours, minutes and seconds.
///
/// Each fill is a rounded rectangle sliding right inside a clipped track at the exact pace of its cycle, so
/// the seconds bar creeps across smoothly and resets as the minute turns. The seconds value is a digit wheel.
nonisolated enum ProgressBarsClockDocument {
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
            id: "barsClock", title: "Progress Bar Clock", subtitle: "Horizontal bars show time flow",
            deepLink: deepLink, now: now, entryCount: entryCount,
            background: ChronoGradient(colors: ["#000000", "#000000"]),
            medium: { bars(step: $0, left: 20, width: 298, headerSize: 24, labelSize: 12, top: 44, pitch: 38) },
            small: { bars(step: $0, left: 14, width: 130, headerSize: 18, labelSize: 10, top: 36, pitch: 40) }
        )
    }

    // MARK: - Layout

    private static func bars(
        step: ClockTimeline.Step, left: Double, width: Double, headerSize: Double, labelSize: Double,
        top: Double, pitch: Double
    ) -> [ChronoNode] {
        let lifetime = Double(step.lifetime)
        let cell = labelSize * 0.62
        let headerCell = headerSize * 0.6
        let headerCells = ClockReadout.timeCells(step: step, includesSeconds: true)
        var nodes = ClockReadout.row(
            headerCells, step: step, x: left, y: 8, cellWidth: headerCell, fontSize: headerSize, color: "#FFFFFF"
        )

        let rows: [(label: String, color: String, progress: Double, rate: Double, value: [ClockReadout.Cell])] = [
            ("Hours", hours, step.hourProgress, ClockTimeline.hourRate, fixed("\(step.hour12) / 12")),
            ("Minutes", minutes, step.minuteProgress, ClockTimeline.minuteRate, fixed("\(step.minute) / 60")),
            ("Seconds", seconds, step.secondProgress, ClockTimeline.secondRate,
             [.secondsTens, .secondsOnes] + fixed(" / 60")),
        ]
        for (index, row) in rows.enumerated() {
            let y = top + Double(index) * pitch
            nodes.append(.text(.init(text: row.label, x: left, y: y, fontSize: labelSize, weight: .semibold, color: "#FFFFFF")))
            nodes.append(contentsOf: ClockReadout.row(
                row.value, step: step, x: left + width - Double(row.value.count) * cell, y: y, cellWidth: cell,
                fontSize: labelSize, color: ChronoColor.solid("#\(row.color)")
            ))
            nodes.append(contentsOf: bar(
                x: left, y: y + labelSize * 1.6, width: width, color: row.color,
                progress: row.progress, rate: row.rate, lifetime: lifetime
            ))
        }
        return nodes
    }

    // MARK: - Bar

    /// A track with a fill that is `progress` full at the start and keeps filling at `rate` per second.
    private static func bar(
        x: Double, y: Double, width: Double, color: String, progress: Double, rate: Double, lifetime: Double
    ) -> [ChronoNode] {
        let height = 9.0
        let end = progress + rate * lifetime
        return [
            .roundedRect(.init(x: x, y: y, width: width, height: height, cornerRadius: height / 2, fill: "#FFFFFF2E")),
            ChronoNode.effectGroup(x: x, y: y, width: width, height: height, clipCornerRadius: height / 2) {
                ChronoNode.effectGroup(
                    x: 0, y: 0, width: width, height: height,
                    offsetAnimation: .init(
                        fromX: -width * (1 - progress), toX: -width * (1 - end), duration: lifetime,
                        easeInOut: false, autoreverses: false, repeatForever: false
                    )
                ) {
                    ChronoNode.roundedRect(.init(
                        x: 0, y: 0, width: width, height: height, cornerRadius: height / 2,
                        gradient: ChronoGradient(colors: [ChronoColor.solid("#\(color)B3"), ChronoColor.solid("#\(color)")], endX: 1, endY: 0)
                    ))
                }
            },
        ]
    }

    private static func fixed(_ text: String) -> [ClockReadout.Cell] {
        text.map { .fixed(String($0)) }
    }
}
