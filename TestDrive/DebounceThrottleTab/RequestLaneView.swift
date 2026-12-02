//
//  RequestLaneView.swift
//  TestDrive
//

import SwiftUI

/// A titled timeline lane that draws each request as a bar from its start to its end.
///
/// Running requests grow toward "now", completed requests are green and cancelled requests are red.
struct RequestLaneView: View {
    private let title: String
    private let detail: String
    private let requests: [DemoRequest]
    private let now: TimeInterval
    private let window: TimeInterval

    // MARK: - Initializer

    /// Creates a lane.
    /// - Parameters:
    ///   - title: The operator name.
    ///   - detail: A one-line explanation shown under the title.
    ///   - requests: The requests to draw.
    ///   - now: The current time, which sits at the right edge of the lane.
    ///   - window: How many seconds the lane spans.
    init(
        title: String,
        detail: String,
        requests: [DemoRequest],
        now: TimeInterval,
        window: TimeInterval
    ) {
        self.title = title
        self.detail = detail
        self.requests = requests
        self.now = now
        self.window = window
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
                drawRequests(in: &context, size: size)
            }
            .frame(height: 44)
            .background(.quaternary, in: .rect(cornerRadius: 8))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Private Helpers

    private func drawRequests(in context: inout GraphicsContext, size: CGSize) {
        let barHeight: CGFloat = 22

        for request in requests {
            let startX = max(0, xPosition(for: request.start, width: size.width))
            let endX = xPosition(for: request.end ?? now, width: size.width)
            guard endX > 0 else { continue }

            let rect = CGRect(
                x: startX,
                y: (size.height - barHeight) / 2,
                width: max(endX - startX, 3),
                height: barHeight
            )
            let path = Path(roundedRect: rect, cornerRadius: 6)
            context.fill(path, with: .color(color(for: request.outcome)))
        }
    }

    private func xPosition(for time: TimeInterval, width: CGFloat) -> CGFloat {
        width * (1 - (now - time) / window)
    }

    private func color(for outcome: DemoRequest.Outcome) -> Color {
        switch outcome {
        case .running: .orange
        case .completed: .green
        case .cancelled: .red
        }
    }
}

#Preview {
    RequestLaneView(
        title: "Switch",
        detail: "Newest request wins",
        requests: [
            DemoRequest(start: 6, end: 7.5, outcome: .cancelled),
            DemoRequest(start: 7.5, end: 9.5, outcome: .completed),
            DemoRequest(start: 9.5)
        ],
        now: 10,
        window: 12
    )
    .padding()
}
