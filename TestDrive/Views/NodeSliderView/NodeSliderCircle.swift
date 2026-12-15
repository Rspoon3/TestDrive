//
//  NodeSliderCircle.swift
//  TestDrive
//

import SwiftUI
import UIKit

/// A circle on the node slider's track. Its fill and its outline both sweep in from the left
/// as the track's leading edge passes through it.
struct NodeSliderCircle: View {
    private let diameter: CGFloat
    private let lineWidth: CGFloat
    private let fraction: Double
    private let title: String?
    private let titleSize: CGFloat
    private let isSelected: Bool
    private let isOff: Bool

    // MARK: - Initializer

    /// Creates a circle for the track.
    /// - Parameters:
    ///   - diameter: The circle's width and height.
    ///   - lineWidth: The thickness of the outline.
    ///   - fraction: How much of the circle is filled, from `0` to `1`, measured left to right.
    ///   - title: Text drawn in the middle. Pass `nil` for a plain dot.
    ///   - titleSize: The point size of the title.
    ///   - isSelected: Whether this is the node the track currently rests on.
    ///   - isOff: Whether this is the "Off" node, which turns gray instead of green when selected.
    init(
        diameter: CGFloat,
        lineWidth: CGFloat = 3,
        fraction: Double,
        title: String? = nil,
        titleSize: CGFloat = 17,
        isSelected: Bool = false,
        isOff: Bool = false
    ) {
        self.diameter = diameter
        self.lineWidth = lineWidth
        self.fraction = min(max(fraction, 0), 1)
        self.title = title
        self.titleSize = titleSize
        self.isSelected = isSelected
        self.isOff = isOff
    }

    // MARK: - Body

    var body: some View {
        Circle()
            .fill(fillStyle)
            .overlay { Circle().strokeBorder(outlineStyle, lineWidth: lineWidth) }
            .overlay { titleLabel }
            .overlay { selectionRing }
            .frame(width: diameter, height: diameter)
            .shadow(
                color: isSelected ? shadowColor : .clear,
                radius: 8,
                y: 8
            )
            .scaleEffect(isSelected ? 1.18 : 1)
            .animation(.spring(response: 0.35, dampingFraction: 0.55), value: isSelected)
    }

    // MARK: - Private Views

    @ViewBuilder
    private var titleLabel: some View {
        if let title {
            Text(title)
                .font(.system(size: titleSize, weight: .heavy))
                .foregroundStyle(titleColor)
        }
    }

    @ViewBuilder
    private var selectionRing: some View {
        if isSelected {
            Circle()
                .strokeBorder(ringColor, lineWidth: 4)
                .padding(-4)
        }
    }

    // MARK: - Private Helpers

    private var fillStyle: AnyShapeStyle {
        if isSelected && isOff {
            return AnyShapeStyle(Self.offColor)
        }
        return AnyShapeStyle(hardStopGradient(from: Self.green, to: Color(.systemBackground)))
    }

    private var outlineStyle: AnyShapeStyle {
        if isSelected {
            return AnyShapeStyle(.white)
        }
        return AnyShapeStyle(hardStopGradient(from: Self.green, to: Color(.systemGray3)))
    }

    private var titleColor: Color {
        if isSelected || fraction >= 0.5 {
            return .white
        }
        return .secondary
    }

    private var ringColor: Color {
        (isOff ? Self.offColor : Self.green).opacity(isOff ? 0.3 : 0.35)
    }

    private var shadowColor: Color {
        isOff ? .black.opacity(0.3) : Self.darkGreen.opacity(0.4)
    }

    /// A horizontal gradient that switches colors at `fraction` with no blending.
    private func hardStopGradient(from leading: Color, to trailing: Color) -> LinearGradient {
        LinearGradient(
            stops: [
                .init(color: leading, location: fraction),
                .init(color: trailing, location: fraction)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    static let green = Color(red: 0.204, green: 0.78, blue: 0.349)
    static let darkGreen = Color(red: 0.102, green: 0.604, blue: 0.243)
    static let offColor = Color(red: 0.557, green: 0.557, blue: 0.576)
}

#Preview {
    HStack(spacing: 20) {
        NodeSliderCircle(diameter: 44, fraction: 0, title: "1")
        NodeSliderCircle(diameter: 44, fraction: 0.4, title: "3")
        NodeSliderCircle(diameter: 44, fraction: 1, title: "5", isSelected: true)
        NodeSliderCircle(diameter: 44, fraction: 0, title: "Off", titleSize: 14, isSelected: true, isOff: true)
        NodeSliderCircle(diameter: 13, fraction: 0.5)
    }
    .padding(40)
}
