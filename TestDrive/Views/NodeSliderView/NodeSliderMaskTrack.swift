//
//  NodeSliderMaskTrack.swift
//  TestDrive
//

import SwiftUI

/// The node slider drawn the SwiftUI way.
///
/// The track is drawn twice: once empty and once filled. The filled copy is clipped by a
/// rectangle that grows from the left, so every circle and the bar fill in as the edge
/// passes through them. There is no per-circle math, and because a frame width is animatable
/// a single `withAnimation(.linear)` around `progress` is enough to animate it.
///
/// Unlike `NodeSliderTrack`, this version has no pop or ring on the selected node.
struct NodeSliderMaskTrack: View {
    /// How far the filled copy is revealed, from `0` (empty) to `1` (every node filled).
    var progress: Double

    private let steps: Int
    private let nodeValues: [Int]
    private let tickValues: [Int]

    private let nodeDiameter: CGFloat = 44
    private let tickDiameter: CGFloat = 13
    private let lineHeight: CGFloat = 5
    private let trackHeight: CGFloat = 50

    // MARK: - Initializer

    /// Creates a track.
    /// - Parameters:
    ///   - progress: How far the filled copy is revealed, from `0` to `1`.
    ///   - steps: The number of equal segments the line is divided into.
    ///   - nodeValues: The positions, in steps, that get a numbered node. `0` is drawn as "Off".
    ///   - tickValues: The positions, in steps, that get a small dot.
    init(
        progress: Double,
        steps: Int = 5,
        nodeValues: [Int] = [0, 1, 3, 5],
        tickValues: [Int] = [2, 4]
    ) {
        self.progress = progress
        self.steps = steps
        self.nodeValues = nodeValues
        self.tickValues = tickValues
    }

    // MARK: - Body

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                Content(isFilled: false, width: proxy.size.width)

                Content(isFilled: true, width: proxy.size.width)
                    .mask(alignment: .leading) {
                        Rectangle()
                            .frame(width: min(max(progress, 0), 1) * proxy.size.width)
                    }
            }
        }
        .frame(height: trackHeight)
    }

    // MARK: - Private Views

    /// One full copy of the track, drawn either empty or filled.
    private func Content(isFilled: Bool, width: Double) -> some View {
        let inset = nodeDiameter / 2
        let travel = max(width - nodeDiameter, 1)

        return ZStack(alignment: .topLeading) {
            Capsule()
                .fill(isFilled ? AnyShapeStyle(barGradient) : AnyShapeStyle(grooveColor))
                .frame(width: travel, height: lineHeight)
                .offset(x: inset, y: 20)

            ForEach(tickValues, id: \.self) { value in
                NodeSliderCircle(diameter: tickDiameter, fraction: isFilled ? 1 : 0)
                    .offset(x: center(of: value, inset: inset, travel: travel) - tickDiameter / 2, y: 16)
            }

            ForEach(nodeValues, id: \.self) { value in
                NodeSliderCircle(
                    diameter: nodeDiameter,
                    fraction: isFilled && value != 0 ? 1 : 0,
                    title: value == 0 ? "Off" : "\(value)",
                    titleSize: value == 0 ? 14 : 17
                )
                .offset(x: center(of: value, inset: inset, travel: travel) - nodeDiameter / 2)
            }
        }
    }

    // MARK: - Private Helpers

    private var grooveColor: Color {
        Color(red: 120 / 255, green: 120 / 255, blue: 128 / 255).opacity(0.25)
    }

    private var barGradient: LinearGradient {
        LinearGradient(
            colors: [NodeSliderCircle.green, NodeSliderCircle.darkGreen],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    /// The horizontal center of the position `value` steps along the line.
    private func center(of value: Int, inset: Double, travel: Double) -> Double {
        inset + travel * Double(value) / Double(steps)
    }
}

#Preview {
    VStack(spacing: 24) {
        NodeSliderMaskTrack(progress: 0)
        NodeSliderMaskTrack(progress: 0.33)
        NodeSliderMaskTrack(progress: 0.62)
        NodeSliderMaskTrack(progress: 1)
    }
    .padding()
}
