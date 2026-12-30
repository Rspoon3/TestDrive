//
//  EndoscopeZoom.swift
//  TestDrive
//

import CoreGraphics
import Foundation

/// Digital zoom and pan for the endoscope preview.
///
/// The camera has no optical or hardware zoom (its protocol has no zoom command), so zoom is a
/// crop of the full 640×480 frame. State is expressed in normalized coordinates so it survives
/// resolution changes: `scale` is the magnification (1 = whole frame) and `center` is the middle
/// of the visible region, as a fraction of the full frame.
nonisolated struct EndoscopeZoom: Equatable, Sendable {
    /// Smallest and largest allowed magnification.
    static let scaleRange: ClosedRange<Double> = 1...6

    /// How much ``EndoscopeZoom/zoomIn()`` and ``EndoscopeZoom/zoomOut()`` change the scale.
    static let step = 0.5

    /// Current magnification. `1` shows the whole frame.
    private(set) var scale = 1.0

    /// Center of the visible region, normalized to `0...1` in both axes.
    private(set) var center = CGPoint(x: 0.5, y: 0.5)

    /// Whether the preview is magnified at all.
    var isZoomed: Bool {
        scale > Self.scaleRange.lowerBound
    }

    // MARK: - Initializer

    /// Creates an un-zoomed state showing the whole frame.
    init() {}

    // MARK: - Public Helpers

    /// Sets the magnification, clamped to ``scaleRange``, keeping the view inside the frame.
    mutating func setScale(_ newScale: Double) {
        scale = min(max(newScale, Self.scaleRange.lowerBound), Self.scaleRange.upperBound)
        clampCenter()
    }

    /// Increases magnification by one ``step``.
    mutating func zoomIn() {
        setScale(scale + Self.step)
    }

    /// Decreases magnification by one ``step``.
    mutating func zoomOut() {
        setScale(scale - Self.step)
    }

    /// Moves the visible region.
    /// - Parameters:
    ///   - dx: Horizontal movement as a fraction of the *visible* width. Positive reveals content to the right.
    ///   - dy: Vertical movement as a fraction of the *visible* height. Positive reveals content below.
    mutating func pan(dx: Double, dy: Double) {
        center.x += dx / scale
        center.y += dy / scale
        clampCenter()
    }

    /// Returns to the full, centered frame.
    mutating func reset() {
        self = EndoscopeZoom()
    }

    /// The part of an image of the given pixel size that is currently visible.
    func cropRect(width: Int, height: Int) -> CGRect {
        let visibleWidth = Double(width) / scale
        let visibleHeight = Double(height) / scale
        let rect = CGRect(
            x: center.x * Double(width) - visibleWidth / 2,
            y: center.y * Double(height) - visibleHeight / 2,
            width: visibleWidth,
            height: visibleHeight
        )
        return rect.integral.intersection(CGRect(x: 0, y: 0, width: width, height: height))
    }

    /// Crops an image to the visible region. Returns the image itself when not zoomed.
    func apply(to image: CGImage) -> CGImage {
        guard isZoomed else { return image }
        return image.cropping(to: cropRect(width: image.width, height: image.height)) ?? image
    }

    // MARK: - Private Helpers

    private mutating func clampCenter() {
        let halfVisible = 0.5 / scale
        center.x = min(max(center.x, halfVisible), 1 - halfVisible)
        center.y = min(max(center.y, halfVisible), 1 - halfVisible)
    }
}
