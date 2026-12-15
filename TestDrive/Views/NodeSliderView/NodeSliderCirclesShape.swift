//
//  NodeSliderCirclesShape.swift
//  TestDrive
//

import SwiftUI

/// Every node and dot on the track as one path. Used for the empty background and outlines.
struct NodeSliderCirclesShape: Shape {
    /// How far each circle is pulled in. Use half the line width to stroke inside the edge.
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let layout = NodeSliderShapeLayout(width: rect.width)
        var path = Path()

        for circle in layout.ticks + layout.nodes {
            path.addEllipse(in: circle.rect.insetBy(dx: inset, dy: inset))
        }

        return path
    }
}
