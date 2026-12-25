import ChronoArchiveKit
import Foundation

/// Builds the "Ticking Dial" widget: the original PhotoRanker clock design.
///
/// A "RANKING ENDS IN" header, green seven-segment `HH:MM:SS` with `HOURS / MINUTES / SECONDS` labels, and a rim
/// of 60 marks whose current second lights up. The dial keeps the original's circular geometry, so on a wide
/// widget only the arcs near the left and right edges are visible, as on the original card.
///
/// Everything that ticks is archive-animated and needs no reloads. The seconds digits are wheels (see
/// ``DigitWheel``). The lit mark is a dot in a rotating group that steps counterclockwise six degrees a second,
/// using the same trick: a linear drift of `-6°/s` plus a linear snap-back of `6°` per second is an exact staircase.
nonisolated enum TickingDialDocument {
    private static let mint = "#6EF2C0"
    private static let unlit: ChronoColor = "#2BFF7A1A"
    private static let lit: ChronoColor = "#5BFF9A"
    private static let litOutline: ChronoColor = "#FFFFFF59"
    private static let caption: ChronoColor = "#9EE6BD"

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
                nodes: mediumNodes(step: step),
                smallNodes: smallNodes(step: step)
            )
        }
        return ChronoDocument(
            id: "tickingDial",
            title: "Ticking Dial",
            subtitle: "Classic green digits with a second-ticking rim",
            defaultURL: deepLink,
            reloadIntervalSeconds: CountdownTimeline.duration(of: steps),
            background: ChronoGradient(colors: ["#05301D", "#000000"], startX: 0.5, startY: 0.45, endX: 1, endY: 1),
            entries: entries
        )
    }

    // MARK: - Medium

    private static func mediumNodes(step: CountdownTimeline.Step) -> [ChronoNode] {
        let size = (width: 338.0, height: 158.0)
        let scale = 0.88
        let origin = (x: 37.0, y: 42.0)
        var nodes = dial(size: size)
        nodes.append(contentsOf: header(centerX: 169, top: 17, lineStart: 22, lineEnd: 316, fontSize: 10))
        nodes.append(contentsOf: SevenSegmentDigits.unlitSegments(origin: origin, scale: scale, color: unlit))
        for (group, label) in ["HOURS", "MINUTES", "SECONDS"].enumerated() {
            nodes.append(.text(.init(
                text: label,
                x: origin.x + SevenSegmentDigits.pairCenter(group: group) * scale,
                y: origin.y + SevenSegmentDigits.designHeight * scale + 10,
                fontSize: 9, weight: .bold, design: .monospaced, align: .center, color: caption
            )))
        }
        nodes.append(LayerSeparator.node)
        nodes.append(contentsOf: SevenSegmentDigits.liveClock(
            step: step, origin: origin, scale: scale, fill: lit, stroke: litOutline
        ))
        nodes.append(contentsOf: activeMark(step: step, size: size))
        return nodes
    }

    // MARK: - Small

    private static func smallNodes(step: CountdownTimeline.Step) -> [ChronoNode] {
        let size = (width: 158.0, height: 158.0)
        let scale = 0.46
        let origin = (x: 10.0, y: 62.0)
        var nodes = dial(size: size)
        nodes.append(contentsOf: header(centerX: 79, top: 24, lineStart: 14, lineEnd: 144, fontSize: 8.5))
        nodes.append(contentsOf: SevenSegmentDigits.unlitSegments(origin: origin, scale: scale, color: unlit))
        for (group, label) in ["HRS", "MIN", "SEC"].enumerated() {
            nodes.append(.text(.init(
                text: label,
                x: origin.x + SevenSegmentDigits.pairCenter(group: group) * scale,
                y: origin.y + SevenSegmentDigits.designHeight * scale + 8,
                fontSize: 7.5, weight: .bold, design: .monospaced, align: .center, color: caption
            )))
        }
        nodes.append(LayerSeparator.node)
        nodes.append(contentsOf: SevenSegmentDigits.liveClock(
            step: step, origin: origin, scale: scale, fill: lit, stroke: nil
        ))
        nodes.append(contentsOf: activeMark(step: step, size: size))
        return nodes
    }

    // MARK: - Dial

    /// The original dial's radius, which depends on the canvas.
    private static func dialRadius(size: (width: Double, height: Double)) -> Double {
        min(size.width, max(size.width * 0.48, size.height * 0.43))
    }

    /// The constant dial: green light, four faint rings, and 60 dim marks (every fifth larger). Only the marks that
    /// fall on the canvas are drawn.
    private static func dial(size: (width: Double, height: Double)) -> [ChronoNode] {
        let center = (x: size.width / 2, y: size.height / 2)
        let radius = dialRadius(size: size)
        var nodes = RadialGlow.nodes(
            center: center, radius: max(size.width, size.height) * 0.5, rgb: "10B981", peak: 0.34
        )
        for scale in [0.58, 0.85, 0.92, 1.07] {
            nodes.append(.circle(.init(
                cx: center.x, cy: center.y, radius: radius * scale,
                stroke: ChronoColor.solid("\(mint)1C"), lineWidth: 0.7
            )))
        }
        for mark in 0..<60 {
            let point = markPosition(second: mark, center: center, radius: radius * 0.91)
            guard point.x > -4, point.x < size.width + 4, point.y > -4, point.y < size.height + 4 else { continue }
            let isMajor = mark.isMultiple(of: 5)
            nodes.append(.circle(.init(
                cx: point.x, cy: point.y, radius: isMajor ? 2.2 : 1.2,
                fill: ChronoColor.solid(isMajor ? "\(mint)59" : "\(mint)2B")
            )))
        }
        return nodes
    }

    /// The lit mark. It sits at the current second and steps one mark counterclockwise every second, forever.
    private static func activeMark(step: CountdownTimeline.Step, size: (width: Double, height: Double)) -> [ChronoNode] {
        let center = (x: size.width / 2, y: size.height / 2)
        let markRadius = dialRadius(size: size) * 0.91
        let second = step.remaining % 60
        let side = (markRadius + 8) * 2
        let local = markPosition(second: second, center: (x: side / 2, y: side / 2), radius: markRadius)
        let dot = ChronoNode.circle(.init(
            cx: local.x, cy: local.y, radius: 3.2, fill: ChronoColor.solid(mint), stroke: "#FFFFFF80", lineWidth: 0.8
        ))

        // Nothing moves once the countdown is over.
        guard step.mode != .frozen else {
            return [.circle(.init(
                cx: center.x + local.x - side / 2, cy: center.y + local.y - side / 2, radius: 3.2,
                fill: ChronoColor.solid(mint), stroke: "#FFFFFF80", lineWidth: 0.8
            ))]
        }

        return [
            ChronoNode.effectGroup(
                x: center.x - side / 2, y: center.y - side / 2, width: side, height: side,
                rotationAnimation: .init(fromDegrees: 0, toDegrees: -360, duration: 60, easeInOut: false, autoreverses: false)
            ) {
                ChronoNode.effectGroup(
                    x: 0, y: 0, width: side, height: side,
                    rotationAnimation: .init(fromDegrees: 0, toDegrees: 6, duration: 1, easeInOut: false, autoreverses: false)
                ) {
                    dot
                }
            },
        ]
    }

    /// Where mark `second` sits: mark 0 is at 12 o'clock and the rest run clockwise.
    private static func markPosition(
        second: Int,
        center: (x: Double, y: Double),
        radius: Double
    ) -> (x: Double, y: Double) {
        let angle = Double(second) * 6 * .pi / 180
        return (x: center.x + sin(angle) * radius, y: center.y - cos(angle) * radius)
    }

    // MARK: - Header

    /// `—— RANKING ENDS IN ——`
    private static func header(centerX: Double, top: Double, lineStart: Double, lineEnd: Double, fontSize: Double) -> [ChronoNode] {
        let textHalfWidth = fontSize * 5.2
        let lineY = top + fontSize * 0.55
        return [
            .roundedRect(.init(
                x: lineStart, y: lineY, width: max(0, centerX - textHalfWidth - 8 - lineStart), height: 1,
                cornerRadius: 0.5, fill: ChronoColor.solid("\(mint)59")
            )),
            .text(.init(
                text: "RANKING ENDS IN",
                x: centerX, y: top, fontSize: fontSize, weight: .bold, design: .monospaced, align: .center,
                color: ChronoColor.solid(mint)
            )),
            .roundedRect(.init(
                x: centerX + textHalfWidth + 8, y: lineY, width: max(0, lineEnd - (centerX + textHalfWidth + 8)), height: 1,
                cornerRadius: 0.5, fill: ChronoColor.solid("\(mint)59")
            )),
        ]
    }
}
