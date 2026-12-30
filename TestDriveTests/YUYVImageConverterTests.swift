//
//  YUYVImageConverterTests.swift
//  TestDriveTests
//

import CoreGraphics
import Foundation
import Testing
@testable import TestDrive

struct YUYVImageConverterTests {
    private func frame(width: Int, height: Int, pixelPair: [UInt8]) -> EndoscopeFrame {
        let pairs = width * height / 2
        return EndoscopeFrame(
            pixels: Data(Array(repeating: pixelPair, count: pairs).flatMap(\.self)),
            width: width,
            height: height,
            isButtonPressed: false,
            sequence: 0
        )
    }

    /// Returns the first pixel as (r, g, b) from a BGRA / `noneSkipFirst` little-endian image.
    private func firstPixel(of image: CGImage) -> (r: Int, g: Int, b: Int)? {
        guard let data = image.dataProvider?.data as Data? else { return nil }
        return (r: Int(data[2]), g: Int(data[1]), b: Int(data[0]))
    }

    @Test func midGrayStaysMidGray() throws {
        // Y0 U Y1 V = 128 128 128 128 → neutral gray.
        let image = try #require(
            YUYVImageConverter.makeImage(from: frame(width: 4, height: 2, pixelPair: [128, 128, 128, 128]))
        )
        let pixel = try #require(firstPixel(of: image))

        #expect(image.width == 4)
        #expect(image.height == 2)
        #expect(abs(pixel.r - 128) <= 2)
        #expect(abs(pixel.g - 128) <= 2)
        #expect(abs(pixel.b - 128) <= 2)
    }

    @Test func bytesAreInterpretedAsYUYVNotUYVY() throws {
        // Full-range Y=255 with neutral chroma is white. If the byte order were UYVY the 255 would be
        // read as chroma and the pixel would be strongly colored instead.
        let image = try #require(
            YUYVImageConverter.makeImage(from: frame(width: 4, height: 2, pixelPair: [255, 128, 255, 128]))
        )
        let pixel = try #require(firstPixel(of: image))

        #expect(pixel.r >= 250)
        #expect(pixel.g >= 250)
        #expect(pixel.b >= 250)
    }

    @Test func rejectsWrongSizedBuffers() {
        let bad = EndoscopeFrame(
            pixels: Data(count: 10), width: 4, height: 2, isButtonPressed: false, sequence: 0
        )
        #expect(YUYVImageConverter.makeImage(from: bad) == nil)
    }
}
