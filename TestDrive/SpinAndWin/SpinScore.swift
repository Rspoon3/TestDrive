import QuartzCore
import SwiftUI

/// The same counter appears above a single prize or inside the combined win marquee.
struct SpinScore: View {
    let points: Int
    let spin: WheelSpin
    var awardWidth: CGFloat? = nil
    @ScaledMetric(relativeTo: .largeTitle) private var size = 42.0

    var body: some View {
        TimelineView(.animation(paused: spin.reduceMotion)) { _ in
            let time = CACurrentMediaTime() - spin.landsAt
            let combined = awardWidth != nil
            let progress = spin.countProgress(afterLanding: time)
            let amount = spin.countedPoints(total: points, progress: progress)
            let fontSize = awardWidth.map { $0 * 0.184 } ?? size
            let pulse = sin(progress * Double(combined ? 2 * min(12, spin.awards.count) : 10) * .pi)
            let visible = min(1, max(0, (time - 2.12) * 5), max(0, (6.49 - time) * 6))
            HStack(spacing: 0.14 * fontSize) {
                Circle()
                    .fill(Color(red: 1, green: 0.47, blue: 0))
                    .strokeBorder(Color(red: 1, green: 0.8, blue: 0.21), lineWidth: fontSize * 0.112)
                    .overlay { Image(systemName: "plus").font(.system(size: fontSize * 0.42, weight: .black)) }
                    .rotationEffect(.degrees(-21))
                    .frame(width: fontSize * 0.76, height: fontSize * 0.76)
                Text(amount, format: .number)
                    .font(.system(size: fontSize, weight: .black, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.1)
            }
            .frame(width: awardWidth.map { $0 * 0.71 })
            .foregroundStyle(.white)
            .shadow(color: .purple.opacity(combined ? 0.75 : 0), radius: 0, y: fontSize * 0.06)
            .scaleEffect(spin.reduceMotion ? 1 : 1 + (combined ? 0.035 : 0.08) * pulse)
            .opacity(combined && !spin.reduceMotion ? visible : 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("You won \(points) points")
    }
}
