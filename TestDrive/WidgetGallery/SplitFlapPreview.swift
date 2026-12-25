import ChronoArchiveKit
import SwiftUI

/// Both previews tick on whole wall-clock seconds. Only changing digits animate.
struct SplitFlapPreview: View {
    let family: ChronoWidgetFamily
    let metal: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let start = CountdownTimeline.alignedBase(.now)

    var body: some View {
        if let board = try? (family == .systemSmall ? SplitFlapBoard.small : SplitFlapBoard.medium).get() {
            Image(decorative: board.backing, scale: ChronoVectorRenderer.renderScale)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .overlay {
                    GeometryReader { proxy in
                        let scale = proxy.size.width / board.size.width
                        TimelineView(.periodic(from: Self.start, by: 1)) { context in
                            let seconds = CountdownTarget.secondsToMidnight(at: context.date)
                            let current = CountdownTarget.digits(forSeconds: seconds)
                            let previous = CountdownTarget.digits(forSeconds: CountdownTarget.secondsToMidnight(
                                at: context.date.addingTimeInterval(-1)
                            ))
                            ZStack(alignment: .topLeading) {
                                ForEach(board.slots.indices, id: \.self) { i in
                                    let slot = board.slots[i]
                                    SplitFlapDigit(
                                        previous: board.digits[reduceMotion ? current[i] : previous[i]],
                                        current: board.digits[current[i]], value: current[i],
                                        metal: metal && MetalFlapView.isSupported
                                    )
                                    .frame(width: slot.width * scale, height: slot.height * scale)
                                    .position(x: slot.midX * scale, y: slot.midY * scale)
                                }
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Time until midnight")
                            .accessibilityValue(Duration.seconds(seconds).formatted(.units(
                                allowed: [.hours, .minutes, .seconds], width: .wide
                            )))
                        }
                    }
                }
                .clipShape(.rect(cornerRadius: 22))
            if metal && !MetalFlapView.isSupported {
                Text("Metal is unavailable. Showing the standard preview.")
                    .font(.caption)
            }
        } else {
            Text("Couldn't draw the split-flap board.")
        }
    }
}

#Preview {
    VStack {
        SplitFlapPreview(family: .systemMedium, metal: false)
        SplitFlapPreview(family: .systemMedium, metal: true)
        HStack {
            SplitFlapPreview(family: .systemSmall, metal: false)
            SplitFlapPreview(family: .systemSmall, metal: true)
        }
    }
    .frame(width: 338)
}
