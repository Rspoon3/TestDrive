import ChronoArchiveKit
import Foundation

/// Six beveled seven-segment digits (`HH:MM:SS`) as widget nodes.
///
/// Ported from the PhotoRanker clock's `ClockDigits`, whose geometry lives in a 300 × 72 design space.
/// Segments are drawn as rounded bars. Hours intentionally run past 24 so the clock never wraps at midnight.
/// The two seconds digits can be live wheels (see ``DigitWheel``) so they tick without timeline reloads.
nonisolated enum SevenSegmentDigits {
    /// Size of the design space the segment geometry is authored in.
    static let designWidth = 300.0
    static let designHeight = 72.0

    /// Width of one digit in design space.
    static let digitWidth = 38.0

    /// Bit `n` of each mask lights segment `n`. Index = the digit shown.
    private static let masks = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F]

    /// Segment frames `(x, y, width, height)`: top, upper right, lower right, bottom, lower left, upper left, middle.
    private static let segments: [(x: Double, y: Double, width: Double, height: Double)] = [
        (5, 0, 28, 8), (30, 5, 8, 30), (30, 37, 8, 30), (5, 64, 28, 8),
        (0, 37, 8, 30), (0, 5, 8, 30), (5, 32, 28, 8),
    ]

    /// Design-space margin around a digit inside a wheel's window, so outlines are never clipped.
    private static let wheelMargin = 2.0

    // MARK: - Public Helpers

    /// The six digits of `HH:MM:SS`, most significant first.
    /// - Parameter seconds: The remaining time in seconds.
    static func digits(forSeconds seconds: Int) -> [Int] {
        CountdownTarget.digits(forSeconds: seconds)
    }

    /// The horizontal center of an `HH`, `MM` or `SS` pair in design space.
    /// - Parameter group: `0` for hours, `1` for minutes, `2` for seconds.
    static func pairCenter(group: Int) -> Double {
        42 + Double(group) * 108
    }

    /// The left edge of a digit in design space.
    /// - Parameter position: `0...5`, most significant first.
    static func digitOffset(position: Int) -> Double {
        Double(position / 2 * 108 + position % 2 * 46)
    }

    /// Every segment of the given digits. Draw these dimly under the lit ones so unlit segments stay faintly visible.
    /// - Parameters:
    ///   - positions: Which of the six digits to draw.
    ///   - origin: Top-left of the digits on the canvas.
    ///   - scale: Multiplier from design space to canvas points.
    ///   - color: The unlit color.
    static func unlitSegments(
        positions: Range<Int> = 0..<6,
        origin: (x: Double, y: Double),
        scale: Double,
        color: ChronoColor
    ) -> [ChronoNode] {
        var nodes: [ChronoNode] = []
        for position in positions {
            for segment in segments.indices {
                nodes.append(segmentNode(
                    segment: segment, offsetX: digitOffset(position: position),
                    origin: origin, scale: scale, fill: color, stroke: nil
                ))
            }
        }
        return nodes
    }

    /// The lit segments of one digit, with its left edge at `origin.x`.
    /// - Parameters:
    ///   - number: The digit `0...9`.
    ///   - origin: Top-left of the digit.
    ///   - scale: Multiplier from design space to canvas points.
    ///   - fill: The lit fill color.
    ///   - stroke: An optional highlight outline.
    static func glyph(
        _ number: Int,
        origin: (x: Double, y: Double),
        scale: Double,
        fill: ChronoColor,
        stroke: ChronoColor?
    ) -> [ChronoNode] {
        let mask = masks[((number % 10) + 10) % 10]
        return segments.indices.filter { mask & (1 << $0) != 0 }.map {
            segmentNode(segment: $0, offsetX: 0, origin: origin, scale: scale, fill: fill, stroke: stroke)
        }
    }

    /// The two colon separators.
    /// - Parameters:
    ///   - origin: Top-left of the digits on the canvas.
    ///   - scale: Multiplier from design space to canvas points.
    ///   - fill: The colon color.
    static func colons(origin: (x: Double, y: Double), scale: Double, fill: ChronoColor) -> [ChronoNode] {
        var nodes: [ChronoNode] = []
        for x in [96.0, 204.0] {
            for y in [24.0, 48.0] {
                nodes.append(.roundedRect(.init(
                    x: origin.x + (x - 4) * scale, y: origin.y + (y - 4) * scale,
                    width: 8 * scale, height: 8 * scale,
                    cornerRadius: 2 * scale, fill: fill
                )))
            }
        }
        return nodes
    }

    /// The whole lit clock for a timeline step: colons, static digits, and live wheels for the seconds.
    ///
    /// Hours and minutes are static for the life of an entry. In a minute entry both seconds digits are wheels, in
    /// a tens-static entry only the ones digit is, and in a frozen entry nothing moves. Static digits come first so
    /// they batch into one layer, followed by the wheels.
    /// - Parameters:
    ///   - step: The timeline entry being built.
    ///   - origin: Top-left of the digits on the canvas.
    ///   - scale: Multiplier from design space to canvas points.
    ///   - fill: The lit fill color.
    ///   - stroke: An optional highlight outline.
    static func liveClock(
        step: CountdownTimeline.Step,
        origin: (x: Double, y: Double),
        scale: Double,
        fill: ChronoColor,
        stroke: ChronoColor?
    ) -> [ChronoNode] {
        let digits = digits(forSeconds: step.remaining)
        let staticCount: Int = switch step.mode {
        case .minute: 4
        case .tensStatic: 5
        case .frozen: 6
        }

        var nodes = colons(origin: origin, scale: scale, fill: fill)
        for position in 0..<staticCount {
            nodes.append(contentsOf: glyph(
                digits[position],
                origin: (x: origin.x + digitOffset(position: position) * scale, y: origin.y),
                scale: scale, fill: fill, stroke: stroke
            ))
        }

        func wheel(position: Int, start: Int, modulus: Int, stepSeconds: Double) -> ChronoNode {
            let margin = wheelMargin * scale
            return DigitWheel.node(
                viewport: (
                    x: origin.x + digitOffset(position: position) * scale - margin,
                    y: origin.y - margin,
                    width: digitWidth * scale + margin * 2,
                    height: designHeight * scale + margin * 2
                ),
                startDigit: start, modulus: modulus, stepSeconds: stepSeconds
            ) { digit, slotTop in
                glyph(digit, origin: (x: margin, y: slotTop + margin), scale: scale, fill: fill, stroke: stroke)
            }
        }

        if step.mode == .minute {
            nodes.append(wheel(position: 4, start: digits[4], modulus: 6, stepSeconds: 10))
        }
        if step.mode != .frozen {
            nodes.append(wheel(position: 5, start: digits[5], modulus: 10, stepSeconds: 1))
        }
        return nodes
    }

    // MARK: - Private Helpers

    private static func segmentNode(
        segment: Int,
        offsetX: Double,
        origin: (x: Double, y: Double),
        scale: Double,
        fill: ChronoColor,
        stroke: ChronoColor?
    ) -> ChronoNode {
        let frame = segments[segment]
        return .roundedRect(.init(
            x: origin.x + (offsetX + frame.x) * scale,
            y: origin.y + frame.y * scale,
            width: frame.width * scale,
            height: frame.height * scale,
            cornerRadius: 3.5 * scale,
            fill: fill,
            stroke: stroke,
            lineWidth: stroke == nil ? nil : 0.6
        ))
    }
}
