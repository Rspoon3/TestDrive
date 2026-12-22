import SwiftUI

struct CampusMap: View {
    let guide: MapGuide
    @Binding var progress: MapProgress

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var position = ScrollPosition(edge: .bottom)
    @State private var showRecenter = false
    @State private var travel: CGFloat = 0

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let scale = size.width / Trail.size.width
            let height = Trail.size.height * scale
            let y = Trail.points[progress.id].y * scale
            let target = max(0, min(y - size.height * 0.6, height - size.height))

            ScrollView {
                ZStack(alignment: .topLeading) {
                    TrailScenery(guide: guide)
                    TrailDrawing(guide: guide, progress: travel)
                    ForEach(MapProgress.stops) { stop in
                        TrailStopButton(stop: stop, guide: guide, progress: $progress)
                    }
                }
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .frame(width: Trail.size.width, height: Trail.size.height)
                .scaleEffect(scale)
                .frame(width: size.width, height: height)
            }
            .scrollIndicators(.hidden)
            .scrollPosition($position)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                !geometry.visibleRect.insetBy(dx: 0, dy: 20).contains(CGPoint(x: size.width / 2, y: y))
            } action: { _, offscreen in
                showRecenter = offscreen
            }
            .onChange(of: size, initial: true) {
                travel = CGFloat(progress.id)
                position.scrollTo(y: target)
            }
            .onChange(of: progress) { old, new in
                let distance = abs(new.id - old.id)
                let duration = min(1.2, 0.29 + Double(distance) * 0.09)
                withAnimation(reduceMotion ? nil : .easeInOut(duration: duration)) {
                    travel = CGFloat(new.id)
                    position.scrollTo(y: target)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if showRecenter {
                    Button {
                        withAnimation(reduceMotion ? nil : .smooth) {
                            position.scrollTo(y: target)
                        }
                    } label: {
                        Label("Find \(guide.rawValue)", systemImage: "location.fill")
                            .labelStyle(.iconOnly)
                            .frame(width: 48, height: 48)
                            .background(guide.background, in: .circle)
                    }
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
                    .padding(12)
                    .accessibilityIdentifier("recenter")
                    .transition(.opacity)
                }
            }
        }
        .background(guide.paper)
        .clipShape(.rect(cornerRadius: 24))
        .sensoryFeedback(.selection, trigger: progress)
    }
}
