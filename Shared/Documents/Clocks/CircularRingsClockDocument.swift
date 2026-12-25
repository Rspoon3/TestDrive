import ChronoArchiveKit
import Foundation

/// Builds the "Circular Rings Clock" widget: concentric Apple Watch style rings for hours, minutes and seconds.
///
/// The seconds ring fills continuously and the minutes and hours rings creep forward, all through archive
/// animations (see ``ClockProgressRing``). The digital time's seconds are digit wheels.
nonisolated enum CircularRingsClockDocument {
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
            id: "ringsClock", title: "Circular Rings Clock", subtitle: "Concentric rings for hours, minutes and seconds",
            deepLink: deepLink, now: now, entryCount: entryCount,
            background: ChronoGradient(colors: ["#000000", "#000000"]),
            medium: medium, small: small
        )
    }

    // MARK: - Medium

    private static func medium(step: ClockTimeline.Step) -> [ChronoNode] {
        let center = (x: 84.0, y: 79.0)
        var nodes = rings(center: center, radii: [70, 52, 34], widths: [15, 14, 13], step: step)
        nodes.append(contentsOf: ClockReadout.row(
            ClockReadout.timeCells(step: step, includesSeconds: true), step: step,
            x: 176, y: 20, cellWidth: 18, fontSize: 30, color: "#FFFFFF"
        ))
        let legend: [(String, String, String)] = [
            ("Hours", "12-hour cycle", hours), ("Minutes", "60-minute cycle", minutes), ("Seconds", "60-second cycle", seconds),
        ]
        for (index, entry) in legend.enumerated() {
            let y = 72 + Double(index) * 28
            nodes.append(.circle(.init(cx: 182, cy: y + 8, radius: 5, fill: ChronoColor.solid("#\(entry.2)"))))
            nodes.append(.text(.init(text: entry.0, x: 196, y: y, fontSize: 13, weight: .semibold, color: "#FFFFFF")))
            nodes.append(.text(.init(text: entry.1, x: 196, y: y + 15, fontSize: 10, color: "#8E8E93")))
        }
        return nodes
    }

    // MARK: - Small

    private static func small(step: ClockTimeline.Step) -> [ChronoNode] {
        let center = (x: 79.0, y: 79.0)
        var nodes = rings(center: center, radii: [64, 48, 32], widths: [13, 12, 11], step: step)
        let cells = ClockReadout.timeCells(step: step, includesSeconds: false)
        nodes.append(contentsOf: ClockReadout.row(
            cells, step: step, x: center.x - Double(cells.count) * 4.4, y: center.y - 8.5, cellWidth: 8.8,
            fontSize: 14, color: "#FFFFFF"
        ))
        return nodes
    }

    // MARK: - Rings

    /// The three rings, outermost first.
    private static func rings(
        center: (x: Double, y: Double), radii: [Double], widths: [Double], step: ClockTimeline.Step
    ) -> [ChronoNode] {
        let lifetime = Double(step.lifetime)
        let specs: [(color: String, progress: Double, rate: Double)] = [
            (hours, step.hourProgress, ClockTimeline.hourRate),
            (minutes, step.minuteProgress, ClockTimeline.minuteRate),
            (seconds, step.secondProgress, ClockTimeline.secondRate),
        ]
        var nodes: [ChronoNode] = []
        for (index, spec) in specs.enumerated() {
            nodes.append(contentsOf: ClockProgressRing.nodes(
                center: center, radius: radii[index], lineWidth: widths[index], color: spec.color,
                progress: spec.progress, rate: spec.rate, lifetime: lifetime
            ))
        }
        return nodes
    }
}
