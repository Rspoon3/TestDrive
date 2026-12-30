//
//  UVCCameraSession.swift
//  TestDrive
//

import AVFoundation
import CoreGraphics
import VideoToolbox

/// Streams frames from a standard USB video-class (UVC) camera.
///®
/// Many cheap borescopes, such as the Klein Tools ET16, are plain webcams. On iPad, AVFoundation
/// exposes them as external cameras, so no custom protocol (and no Wi-Fi) is needed. iPhone doesn't
/// list them. Compare ``EndoscopeSession``, which speaks the
/// MFi protocol of the "supercamera".
nonisolated final class UVCCameraSession: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    /// Something that happened on the camera. Delivered on the session's queue.
    enum Event {
        /// The camera is running.
        case started(name: String, width: Int, height: Int)
        /// A new picture.
        case frame(CGImage)
        /// The camera couldn't be used.
        case failed(String)
    }

    /// Watches for external cameras. It is kept alive so its `devices` list stays current as cameras come and go.
    private static let discovery = AVCaptureDevice.DiscoverySession(
        deviceTypes: [.external],
        mediaType: .video,
        position: .unspecified
    )

    /// The external cameras currently attached.
    ///
    /// Apple documents `.external` cameras for iPad only: iPhone doesn't list UVC cameras to apps.
    static var attachedDevices: [AVCaptureDevice] {
        discovery.devices
    }

    private let device: AVCaptureDevice
    private let handler: @Sendable (Event) -> Void
    private let queue = DispatchQueue(label: "UVCCameraSession")
    private let captureSession = AVCaptureSession()
    private var isRunning = false

    // MARK: - Initializer

    /// Creates a session. Nothing happens until ``start()``.
    /// - Parameters:
    ///   - device: The external camera to stream.
    ///   - handler: Called with each ``Event``, on a background queue.
    init(device: AVCaptureDevice, handler: @escaping @Sendable (Event) -> Void) {
        self.device = device
        self.handler = handler
    }

    // MARK: - Public Helpers

    /// Asks for camera permission if needed, then starts streaming.
    func start() {
        queue.async { [self] in
            guard !isRunning else { return }
            isRunning = true

            AVCaptureDevice.requestAccess(for: .video) { [self] granted in
                queue.async { [self] in
                    guard isRunning else { return }
                    guard granted else {
                        isRunning = false
                        handler(.failed("Allow camera access in Settings to use this camera."))
                        return
                    }
                    configureAndRun()
                }
            }
        }
    }

    /// Stops streaming and releases the camera.
    func stop() {
        queue.async { [self] in
            isRunning = false
            if captureSession.isRunning {
                captureSession.stopRunning()
            }
            for input in captureSession.inputs {
                captureSession.removeInput(input)
            }
            for output in captureSession.outputs {
                captureSession.removeOutput(output)
            }
        }
    }

    // MARK: - AVCaptureVideoDataOutputSampleBufferDelegate

    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard isRunning, let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        var image: CGImage?
        VTCreateCGImageFromCVPixelBuffer(pixelBuffer, options: nil, imageOut: &image)
        if let image {
            handler(.frame(image))
        }
    }

    // MARK: - Private Helpers

    private func configureAndRun() {
        do {
            let input = try AVCaptureDeviceInput(device: device)
            guard captureSession.canAddInput(input) else {
                throw ConfigurationError.rejected("The camera can't be used by this device.")
            }

            captureSession.beginConfiguration()
            captureSession.sessionPreset = .inputPriority
            captureSession.addInput(input)

            let output = AVCaptureVideoDataOutput()
            output.alwaysDiscardsLateVideoFrames = true
            output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            output.setSampleBufferDelegate(self, queue: queue)
            guard captureSession.canAddOutput(output) else {
                captureSession.commitConfiguration()
                throw ConfigurationError.rejected("Video output isn't available.")
            }
            captureSession.addOutput(output)
            captureSession.commitConfiguration()

            let dimensions = try selectBestFormat()
            captureSession.startRunning()
            handler(.started(name: device.localizedName, width: Int(dimensions.width), height: Int(dimensions.height)))
        } catch {
            isRunning = false
            handler(.failed(error.localizedDescription))
        }
    }

    /// Chooses the sharpest format the camera offers, preferring one that runs at 15 fps or better.
    private func selectBestFormat() throws -> CMVideoDimensions {
        let candidates = device.formats.map { format in
            (
                format: format,
                dimensions: CMVideoFormatDescriptionGetDimensions(format.formatDescription),
                maxFrameRate: format.videoSupportedFrameRateRanges.map(\.maxFrameRate).max() ?? 0
            )
        }

        let smooth = candidates.filter { $0.maxFrameRate >= 15 }
        let best = (smooth.isEmpty ? candidates : smooth).max {
            Int($0.dimensions.width) * Int($0.dimensions.height) < Int($1.dimensions.width) * Int($1.dimensions.height)
        }

        guard let best else {
            return CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
        }

        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }
        device.activeFormat = best.format
        return best.dimensions
    }

    private enum ConfigurationError: LocalizedError {
        case rejected(String)

        var errorDescription: String? {
            switch self {
            case .rejected(let reason): reason
            }
        }
    }
}
