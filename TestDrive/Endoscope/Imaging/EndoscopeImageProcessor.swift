//
//  EndoscopeImageProcessor.swift
//  TestDrive
//

import CoreGraphics
import CoreImage

/// Turns the camera's raw 640×480 frames into the picture the user sees, saves and records.
///
/// The sensor is small and noisy, so each frame is cleaned up before it is enlarged. The steps are:
/// orient, crop to the zoom region, reduce noise, enlarge with a Lanczos filter, then sharpen.
/// Doing the enlarging here, rather than leaving it to the screen, keeps photos and videos crisp too.
nonisolated final class EndoscopeImageProcessor: @unchecked Sendable {
    /// The settings a frame is processed with.
    struct Settings: Equatable {
        /// How the picture is turned and flipped.
        var orientation = EndoscopeOrientation()

        /// The digital zoom region.
        var zoom = EndoscopeZoom()

        /// Drops all color, like the vendor app's black-and-white button.
        var isGrayscale = false
    }

    /// The length of the output's long edge, in pixels. The short edge follows the frame's aspect ratio.
    let outputLongEdge: Double

    private let context: CIContext

    // MARK: - Initializer

    /// Creates a processor.
    /// - Parameter outputLongEdge: The length of the output's long edge, in pixels.
    init(outputLongEdge: Double = 1280) {
        self.outputLongEdge = outputLongEdge
        // The shared context is thread-safe and keeps its GPU resources between frames.
        context = CIContext(options: [.workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB) as Any])
    }

    // MARK: - Public Helpers

    /// Processes one frame.
    /// - Parameters:
    ///   - image: A raw frame from the camera.
    ///   - settings: Orientation, zoom and color options.
    /// - Returns: The finished image, or `nil` if rendering fails.
    func process(_ image: CGImage, settings: Settings) -> CGImage? {
        var result = settings.orientation.apply(to: CIImage(cgImage: image))

        // Zoom: the crop rectangle uses a top-left origin, Core Image uses bottom-left.
        if settings.zoom.isZoomed {
            let extent = result.extent
            let crop = settings.zoom.cropRect(width: Int(extent.width), height: Int(extent.height))
            let flipped = CGRect(x: crop.minX, y: extent.height - crop.maxY, width: crop.width, height: crop.height)
            result = result
                .cropped(to: flipped)
                .transformed(by: CGAffineTransform(translationX: -flipped.minX, y: -flipped.minY))
        }

        let source = result.extent

        // Clean up the sensor noise at native size, where it is cheapest and most effective.
        result = result.applyingFilter("CINoiseReduction", parameters: [
            "inputNoiseLevel": 0.02,
            "inputSharpness": 0.4,
        ])

        let scale = outputLongEdge / max(source.width, source.height)
        result = result.applyingFilter("CILanczosScaleTransform", parameters: [
            kCIInputScaleKey: scale,
            kCIInputAspectRatioKey: 1,
        ])

        result = result.applyingFilter("CIUnsharpMask", parameters: [
            kCIInputRadiusKey: 2.0,
            kCIInputIntensityKey: 0.6,
        ])

        if settings.isGrayscale {
            result = result.applyingFilter("CIColorControls", parameters: [
                kCIInputSaturationKey: 0,
            ])
        }

        let outputRect = CGRect(
            x: 0,
            y: 0,
            width: (source.width * scale).rounded(),
            height: (source.height * scale).rounded()
        )
        return context.createCGImage(result.cropped(to: outputRect), from: outputRect)
    }
}
