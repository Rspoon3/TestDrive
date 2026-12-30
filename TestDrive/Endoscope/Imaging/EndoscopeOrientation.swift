//
//  EndoscopeOrientation.swift
//  TestDrive
//

import CoreGraphics
import CoreImage

/// How the picture is turned and flipped relative to what the camera sends.
///
/// An endoscope tip can be mounted any way up, so the image is often sideways or mirrored.
nonisolated struct EndoscopeOrientation: Equatable {
    /// Clockwise quarter turns, `0...3`.
    private(set) var quarterTurns = 0

    /// Whether the picture is flipped left to right. The flip happens before the rotation.
    private(set) var isMirrored = false

    /// `true` once the picture has been turned, flipped, or both.
    var isChanged: Bool {
        quarterTurns != 0 || isMirrored
    }

    /// Turns the picture a quarter turn clockwise.
    mutating func rotateClockwise() {
        quarterTurns = (quarterTurns + 1) % 4
    }

    /// Flips the picture left to right.
    mutating func toggleMirror() {
        isMirrored.toggle()
    }

    /// Returns the image flipped and rotated. The result's extent always starts at the origin.
    ///
    /// `CIImage` uses a bottom-left origin, so the clockwise turn is the matrix below.
    func apply(to image: CIImage) -> CIImage {
        var result = image.transformed(by: CGAffineTransform(translationX: -image.extent.minX, y: -image.extent.minY))

        if isMirrored {
            let width = result.extent.width
            result = result.transformed(by: CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: width, ty: 0))
        }

        for _ in 0..<quarterTurns {
            let width = result.extent.width
            // (x, y) -> (y, width - x): the top-left corner lands at the top-right.
            result = result.transformed(by: CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: width))
        }

        return result
    }
}
