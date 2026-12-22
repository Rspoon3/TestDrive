import SwiftUI

struct ProgressControls: View {
    let guide: MapGuide
    @Binding var progress: MapProgress

    var body: some View {
        HStack(spacing: 10) {
            Menu {
                ForEach(MapProgress.milestones) { milestone in
                    Button("Level \(milestone.level) · \(milestone.title)") {
                        progress = milestone
                    }
                }
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("LEVEL \(progress.level)")
                            .tracking(1)
                        Image(systemName: "chevron.down")
                    }
                    .font(.caption.bold())
                    .foregroundStyle(guide.stone)

                    Text(progress.title)
                        .font(.title3.bold())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .frame(minHeight: 48)
            }
            .accessibilityIdentifier("level-picker")

            Spacer(minLength: 0)

            Button {
                progress = MapProgress(node: progress.id - 1)
            } label: {
                Label("Previous stop", systemImage: "chevron.left")
                    .labelStyle(.iconOnly)
                    .frame(width: 48, height: 48)
                    .background(.white.opacity(0.14), in: .circle)
            }
            .accessibilityIdentifier("previous-node")
            .disabled(progress.id == 0)
            .opacity(progress.id == 0 ? 0.4 : 1)

            Button {
                progress = MapProgress(node: progress.isLast ? 0 : progress.id + 1)
            } label: {
                let title = progress.isLast ? "Start over" : "Next stop"
                let icon = progress.isLast ? "arrow.counterclockwise" : "arrow.right"
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        Text(title)
                        Image(systemName: icon)
                    }
                    .padding(.horizontal, 17)
                    .fixedSize()
                    Image(systemName: icon)
                        .frame(width: 48)
                }
                .frame(minHeight: 48)
                .foregroundStyle(guide.background)
                .background(guide.accent, in: .capsule)
                .accessibilityLabel(title)
            }
            .accessibilityIdentifier("next-node")
        }
        .buttonStyle(.plain)
        .font(.headline)
    }
}
