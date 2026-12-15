//
//  NodeSliderShapeLayout.swift
//  TestDrive
//

import CoreGraphics

/// Where everything sits on the shape-based node slider for a given width.
struct NodeSliderShapeLayout {
    /// A circle on the track.
    struct Circle {
        /// The position along the line, in steps.
        let value: Int

        /// The circle's frame within the track.
        let rect: CGRect
    }

    /// The number of equal segments the line is divided into.
    static let steps = 5

    /// The positions, in steps, that get a numbered node. `0` is the "Off" node.
    static let nodeValues = [0, 1, 3, 5]

    /// The positions, in steps, that get a small dot.
    static let tickValues = [2, 4]

    static let nodeDiameter: CGFloat = 44
    static let tickDiameter: CGFloat = 13
    static let barHeight: CGFloat = 5
    static let trackHeight: CGFloat = 50

    /// The width of the whole track.
    let width: CGFloat

    // MARK: - Initializer

    /// Creates a layout.
    /// - Parameter width: The width of the whole track.
    init(width: CGFloat) {
        self.width = width
    }

    // MARK: - Public Helpers

    /// Half a node: the line starts and ends this far in so end nodes sit flush with the edges.
    var inset: CGFloat { Self.nodeDiameter / 2 }

    /// The distance between the centers of the first and last positions.
    var travel: CGFloat { max(width - Self.nodeDiameter, 1) }

    /// The groove the bar runs along.
    var barRect: CGRect {
        CGRect(x: inset, y: 20, width: travel, height: Self.barHeight)
    }

    /// The numbered nodes, including "Off".
    var nodes: [Circle] {
        Self.nodeValues.map { value in
            Circle(
                value: value,
                rect: CGRect(
                    x: center(of: value) - Self.nodeDiameter / 2,
                    y: 0,
                    width: Self.nodeDiameter,
                    height: Self.nodeDiameter
                )
            )
        }
    }

    /// The small dots between nodes.
    var ticks: [Circle] {
        Self.tickValues.map { value in
            Circle(
                value: value,
                rect: CGRect(
                    x: center(of: value) - Self.tickDiameter / 2,
                    y: 16,
                    width: Self.tickDiameter,
                    height: Self.tickDiameter
                )
            )
        }
    }

    /// The horizontal center of the position `value` steps along the line.
    /// - Parameter value: The position, in steps.
    func center(of value: Int) -> CGFloat {
        inset + travel * CGFloat(value) / CGFloat(Self.steps)
    }
}
