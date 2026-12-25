import ChronoArchiveKit
import Foundation

/// Builds the "Green Digits" widget: glowing seven-segment `HH:MM:SS` ported from PhotoRanker's clock.
///
/// The seconds digits are wheels driven by archive animations, so they tick continuously on the GPU with no
/// reloads (see ``DigitWheel``). Timeline entries only re-sync the slower digits to the true time. The glow is a
/// blurred copy of the same live clock, so it ticks in step with the crisp digits.
nonisolated enum GreenDigitsDocument {
    private static let unlit: ChronoColor = "#2BFF7A1A"
    private static let lit: ChronoColor = "#5BFF9A"
    private static let litOutline: ChronoColor = "#FFFFFF59"
    private static let glow: ChronoColor = "#2BFF7ACC"
    private static let caption: ChronoColor = "#8CE6B4"

    /// Creates the document.
    /// - Parameters:
    ///   - deepLink: The URL opened when the widget is tapped.
    ///   - now: The time the timeline starts, rounded down to a whole second.
    ///   - entryCount: How many one-minute re-sync entries to include.
    static func make(deepLink: String, now: Date, entryCount: Int) -> ChronoDocument {
        let base = CountdownTimeline.alignedBase(now)
        let deadline = CountdownTarget.rankingWindowEnd(after: base)
        let steps = CountdownTimeline.steps(
            remainingAtBase: CountdownTarget.remainingSeconds(until: deadline, at: base),
            minutes: entryCount
        )
        let entries = steps.map { step in
            ChronoTimelineEntry(
                id: "s\(step.offset)",
                offsetSeconds: step.offset,
                nodes: mediumNodes(step: step, deadline: deadline),
                smallNodes: smallNodes(step: step, deadline: deadline)
            )
        }
        return ChronoDocument(
            id: "greenDigits",
            title: "Green Digits",
            subtitle: "Seven-segment HH:MM:SS",
            defaultURL: deepLink,
            reloadIntervalSeconds: CountdownTimeline.duration(of: steps),
            background: ChronoGradient(colors: ["#010B07", "#04170F"]),
            entries: entries
        )
    }

    // MARK: - Medium

    private static func mediumNodes(step: CountdownTimeline.Step, deadline: Date) -> [ChronoNode] {
        let origin = (x: 19.0, y: 46.0)
        var nodes = [glowGroup(step: step, origin: origin, scale: 1, pad: 14)]
        nodes.append(.badge(.init(
            text: "LEFT TO RANK", icon: .clock,
            x: 19, y: 12, height: 22, fontSize: 10,
            background: "#0AFF8A22", foreground: "#A6FFD0"
        )))
        nodes.append(.text(.init(
            text: CountdownTarget.longLabel(for: deadline),
            x: 319, y: 16, fontSize: 11, weight: .medium, design: .monospaced, align: .right,
            color: caption
        )))
        nodes.append(contentsOf: SevenSegmentDigits.unlitSegments(origin: origin, scale: 1, color: unlit))
        for (group, label) in ["HOURS", "MINUTES", "SECONDS"].enumerated() {
            nodes.append(.text(.init(
                text: label,
                x: origin.x + SevenSegmentDigits.pairCenter(group: group),
                y: origin.y + SevenSegmentDigits.designHeight + 9,
                fontSize: 9.5, weight: .bold, design: .monospaced, align: .center,
                color: caption
            )))
        }
        nodes.append(LayerSeparator.node)
        nodes.append(contentsOf: SevenSegmentDigits.liveClock(
            step: step, origin: origin, scale: 1, fill: lit, stroke: litOutline
        ))
        return nodes
    }

    // MARK: - Small

    private static func smallNodes(step: CountdownTimeline.Step, deadline: Date) -> [ChronoNode] {
        let scale = 0.5
        let origin = (x: 4.0, y: 58.0)
        var nodes = [glowGroup(step: step, origin: origin, scale: scale, pad: 8)]
        nodes.append(.badge(.init(
            text: "LEFT TO RANK", icon: .clock,
            x: 8, y: 14, height: 20, fontSize: 9,
            background: "#0AFF8A22", foreground: "#A6FFD0"
        )))
        nodes.append(contentsOf: SevenSegmentDigits.unlitSegments(origin: origin, scale: scale, color: unlit))
        for (group, label) in ["HRS", "MIN", "SEC"].enumerated() {
            nodes.append(.text(.init(
                text: label,
                x: origin.x + SevenSegmentDigits.pairCenter(group: group) * scale,
                y: origin.y + SevenSegmentDigits.designHeight * scale + 7,
                fontSize: 8, weight: .bold, design: .monospaced, align: .center,
                color: caption
            )))
        }
        nodes.append(.text(.init(
            text: "until \(CountdownTarget.shortLabel(for: deadline))",
            x: 79, y: 124, fontSize: 11, weight: .semibold, design: .monospaced, align: .center,
            color: caption
        )))
        nodes.append(LayerSeparator.node)
        nodes.append(contentsOf: SevenSegmentDigits.liveClock(
            step: step, origin: origin, scale: scale, fill: lit, stroke: nil
        ))
        return nodes
    }

    // MARK: - Helpers

    /// A blurred copy of the live clock. It's the first node so the background becomes its own layer, which is
    /// identical in every entry and therefore stored once.
    private static func glowGroup(
        step: CountdownTimeline.Step,
        origin: (x: Double, y: Double),
        scale: Double,
        pad: Double
    ) -> ChronoNode {
        let children = SevenSegmentDigits.liveClock(
            step: step, origin: (x: pad, y: pad), scale: scale, fill: glow, stroke: nil
        )
        return ChronoNode.effectGroup(
            x: origin.x - pad, y: origin.y - pad,
            width: SevenSegmentDigits.designWidth * scale + pad * 2,
            height: SevenSegmentDigits.designHeight * scale + pad * 2,
            blurRadius: 5 * scale + 1
        ) {
            children
        }
    }
}
