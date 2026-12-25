import ChronoArchiveKit
import Foundation

/// Builds the "Aperture Countdown" widget: the `DAYS / HOURS / MINUTES / SECONDS` readout from
/// PhotoRanker's reveal, over its emerald metallic aperture.
///
/// The reveal's date-to-digits morph and travelling highlights are intro-only, so this is the settled
/// readout. Each digit sits in its own fixed slot so changing a number never shifts its neighbors. The seconds
/// digits are wheels driven by archive animations (see ``DigitWheel``), so they tick continuously with no reloads.
nonisolated enum ApertureDocument {
    private static let green = "#8CFFA6"
    private static let white: ChronoColor = "#FFFFFF"
    private static let units = ["DAYS", "HOURS", "MINUTES", "SECONDS"]

    /// Distance between the two digits of a field, and the size of one digit's window.
    private static let digitSpacing = 23.0
    private static let cell = (width: 24.0, height: 44.0, fontSize: 34.0)

    /// Creates the document.
    /// - Parameters:
    ///   - deepLink: The URL opened when the widget is tapped.
    ///   - now: The time the timeline starts, rounded down to a whole second.
    ///   - entryCount: How many one-minute re-sync entries to include.
    static func make(deepLink: String, now: Date, entryCount: Int) -> ChronoDocument {
        let base = CountdownTimeline.alignedBase(now)
        let deadline = CountdownTarget.deadline(after: base)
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
            id: "aperture",
            title: "Aperture Countdown",
            subtitle: "Days, hours, minutes, seconds",
            defaultURL: deepLink,
            reloadIntervalSeconds: CountdownTimeline.duration(of: steps),
            background: ChronoGradient(colors: ["#031A0F", "#000000"], startX: 0.5, startY: 0.2, endX: 0.5, endY: 1),
            entries: entries
        )
    }

    // MARK: - Medium

    private static func mediumNodes(step: CountdownTimeline.Step, deadline: Date) -> [ChronoNode] {
        let size = (width: 338.0, height: 158.0)
        let center = (x: 169.0, y: 70.0)
        var nodes = glows(size: size, center: center)
        nodes.append(contentsOf: rings(center: center, radius: min(size.width * 0.66, size.height * 0.9)))
        nodes.append(.text(.init(
            text: "RANKING ENDS IN",
            x: 169, y: 14, fontSize: 10, weight: .semibold, design: .monospaced, align: .center,
            color: "#B8FFD0"
        )))
        let width = 277.0
        let left = (size.width - width) / 2
        let centers = (0..<4).map { left + (Double($0) + 0.5) * width / 4 }
        for (index, unit) in units.enumerated() {
            nodes.append(.text(.init(
                text: unit, x: centers[index], y: 100,
                fontSize: 9.5, weight: .semibold, design: .monospaced, align: .center, color: "#C8FFE0"
            )))
            if index < 3 {
                nodes.append(.text(.init(
                    text: ":", x: centers[index] + width / 8, y: 48,
                    fontSize: 30, weight: .medium, align: .center, color: white
                )))
            }
        }
        nodes.append(.text(.init(
            text: "until \(CountdownTarget.longLabel(for: deadline))",
            x: 169, y: 128, fontSize: 11, weight: .medium, design: .monospaced, align: .center,
            color: "#8CFFA6B3"
        )))
        nodes.append(LayerSeparator.node)
        nodes.append(contentsOf: readout(step: step, centers: centers, tops: [50, 50, 50, 50]))
        return nodes
    }

    // MARK: - Small

    /// Fields stack two by two so the digits stay large: days and hours above, minutes and seconds below.
    private static func smallNodes(step: CountdownTimeline.Step, deadline: Date) -> [ChronoNode] {
        let size = (width: 158.0, height: 158.0)
        let center = (x: 79.0, y: 70.0)
        var nodes = glows(size: size, center: center)
        nodes.append(contentsOf: rings(center: center, radius: min(size.width * 0.66, size.height * 0.9)))
        let columns = [40.0, 118.0]
        let rows = [(digitTop: 14.0, labelTop: 54.0), (digitTop: 80.0, labelTop: 120.0)]
        for (index, unit) in units.enumerated() {
            nodes.append(.text(.init(
                text: unit, x: columns[index % 2], y: rows[index / 2].labelTop,
                fontSize: 9, weight: .semibold, design: .monospaced, align: .center, color: "#C8FFE0"
            )))
        }
        nodes.append(LayerSeparator.node)
        nodes.append(contentsOf: readout(
            step: step,
            centers: (0..<4).map { columns[$0 % 2] },
            tops: (0..<4).map { rows[$0 / 2].digitTop }
        ))
        return nodes
    }

    // MARK: - Helpers

    /// The four fields. Days, hours and minutes are static for the life of an entry. The seconds field follows the
    /// entry's mode: two wheels, one wheel and a static tens digit, or two static digits.
    private static func readout(step: CountdownTimeline.Step, centers: [Double], tops: [Double]) -> [ChronoNode] {
        let fields = CountdownTarget.Fields(totalSeconds: step.remaining)
        var nodes: [ChronoNode] = []
        for (index, value) in [fields.days, fields.hours, fields.minutes].enumerated() {
            nodes.append(contentsOf: staticPair(value: value, centerX: centers[index], top: tops[index]))
        }

        let tensX = centers[3] - digitSpacing / 2
        let onesX = centers[3] + digitSpacing / 2
        let top = tops[3]
        switch step.mode {
        case .minute:
            nodes.append(wheel(centerX: tensX, top: top, start: fields.seconds / 10, modulus: 6, stepSeconds: 10))
        case .tensStatic, .frozen:
            nodes.append(staticDigit(fields.seconds / 10, centerX: tensX, top: top))
        }
        if step.mode == .frozen {
            nodes.append(staticDigit(fields.seconds % 10, centerX: onesX, top: top))
        } else {
            nodes.append(wheel(centerX: onesX, top: top, start: fields.seconds % 10, modulus: 10, stepSeconds: 1))
        }
        return nodes
    }

    /// Two digits, each centered in its own slot. Three-digit day counts show their last two digits.
    private static func staticPair(value: Int, centerX: Double, top: Double) -> [ChronoNode] {
        let text = String(format: "%02d", value % 100)
        return text.enumerated().map { index, character in
            staticDigit(Int(String(character)) ?? 0, centerX: centerX + (index == 0 ? -digitSpacing / 2 : digitSpacing / 2), top: top)
        }
    }

    private static func staticDigit(_ digit: Int, centerX: Double, top: Double) -> ChronoNode {
        .text(.init(
            text: String(digit), x: centerX, y: top,
            fontSize: cell.fontSize, weight: .medium, align: .center, color: white
        ))
    }

    private static func wheel(centerX: Double, top: Double, start: Int, modulus: Int, stepSeconds: Double) -> ChronoNode {
        DigitWheel.node(
            viewport: (x: centerX - cell.width / 2, y: top - 2, width: cell.width, height: cell.height),
            startDigit: start, modulus: modulus, stepSeconds: stepSeconds
        ) { digit, slotTop in
            [.text(.init(
                text: String(digit), x: cell.width / 2, y: slotTop + 2,
                fontSize: cell.fontSize, weight: .medium, align: .center, color: white
            ))]
        }
    }

    /// Emerald light entering from both sides, as in the original aperture.
    private static func glows(size: (width: Double, height: Double), center: (x: Double, y: Double)) -> [ChronoNode] {
        let radius = size.height * 0.62
        return RadialGlow.nodes(center: (x: size.width * 0.12, y: center.y + 12), radius: radius, rgb: "8CFFA6", peak: 0.42)
            + RadialGlow.nodes(center: (x: size.width * 0.88, y: center.y - 12), radius: radius, rgb: "8CFFA6", peak: 0.42)
    }

    /// Dark machined rings with a mint hairline, and 24 small slots between them.
    private static func rings(center: (x: Double, y: Double), radius: Double) -> [ChronoNode] {
        var nodes: [ChronoNode] = []
        for ratio in [0.73, 0.77, 0.96, 1.0, 1.04] {
            let r = radius * ratio
            nodes.append(.circle(.init(cx: center.x, cy: center.y, radius: r, stroke: "#000000D1", lineWidth: r * 0.04)))
            nodes.append(.circle(.init(cx: center.x, cy: center.y, radius: r, stroke: ChronoColor.solid("\(green)73"), lineWidth: 1)))
        }
        for slot in 0..<24 {
            let angle = Double(slot) * .pi / 12
            nodes.append(.circle(.init(
                cx: center.x + sin(angle) * radius * 0.86,
                cy: center.y - cos(angle) * radius * 0.86,
                radius: 2.4, fill: "#000000C7"
            )))
        }
        return nodes
    }
}
