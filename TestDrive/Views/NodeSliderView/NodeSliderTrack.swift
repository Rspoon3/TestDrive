//
//  NodeSliderTrack.swift
//  TestDrive
//

import SwiftUI

/// A horizontal line with numbered nodes on it. A green bar sweeps left to right, and each node
/// fills in from its left edge as the bar passes through it.
struct NodeSliderTrack: View {
    /// How far the bar has swept, from `0` (empty) to `1` (every node filled).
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
    ///   - progress: How far the bar has swept, from `0` to `1`.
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
            let layout = TrackMetrics(width: proxy.size.width, progress: progress, nodeDiameter: nodeDiameter)

            ZStack(alignment: .topLeading) {
                Line(width: layout.barWidth)
                    .frame(width: layout.travel, height: lineHeight)
                    .offset(x: layout.inset, y: 20)

                ForEach(tickValues, id: \.self) { value in
                    Tick(value: value, layout: layout)
                }

                ForEach(nodeValues, id: \.self) { value in
                    Node(value: value, layout: layout)
                }
            }
        }
        .frame(height: trackHeight)
    }

    // MARK: - Private Views

    /// The gray groove with the green bar inside it.
    private func Line(width: Double) -> some View {
        Capsule()
            .fill(Color(red: 120 / 255, green: 120 / 255, blue: 128 / 255).opacity(0.25))
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [NodeSliderCircle.green, NodeSliderCircle.darkGreen],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: width)
            }
            .clipShape(.capsule)
    }

    private func Tick(value: Int, layout: TrackMetrics) -> some View {
        let center = center(of: value, layout: layout)
        return NodeSliderCircle(
            diameter: tickDiameter,
            fraction: fraction(edge: layout.edge, center: center, diameter: tickDiameter)
        )
        .offset(x: center - tickDiameter / 2, y: 16)
    }

    private func Node(value: Int, layout: TrackMetrics) -> some View {
        let center = center(of: value, layout: layout)
        let isOff = value == 0
        let isSelected = value == selectedNodeValue(layout: layout)

        return NodeSliderCircle(
            diameter: nodeDiameter,
            fraction: isOff ? 0 : fraction(edge: layout.edge, center: center, diameter: nodeDiameter),
            title: isOff ? "Off" : "\(value)",
            titleSize: isOff ? 14 : 17,
            isSelected: isSelected,
            isOff: isOff
        )
        .offset(x: center - nodeDiameter / 2)
        .zIndex(isSelected ? 1 : 0)
    }

    // MARK: - Private Helpers

    /// How much of a circle the bar's leading edge has covered, from `0` to `1`.
    private func fraction(edge: Double, center: Double, diameter: CGFloat) -> Double {
        min(max((edge - (center - diameter / 2)) / diameter, 0), 1)
    }

    /// The horizontal center of the position `value` steps along the line.
    private func center(of value: Int, layout: TrackMetrics) -> Double {
        layout.inset + layout.travel * Double(value) / Double(steps)
    }

    /// The last fully filled node, or the "Off" node if none are filled yet.
    private func selectedNodeValue(layout: TrackMetrics) -> Int? {
        let filled = nodeValues
            .filter { $0 != 0 }
            .filter { fraction(edge: layout.edge, center: center(of: $0, layout: layout), diameter: nodeDiameter) >= 1 }
            .max()

        return filled ?? (nodeValues.contains(0) ? 0 : nil)
    }
}

/// The measurements for one frame of the track.
private struct TrackMetrics {
    /// Half a node: the line starts and ends this far in so end nodes sit flush with the edges.
    let inset: Double

    /// The distance between the centers of the first and last positions.
    let travel: Double

    /// The x position of the bar's leading edge, measured from the track's left edge.
    let edge: Double

    /// The width of the green bar inside the line.
    let barWidth: Double

    init(width: Double, progress: Double, nodeDiameter: Double) {
        inset = nodeDiameter / 2
        travel = max(width - nodeDiameter, 1)
        edge = min(max(progress, 0), 1) * width
        barWidth = min(max(edge - inset, 0), travel)
    }
}

#Preview {
    VStack(spacing: 24) {
        NodeSliderTrack(progress: 0)
        NodeSliderTrack(progress: 0.33)
        NodeSliderTrack(progress: 0.62)
        NodeSliderTrack(progress: 1)
    }
    .padding()
}
