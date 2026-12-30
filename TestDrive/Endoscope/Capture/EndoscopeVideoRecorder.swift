//
//  EndoscopeVideoRecorder.swift
//  TestDrive
//

import AVFoundation
import CoreGraphics
import CoreVideo

/// Records processed frames into an H.264 `.mp4` file.
///
/// The camera delivers frames at an uneven rate, so each frame is stamped with the time it arrived
/// rather than a fixed frame rate. Every frame is drawn into a canvas of one fixed size, so a
/// rotation or zoom change in the middle of a recording letterboxes instead of breaking the file.
nonisolated final class EndoscopeVideoRecorder: @unchecked Sendable {
    /// Reasons recording can fail.
    enum RecorderError: LocalizedError {
        /// The writer could not be created or started.
        case cannotStart(String)
        /// Finishing was requested before any frame arrived.
        case noFrames
        /// The writer failed while recording or finishing.
        case failed(String)

        var errorDescription: String? {
            switch self {
            case .cannotStart(let reason): "Couldn't start recording: \(reason)"
            case .noFrames: "No video frames were recorded."
            case .failed(let reason): "Recording failed: \(reason)"
            }
        }
    }

    /// Where the movie is written.
    let url: URL

    /// The size every frame is drawn into, in pixels.
    let canvasSize: CGSize

    private let writer: AVAssetWriter
    private let input: AVAssetWriterInput
    private let adaptor: AVAssetWriterInputPixelBufferAdaptor
    private let queue = DispatchQueue(label: "EndoscopeVideoRecorder")

    // Everything below is only touched on `queue`.
    private var firstFrameTime: CMTime?
    private var lastPresentationTime = CMTime.invalid
    private var frameCount = 0

    // MARK: - Initializer

    /// Creates a recorder and opens its file.
    /// - Parameter canvasSize: The size of every video frame, in pixels. Rounded down to even numbers, as H.264 requires.
    init(canvasSize: CGSize) throws {
        let width = Int(canvasSize.width) & ~1
        let height = Int(canvasSize.height) & ~1
        self.canvasSize = CGSize(width: width, height: height)

        url = FileManager.default.temporaryDirectory
            .appending(path: "Endoscope-\(UUID().uuidString).mp4")

        do {
            writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        } catch {
            throw RecorderError.cannotStart(error.localizedDescription)
        }

        input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 6_000_000,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
            ],
        ])
        input.expectsMediaDataInRealTime = true

        adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: width,
                kCVPixelBufferHeightKey as String: height,
            ]
        )

        guard writer.canAdd(input) else {
            throw RecorderError.cannotStart("The video track was rejected.")
        }
        writer.add(input)

        guard writer.startWriting() else {
            throw RecorderError.cannotStart(writer.error?.localizedDescription ?? "Unknown error.")
        }
    }

    // MARK: - Public Helpers

    /// Adds a frame, stamped with the current time. Frames are dropped if the encoder is behind.
    func append(_ image: CGImage) {
        let time = CMClockGetTime(CMClockGetHostTimeClock())

        queue.async { [self] in
            guard writer.status == .writing, input.isReadyForMoreMediaData else { return }

            let start = firstFrameTime ?? time
            if firstFrameTime == nil {
                firstFrameTime = time
                writer.startSession(atSourceTime: .zero)
            }

            var presentationTime = CMTimeSubtract(time, start)
            // Timestamps must strictly increase.
            if lastPresentationTime.isValid, presentationTime <= lastPresentationTime {
                presentationTime = CMTimeAdd(lastPresentationTime, CMTime(value: 1, timescale: 1000))
            }

            guard let buffer = makePixelBuffer(from: image) else { return }
            if adaptor.append(buffer, withPresentationTime: presentationTime) {
                lastPresentationTime = presentationTime
                frameCount += 1
            }
        }
    }

    /// Finishes the file.
    /// - Returns: The URL of the finished movie.
    /// - Throws: ``RecorderError`` if nothing was recorded or the writer failed.
    func finish() async throws -> URL {
        let frames: Int = await withCheckedContinuation { continuation in
            queue.async { [self] in
                continuation.resume(returning: frameCount)
            }
        }

        guard frames > 0 else {
            writer.cancelWriting()
            try? FileManager.default.removeItem(at: url)
            throw RecorderError.noFrames
        }

        queue.sync {
            input.markAsFinished()
        }
        await writer.finishWriting()

        if writer.status == .failed {
            throw RecorderError.failed(writer.error?.localizedDescription ?? "Unknown error.")
        }
        return url
    }

    /// Throws the recording away.
    func cancel() {
        queue.sync {
            writer.cancelWriting()
        }
        try? FileManager.default.removeItem(at: url)
    }

    // MARK: - Private Helpers

    /// Draws the image, scaled to fit and centered on black, into a pixel buffer from the adaptor's pool.
    private func makePixelBuffer(from image: CGImage) -> CVPixelBuffer? {
        guard let pool = adaptor.pixelBufferPool else { return nil }

        var buffer: CVPixelBuffer?
        guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess, let buffer else {
            return nil
        }

        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }

        guard let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: Int(canvasSize.width),
            height: Int(canvasSize.height),
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        ) else {
            return nil
        }

        context.setFillColor(CGColor(gray: 0, alpha: 1))
        context.fill(CGRect(origin: .zero, size: canvasSize))
        context.interpolationQuality = .high

        let scale = min(canvasSize.width / Double(image.width), canvasSize.height / Double(image.height))
        let size = CGSize(width: Double(image.width) * scale, height: Double(image.height) * scale)
        let rect = CGRect(
            x: (canvasSize.width - size.width) / 2,
            y: (canvasSize.height - size.height) / 2,
            width: size.width,
            height: size.height
        )
        context.draw(image, in: rect)

        return buffer
    }
}
