//
//  NodeSliderShapeTrack.swift
//  TestDrive
//

import SwiftUI
import UIKit

/// The node slider drawn with custom `Shape`s.
///
/// An empty track sits underneath, and `NodeSliderFilledShape` paints the green part on top.
/// The same animatable shape also masks the white copy of the labels, so numbers turn white
/// exactly where the fill has reached them. One `withAnimation(.linear)` around `progress`
/// drives all of it.
///
/// Like `NodeSliderMaskTrack`, this version has no pop or ring on the selected node.
struct NodeSliderShapeTrack: View {
    /// How far the fill has swept, from `0` (empty) to `1` (every node filled).
    var progress: Double

    // MARK: - Initializer

    /// Creates a track.
    /// - Parameter progress: How far the fill has swept, from `0` to `1`.
    init(progress: Double) {
        self.progress = progress
    }

    // MARK: - Body

    var body: some View {
        GeometryReader { proxy in
            let layout = NodeSliderShapeLayout(width: proxy.size.width)

            ZStack(alignment: .topLeading) {
                Capsule()
                    .fill(Color(red: 120 / 255, green: 120 / 255, blue: 128 / 255).opacity(0.25))
                    .frame(width: layout.travel, height: NodeSliderShapeLayout.barHeight)
                    .offset(x: layout.inset, y: layout.barRect.minY)

                NodeSliderCirclesShape()
                    .fill(Color(.systemBackground))

                NodeSliderCirclesShape(inset: 1.5)
                    .stroke(Color(.systemGray3), lineWidth: 3)

                NodeSliderFilledShape(progress: progress)
                    .fill(
                        LinearGradient(
                            colors: [NodeSliderCircle.green, NodeSliderCircle.darkGreen],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )

                Labels(layout: layout, color: .secondary)

                Labels(layout: layout, color: .white)
                    .mask { NodeSliderFilledShape(progress: progress) }
            }
        }
        .frame(height: NodeSliderShapeLayout.trackHeight)
    }

    // MARK: - Private Views

    /// The numbers on the nodes, all in one color.
    private func Labels(layout: NodeSliderShapeLayout, color: Color) -> some View {
        ZStack {
            ForEach(layout.nodes, id: \.value) { node in
                Text(node.value == 0 ? "Off" : "\(node.value)")
                    .font(.system(size: node.value == 0 ? 14 : 17, weight: .heavy))
                    .foregroundStyle(color)
                    .position(x: node.rect.midX, y: node.rect.midY)
            }
        }
    }
}

#Preview {
    VStack(spacing: 24) {
        NodeSliderShapeTrack(progress: 0)
        NodeSliderShapeTrack(progress: 0.33)
        NodeSliderShapeTrack(progress: 0.62)
        NodeSliderShapeTrack(progress: 1)
    }
    .padding()
}
