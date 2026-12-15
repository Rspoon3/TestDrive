//
//  NodeSliderFilledShape.swift
//  TestDrive
//

import SwiftUI

/// The filled part of the track: the bar and every circle, cut off at the leading edge.
///
/// `progress` is the shape's `animatableData`, so one `withAnimation` around a change to it
/// redraws the path on every frame. The "Off" node is left out because it never fills.
struct NodeSliderFilledShape: Shape {
    /// How far the edge has swept, from `0` (empty) to `1` (every node filled).
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let layout = NodeSliderShapeLayout(width: rect.width)
        let edge = CGFloat(min(max(progress, 0), 1)) * rect.width

        var filled = Path()
        filled.addRoundedRect(
            in: layout.barRect,
            cornerSize: CGSize(width: NodeSliderShapeLayout.barHeight / 2, height: NodeSliderShapeLayout.barHeight / 2)
        )

        for circle in layout.ticks + layout.nodes where circle.value != 0 {
            filled.addEllipse(in: circle.rect)
        }

        // The bar starts at the center of the "Off" node. Cut that node out so the bar emerges
        // from behind it instead of painting over it.
        for circle in layout.nodes where circle.value == 0 {
            filled = filled.subtracting(Path(ellipseIn: circle.rect))
        }

        // Keep only what the edge has passed. Circles are cut part way, which is what makes
        // them fill in from the left.
        let revealed = Path(CGRect(x: 0, y: 0, width: edge, height: rect.height))
        return filled.intersection(revealed)
    }
}
