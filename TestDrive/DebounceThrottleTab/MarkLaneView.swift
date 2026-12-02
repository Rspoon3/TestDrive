//
//  MarkLaneView.swift
//  TestDrive
//

import SwiftUI

/// A titled timeline lane that draws a dot for each mark. Emitted marks are filled, ignored marks are hollow.
struct MarkLaneView: View {
    private let title: String
    private let detail: String
    private let marks: [LaneMark]
    private let now: TimeInterval
    private let window: TimeInterval
    private let tint: Color

    // MARK: - Initializer

    /// Creates a lane.
    /// - Parameters:
    ///   - title: The operator name.
    ///   - detail: A one-line explanation shown under the title.
    ///   - marks: The dots to draw.
    ///   - now: The current time, which sits at the right edge of the lane.
    ///   - window: How many seconds the lane spans.
    ///   - tint: The color of emitted marks.
    init(
        title: String,
        detail: String,
        marks: [LaneMark],
        now: TimeInterval,
        window: TimeInterval,
        tint: Color
    ) {
        self.title = title
        self.detail = detail
        self.marks = marks
        self.now = now
        self.window = window
        self.tint = tint
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)

            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)

            Canvas { context, size in
                drawMarks(in: &context, size: size)
            }
            .frame(height: 44)
            .background(.quaternary, in: .rect(cornerRadius: 8))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Private Helpers

    private func drawMarks(in context: inout GraphicsContext, size: CGSize) {
        let diameter: CGFloat = 14

        for mark in marks {
            let x = size.width * (1 - (now - mark.time) / window)
            guard x > -diameter else { continue }

            let rect = CGRect(
                x: x - diameter / 2,
                y: (size.height - diameter) / 2,
                width: diameter,
                height: diameter
            )
            let path = Path(ellipseIn: rect)

            if mark.isEmitted {
                context.fill(path, with: .color(tint))
            } else {
                context.stroke(path, with: .color(.secondary), lineWidth: 1.5)
            }
        }
    }
}

#Preview {
    MarkLaneView(
        title: "Input",
        detail: "Every tap",
        marks: [LaneMark(time: 8, isEmitted: true), LaneMark(time: 9, isEmitted: false)],
        now: 10,
        window: 12,
        tint: .blue
    )
    .padding()
}
