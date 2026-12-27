//
//  SwiftUIConfettiView.swift
//  TestDrive
//

import SwiftUI

/// A one-shot confetti burst drawn with only SwiftUI: a `TimelineView` drives a `Canvas`.
///
/// Fires when it appears. Give it a new `id` to fire again. Shows nothing when Reduce Motion is on,
/// and never intercepts touches.
struct SwiftUIConfettiView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var particles = SwiftUIConfettiParticle.makeBurst()
    @State private var startDate = Date.now
    @State private var isFinished = false

    // MARK: - Body

    var body: some View {
        if !reduceMotion {
            TimelineView(.animation(paused: isFinished)) { timeline in
                Canvas { context, size in
                    draw(in: &context, size: size, elapsed: timeline.date.timeIntervalSince(startDate))
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .ignoresSafeArea()
            .task {
                try? await Task.sleep(for: .seconds(SwiftUIConfettiParticle.Constants.totalDuration))
                isFinished = true
            }
        }
    }

    // MARK: - Private Helpers

    private func draw(in context: inout GraphicsContext, size: CGSize, elapsed: Double) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)

        for particle in particles {
            guard let frame = particle.frame(at: elapsed, center: center) else { continue }

            var pieceContext = context
            pieceContext.opacity = frame.opacity
            pieceContext.translateBy(x: frame.position.x, y: frame.position.y)
            pieceContext.rotate(by: .radians(frame.rotation))
            pieceContext.scaleBy(x: frame.scale, y: frame.scale * frame.flip)

            switch particle.shape {
            case .rectangle:
                let rect = CGRect(x: -8, y: -5, width: 16, height: 10)
                pieceContext.fill(Path(rect), with: .color(particle.color))
            case .circle:
                let rect = CGRect(x: -4.5, y: -4.5, width: 9, height: 9)
                pieceContext.fill(Path(ellipseIn: rect), with: .color(particle.color))
            }
        }
    }
}

#Preview {
    Color(.systemBackground)
        .overlay { SwiftUIConfettiView() }
}
