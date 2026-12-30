//
//  EndoscopeImageProcessorTests.swift
//  TestDriveTests
//

import CoreGraphics
import Foundation
import Testing
@testable import TestDrive

struct EndoscopeImageProcessorTests {
    /// A 640×480 frame with a horizontal red-to-blue gradient.
    private func makeFrame() -> CGImage {
        let width = 640
        let height = 480
        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        for y in 0..<height {
            for x in 0..<width {
                let offset = (y * width + x) * 4
                pixels[offset] = UInt8(255 * (width - 1 - x) / (width - 1))
                pixels[offset + 1] = 40
                pixels[offset + 2] = UInt8(255 * x / (width - 1))
            }
        }

        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: CGDataProvider(data: Data(pixels) as CFData)!,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )!
    }

    /// The red, green and blue bytes of the pixel a quarter of the way across the image.
    /// (The middle of the test gradient is a neutral purple, which can't show color being removed.)
    private func centerPixel(of image: CGImage) -> [UInt8] {
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGContext(
            data: &pixel,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.draw(image, in: CGRect(x: -image.width / 4, y: -image.height / 2, width: image.width, height: image.height))
        return Array(pixel[0..<3])
    }

    @Test func enlargesTheFrameToTheOutputSize() throws {
        let processor = EndoscopeImageProcessor(outputLongEdge: 1280)
        let output = try #require(processor.process(makeFrame(), settings: .init()))

        #expect(output.width == 1280)
        #expect(output.height == 960)
    }

    @Test func aTurnedPictureIsTallerThanWide() throws {
        let processor = EndoscopeImageProcessor(outputLongEdge: 1280)
        var settings = EndoscopeImageProcessor.Settings()
        settings.orientation.rotateClockwise()

        let output = try #require(processor.process(makeFrame(), settings: settings))

        #expect(output.width == 960)
        #expect(output.height == 1280)
    }

    @Test func zoomCropsBeforeEnlarging() throws {
        let processor = EndoscopeImageProcessor(outputLongEdge: 1280)
        var settings = EndoscopeImageProcessor.Settings()
        settings.zoom.setScale(2)

        let output = try #require(processor.process(makeFrame(), settings: settings))

        // The center half is still 4:3, so it fills the same output size.
        #expect(output.width == 1280)
        #expect(output.height == 960)
    }

    @Test func grayscaleRemovesColor() throws {
        let processor = EndoscopeImageProcessor()
        var settings = EndoscopeImageProcessor.Settings()

        let color = centerPixel(of: try #require(processor.process(makeFrame(), settings: settings)))
        #expect(color[0] != color[2], "The test frame should be colorful")

        settings.isGrayscale = true
        let gray = centerPixel(of: try #require(processor.process(makeFrame(), settings: settings)))
        #expect(abs(Int(gray[0]) - Int(gray[1])) <= 1)
        #expect(abs(Int(gray[1]) - Int(gray[2])) <= 1)
    }
}
