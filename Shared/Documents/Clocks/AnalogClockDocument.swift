import ChronoArchiveKit
import Foundation

/// Builds the "Classic Clock" widget: a white dial with numerals 1 to 12, black hour and minute hands, and an
/// orange sweeping second hand, in the style of the stock Clock app.
///
/// Every hand is a group with one linear rotation that runs for the life of its entry, so the hands move
/// continuously at the display's refresh rate with no timeline reloads.
nonisolated enum AnalogClockDocument {
    private static let ink: ChronoColor = "#1C1C1E"
    private static let accent: ChronoColor = "#FF9500"

    /// Creates the document.
    /// - Parameters:
    ///   - deepLink: The URL opened when the widget is tapped.
    ///   - now: The time the timeline starts.
    ///   - entryCount: How many one-minute entries to include.
    static func make(deepLink: String, now: Date, entryCount: Int) -> ChronoDocument {
        ClockTimeline.document(
            id: "analogClock", title: "Classic Clock", subtitle: "Numerals, two hands and a second hand",
            deepLink: deepLink, now: now, entryCount: entryCount,
            background: ChronoGradient(colors: ["#000000", "#000000"]),
            medium: { dial(center: (x: 169, y: 79), radius: 72, step: $0) },
            small: { dial(center: (x: 79, y: 79), radius: 70, step: $0) }
        )
    }

    // MARK: - Dial

    private static func dial(center: (x: Double, y: Double), radius: Double, step: ClockTimeline.Step) -> [ChronoNode] {
        var nodes: [ChronoNode] = [
            .circle(.init(cx: center.x, cy: center.y, radius: radius, fill: "#F7F7F7")),
            .circle(.init(cx: center.x, cy: center.y, radius: radius - 0.5, stroke: "#C7C7CC", lineWidth: 1)),
        ]

        for mark in 0..<60 {
            let isHour = mark.isMultiple(of: 5)
            let point = position(angle: Double(mark) * 6, center: center, radius: radius * 0.93)
            nodes.append(.circle(.init(
                cx: point.x, cy: point.y, radius: isHour ? radius * 0.022 : radius * 0.012,
                fill: isHour ? "#1C1C1E" : "#8E8E93"
            )))
        }

        let fontSize = radius * 0.23
        for hour in 1...12 {
            let point = position(angle: Double(hour) * 30, center: center, radius: radius * 0.74)
            nodes.append(.text(.init(
                text: String(hour), x: point.x, y: point.y - fontSize * 0.62, fontSize: fontSize,
                weight: .medium, design: .rounded, align: .center, color: ink
            )))
        }

        // The hands change every entry, so keep the constant dial in its own shared layer.
        nodes.append(LayerSeparator.node)
        let lifetime = Double(step.lifetime)
        nodes.append(hand(
            center: center, radius: radius, length: 0.50, tail: 0.10, width: 0.085, color: ink,
            from: step.hourProgress * 360, rate: ClockTimeline.hourRate * 360, lifetime: lifetime
        ))
        nodes.append(hand(
            center: center, radius: radius, length: 0.80, tail: 0.10, width: 0.06, color: ink,
            from: step.minuteProgress * 360, rate: ClockTimeline.minuteRate * 360, lifetime: lifetime
        ))
        nodes.append(hand(
            center: center, radius: radius, length: 0.88, tail: 0.20, width: 0.026, color: accent,
            from: step.secondProgress * 360, rate: ClockTimeline.secondRate * 360, lifetime: lifetime
        ))
        nodes.append(.circle(.init(cx: center.x, cy: center.y, radius: radius * 0.06, fill: ink)))
        nodes.append(.circle(.init(cx: center.x, cy: center.y, radius: radius * 0.035, fill: accent)))
        return nodes
    }

    // MARK: - Hands

    /// A hand pointing at `from` degrees that turns at `rate` degrees per second for `lifetime` seconds.
    private static func hand(
        center: (x: Double, y: Double),
        radius: Double,
        length: Double,
        tail: Double,
        width: Double,
        color: ChronoColor,
        from: Double,
        rate: Double,
        lifetime: Double
    ) -> ChronoNode {
        let side = radius * 2
        let bar = radius * width
        return ChronoNode.effectGroup(
            x: center.x - radius, y: center.y - radius, width: side, height: side,
            rotationAnimation: .init(
                fromDegrees: from, toDegrees: from + rate * lifetime, duration: lifetime,
                easeInOut: false, autoreverses: false, repeatForever: false
            )
        ) {
            ChronoNode.roundedRect(.init(
                x: radius - bar / 2, y: radius - radius * length, width: bar,
                height: radius * (length + tail), cornerRadius: bar / 2, fill: color
            ))
        }
    }

    /// Where `angle` degrees clockwise from 12 o'clock falls on a circle.
    private static func position(angle: Double, center: (x: Double, y: Double), radius: Double) -> (x: Double, y: Double) {
        let radians = angle * .pi / 180
        return (x: center.x + sin(radians) * radius, y: center.y - cos(radians) * radius)
    }
}
