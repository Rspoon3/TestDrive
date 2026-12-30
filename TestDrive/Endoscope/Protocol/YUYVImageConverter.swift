//
//  YUYVImageConverter.swift
//  TestDrive
//

import Accelerate
import CoreGraphics
import Foundation

/// Converts the camera's full-range YUYV 4:2:2 frames into displayable images.
nonisolated enum YUYVImageConverter {
    /// Renders a frame as an RGB `CGImage`.
    /// - Parameter frame: A complete frame from ``EndoscopeFrameAssembler``.
    /// - Returns: The image, or `nil` if the pixel buffer is the wrong size or conversion fails.
    static func makeImage(from frame: EndoscopeFrame) -> CGImage? {
        let width = frame.width
        let height = frame.height

        guard frame.pixels.count == width * height * 2 else { return nil }

        // The camera emits full-range BT.601 (verified: luma spans 0...255).
        var pixelRange = vImage_YpCbCrPixelRange(
            Yp_bias: 0,
            CbCr_bias: 128,
            YpRangeMax: 255,
            CbCrRangeMax: 255,
            YpMax: 255,
            YpMin: 0,
            CbCrMax: 255,
            CbCrMin: 0
        )

        var conversion = vImage_YpCbCrToARGB()
        guard vImageConvert_YpCbCrToARGB_GenerateConversion(
            kvImage_YpCbCrToARGBMatrix_ITU_R_601_4,
            &pixelRange,
            &conversion,
            kvImage422YpCbYpCr8,
            kvImageARGB8888,
            vImage_Flags(kvImageNoFlags)
        ) == kvImageNoError else {
            return nil
        }

        var output = [UInt8](repeating: 0, count: width * height * 4)

        let converted: Bool = frame.pixels.withUnsafeBytes { source in
            output.withUnsafeMutableBytes { destination in
                var sourceBuffer = vImage_Buffer(
                    data: UnsafeMutableRawPointer(mutating: source.baseAddress),
                    height: vImagePixelCount(height),
                    width: vImagePixelCount(width),
                    rowBytes: width * 2
                )
                var destinationBuffer = vImage_Buffer(
                    data: destination.baseAddress,
                    height: vImagePixelCount(height),
                    width: vImagePixelCount(width),
                    rowBytes: width * 4
                )
                // permuteMap {3,2,1,0} turns ARGB into BGRA, matching `.byteOrder32Little`.
                let permuteMap: [UInt8] = [3, 2, 1, 0]
                return vImageConvert_422YpCbYpCr8ToARGB8888(
                    &sourceBuffer,
                    &destinationBuffer,
                    &conversion,
                    permuteMap,
                    255,
                    vImage_Flags(kvImageNoFlags)
                ) == kvImageNoError
            }
        }

        guard converted, let provider = CGDataProvider(data: Data(output) as CFData) else {
            return nil
        }

        let bitmapInfo = CGBitmapInfo.byteOrder32Little.union(
            CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue)
        )

        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    }
}
