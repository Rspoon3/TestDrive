import QuartzCore
import SwiftUI

/// Counts up as the coins reach the top of the stage.
struct SpinScore: View {
    let points: Int
    let spin: WheelSpin
    @ScaledMetric(relativeTo: .largeTitle) private var size = 42.0

    var body: some View {
        TimelineView(.animation(paused: spin.reduceMotion)) { _ in
            let time = CACurrentMediaTime() - spin.landsAt
            let progress = max(0, min(1, (time - 2.92) / 0.94))
            let amount = spin.reduceMotion || progress >= 1 ? points : Int(Double(points) * progress)
            HStack(spacing: 8) {
                Circle()
                    .fill(Color.orange)
                    .strokeBorder(Color.yellow, lineWidth: size * 0.125)
                    .overlay { Image(systemName: "plus").font(.system(size: size * 0.44, weight: .black)) }
                    .rotationEffect(.degrees(-21))
                    .frame(width: size * 0.8, height: size * 0.8)
                Text(amount, format: .number)
                    .font(.system(size: size, weight: .black, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.2)
            }
            .foregroundStyle(.white)
            .scaleEffect(spin.reduceMotion ? 1 : 1 + 0.08 * sin(progress * 10 * .pi))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("You won \(points) points")
    }
}
