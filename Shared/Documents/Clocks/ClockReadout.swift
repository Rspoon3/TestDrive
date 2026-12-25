import ChronoArchiveKit
import Foundation

/// A row of monospaced characters whose seconds digits tick through archive animations.
///
/// Each character sits in its own fixed-width cell, so a seconds digit can be a ``DigitWheel`` that steps up on
/// its own with no timeline reloads. The wheel counts down, so its glyphs are remapped to count up.
nonisolated enum ClockReadout {

    // MARK: - Cell

    /// One character slot in a row.
    enum Cell: Equatable {
        /// A character that doesn't change inside an entry. A space draws nothing.
        case fixed(String)

        /// The tens digit of the seconds, which steps every ten seconds.
        case secondsTens

        /// The ones digit of the seconds, which steps every second.
        case secondsOnes
    }

    // MARK: - Public Helpers

    /// The cells for `H:MM` or `H:MM:SS` in twelve-hour time.
    /// - Parameters:
    ///   - step: The entry being drawn.
    ///   - includesSeconds: Whether to append `:SS`.
    static func timeCells(step: ClockTimeline.Step, includesSeconds: Bool) -> [Cell] {
        var cells: [Cell] = [
            .fixed(step.hour12 >= 10 ? "1" : " "), .fixed(String(step.hour12 % 10)), .fixed(":"),
            .fixed(String(step.minute / 10)), .fixed(String(step.minute % 10)),
        ]
        if includesSeconds { cells += [.fixed(":"), .secondsTens, .secondsOnes] }
        return cells
    }

    /// Draws a row of cells.
    /// - Parameters:
    ///   - cells: The characters to draw, left to right.
    ///   - step: The entry being drawn. Its mode decides which seconds digits animate.
    ///   - x: The left edge of the first cell.
    ///   - y: The top of the row.
    ///   - cellWidth: The width of every cell.
    ///   - fontSize: The point size of the characters.
    ///   - weight: The font weight.
    ///   - color: The text color.
    static func row(
        _ cells: [Cell],
        step: ClockTimeline.Step,
        x: Double,
        y: Double,
        cellWidth: Double,
        fontSize: Double,
        weight: ChronoFontWeight = .bold,
        color: ChronoColor
    ) -> [ChronoNode] {
        let height = fontSize * 1.3

        func text(_ value: String, centerX: Double, top: Double) -> ChronoNode {
            .text(.init(
                text: value, x: centerX, y: top, fontSize: fontSize, weight: weight, design: .monospaced,
                align: .center, color: color
            ))
        }

        /// A digit wheel that counts up from `start`.
        func wheel(left: Double, start: Int, modulus: Int, step stepSeconds: Double) -> ChronoNode {
            DigitWheel.node(
                viewport: (x: left, y: y, width: cellWidth, height: height),
                startDigit: start, modulus: modulus, stepSeconds: stepSeconds
            ) { digit, top in
                let shown = ((2 * start - digit) % modulus + modulus) % modulus
                return [text(String(shown), centerX: cellWidth / 2, top: top)]
            }
        }

        var nodes: [ChronoNode] = []
        for (index, cell) in cells.enumerated() {
            let left = x + Double(index) * cellWidth
            switch cell {
            case .fixed(let value):
                if value != " " { nodes.append(text(value, centerX: left + cellWidth / 2, top: y)) }
            case .secondsTens:
                nodes.append(step.mode == .minute
                    ? wheel(left: left, start: 0, modulus: 6, step: 10)
                    : text(String(step.second / 10), centerX: left + cellWidth / 2, top: y))
            case .secondsOnes:
                nodes.append(wheel(left: left, start: step.mode == .minute ? 0 : step.second % 10, modulus: 10, step: 1))
            }
        }
        return nodes
    }
}
