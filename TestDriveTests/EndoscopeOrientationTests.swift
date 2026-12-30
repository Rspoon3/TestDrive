//
//  EndoscopeOrientationTests.swift
//  TestDriveTests
//

import CoreGraphics
import CoreImage
import Foundation
import Testing
@testable import TestDrive

struct EndoscopeOrientationTests {
    /// A 2×2 image: red top-left, green top-right, blue bottom-left, white bottom-right.
    private func makeQuadrants() -> CIImage {
        let pixels: [UInt8] = [
            255, 0, 0, 255, /**/ 0, 255, 0, 255,
            0, 0, 255, 255, /**/ 255, 255, 255, 255,
        ]
        let image = CGImage(
            width: 2,
            height: 2,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: 8,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: CGDataProvider(data: Data(pixels) as CFData)!,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )!
        return CIImage(cgImage: image)
    }

    /// Reads back the four quadrants as `[topLeft, topRight, bottomLeft, bottomRight]` color names.
    private func quadrantNames(of image: CIImage) -> [String] {
        let context = CIContext()
        var pixels = [UInt8](repeating: 0, count: 2 * 2 * 4)
        context.render(
            image,
            toBitmap: &pixels,
            rowBytes: 8,
            bounds: CGRect(x: 0, y: 0, width: 2, height: 2),
            format: .RGBA8,
            colorSpace: CGColorSpace(name: CGColorSpace.sRGB)
        )

        // `render` writes the top row first.
        return (0..<4).map { index in
            switch (pixels[index * 4], pixels[index * 4 + 1], pixels[index * 4 + 2]) {
            case (255, 0, 0): "red"
            case (0, 255, 0): "green"
            case (0, 0, 255): "blue"
            case (255, 255, 255): "white"
            default: "other"
            }
        }
    }

    @Test func startsUnchanged() {
        let orientation = EndoscopeOrientation()

        #expect(!orientation.isChanged)
        #expect(quadrantNames(of: orientation.apply(to: makeQuadrants())) == ["red", "green", "blue", "white"])
    }

    @Test func clockwiseTurnMovesTheTopLeftToTheTopRight() {
        var orientation = EndoscopeOrientation()
        orientation.rotateClockwise()

        #expect(orientation.isChanged)
        #expect(quadrantNames(of: orientation.apply(to: makeQuadrants())) == ["blue", "red", "white", "green"])
    }

    @Test func mirrorSwapsLeftAndRight() {
        var orientation = EndoscopeOrientation()
        orientation.toggleMirror()

        #expect(quadrantNames(of: orientation.apply(to: makeQuadrants())) == ["green", "red", "white", "blue"])
    }

    @Test func mirrorHappensBeforeTheTurn() {
        var orientation = EndoscopeOrientation()
        orientation.toggleMirror()
        orientation.rotateClockwise()

        // Mirrored: green red / white blue. Then turned clockwise: white green / blue red.
        #expect(quadrantNames(of: orientation.apply(to: makeQuadrants())) == ["white", "green", "blue", "red"])
    }

    @Test func fourTurnsComeBackToTheStart() {
        var orientation = EndoscopeOrientation()
        for _ in 0..<4 {
            orientation.rotateClockwise()
        }

        #expect(orientation == EndoscopeOrientation())
        #expect(quadrantNames(of: orientation.apply(to: makeQuadrants())) == ["red", "green", "blue", "white"])
    }

    @Test func quarterTurnsSwapWidthAndHeight() {
        let wide = CIImage(color: .red).cropped(to: CGRect(x: 10, y: 20, width: 640, height: 480))
        var orientation = EndoscopeOrientation()

        #expect(orientation.apply(to: wide).extent == CGRect(x: 0, y: 0, width: 640, height: 480))

        orientation.rotateClockwise()
        #expect(orientation.apply(to: wide).extent == CGRect(x: 0, y: 0, width: 480, height: 640))

        orientation.rotateClockwise()
        #expect(orientation.apply(to: wide).extent == CGRect(x: 0, y: 0, width: 640, height: 480))
    }
}
