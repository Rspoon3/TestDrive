import SwiftUI

struct TrailStopButton: View {
    let stop: MapProgress
    let guide: MapGuide
    @Binding var progress: MapProgress

    private var point: CGPoint { Trail.points[stop.id] }
    private var isSelected: Bool { stop == progress }

    var body: some View {
        Button {
            progress = stop
        } label: {
            Color.clear
                .frame(width: 44, height: 44)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(stop.isMilestone
            ? "Level \(stop.level), \(stop.title)"
            : "Level \(stop.level), stone \(stop.stone) of 4")
        .accessibilityValue(isSelected ? "Current location" : stop.id < progress.id ? "Completed" : "Ahead")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("node-\(stop.id)")
        .position(point)

        if stop.isMilestone {
            let placement = Self.labels[stop.level - 1]
            Button {
                progress = stop
            } label: {
                VStack(alignment: placement.rightAligned ? .trailing : .leading, spacing: 1) {
                    Text("LEVEL \(stop.level)")
                        .font(.caption2.bold())
                        .tracking(1)
                        .opacity(0.76)
                    Text(stop.title)
                        .font(.headline.weight(.heavy))
                }
                .foregroundStyle(guide.background)
                .fixedSize()
                .frame(minHeight: 44)
                .contentShape(.rect)
                .frame(width: 140, alignment: placement.rightAligned ? .trailing : .leading)
            }
            .buttonStyle(.plain)
            .accessibilityHidden(true)
            .position(x: placement.x + (placement.rightAligned ? -70 : 70), y: placement.y)
        }
    }

    // The x coordinate specifies the text edge closest to its milestone.
    private static let labels: [(x: CGFloat, y: CGFloat, rightAligned: Bool)] = [
        (56, 2587, false), (240, 2398, true), (88, 2169, false),
        (243, 1887, true), (89, 1669, false), (243, 1414, true),
        (92, 1181, false), (227, 967, true), (96, 713, false),
        (241, 475, true), (201, 316, false), (37, 157, false)
    ]
}
