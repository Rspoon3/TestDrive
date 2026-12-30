//
//  EndoscopeCameraViewModel.swift
//  TestDrive
//

import AVFoundation
import CoreGraphics
import ExternalAccessory
import Observation
import UIKit

/// Drives ``EndoscopeCameraView``: finds the camera, owns its ``EndoscopeSession``, processes
/// frames for display, and handles photo and video capture.
@Observable
final class EndoscopeCameraViewModel {
    /// Where the connection currently stands.
    enum Status: Equatable {
        /// No endoscope is attached.
        case searching
        /// An endoscope was found and the handshake is in progress.
        case connecting(name: String)
        /// Frames are flowing.
        case streaming
        /// The session ended with an error. Call ``EndoscopeCameraViewModel/start()`` to retry.
        case failed(message: String)
    }

    /// What the shutter button does.
    enum CaptureMode: String, CaseIterable, Identifiable {
        /// Saves a still image.
        case photo
        /// Starts and stops a recording.
        case video

        var id: Self { self }
    }

    /// A short message about the last capture, shown briefly under the shutter.
    struct Notice: Equatable {
        /// The text to show.
        let text: String
        /// Whether the message reports a failure.
        let isError: Bool
    }

    /// Current connection state.
    private(set) var status: Status = .searching

    /// The latest frame after rotation, zoom, cleanup and enlargement. This is what is shown, saved and recorded.
    private(set) var displayImage: CGImage?

    /// How the picture is turned and flipped.
    private(set) var orientation = EndoscopeOrientation()

    /// Digital zoom and pan.
    private(set) var zoom = EndoscopeZoom()

    /// Whether color is removed from the picture.
    private(set) var isGrayscale = false

    /// What the shutter button does. The view locks this while ``isRecording``.
    var captureMode = CaptureMode.photo

    /// Whether a video is being recorded.
    private(set) var isRecording = false

    /// How long the current recording has run.
    private(set) var recordingDuration = Duration.zero

    /// A thumbnail of the most recent photo or video.
    private(set) var lastCapture: UIImage?

    /// The result of the most recent capture. Clears itself after a few seconds.
    private(set) var notice: Notice?

    /// One line describing the connected camera, for the diagnostics panel.
    private(set) var deviceSummary: String?

    /// Frames decoded during the last full second.
    private(set) var framesPerSecond = 0

    /// Human-readable summary of every accessory iOS currently reports. Helps when nothing connects.
    private(set) var accessorySummaries: [String] = []

    /// Why nothing is showing up, when the likely reason is a limit of the device rather than the camera.
    var searchHint: String? {
        guard status == .searching,
              UIDevice.current.userInterfaceIdiom == .phone,
              UVCCameraSession.attachedDevices.isEmpty
        else { return nil }

        return "iPhone can't read standard USB video (UVC) cameras. Apple supports them on iPad only. Cameras that use Apple's MFi accessory protocol still work."
    }

    private var session: EndoscopeSession?
    private var uvcSession: UVCCameraSession?
    private var generation = 0
    private var observers: [NSObjectProtocol] = []
    private var wasButtonPressed = false
    private var framesThisSecond = 0
    private var secondStart = ContinuousClock.now

    private var rawImage: CGImage?
    private let processor = EndoscopeImageProcessor()

    private var recorder: EndoscopeVideoRecorder?
    private var recordingStart = ContinuousClock.now
    private var noticeTask: Task<Void, Never>?

    // MARK: - Initializer

    /// Creates a view model. Call ``start()`` when the screen appears.
    init() {}

    // MARK: - Public Helpers

    /// Begins watching for the camera and connects if it is already plugged in.
    func start() {
        let manager = EAAccessoryManager.shared()
        manager.registerForLocalNotifications()

        if observers.isEmpty {
            let center = NotificationCenter.default
            observers = [
                center.addObserver(forName: .EAAccessoryDidConnect, object: nil, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.accessoriesChanged() }
                },
                center.addObserver(forName: .EAAccessoryDidDisconnect, object: nil, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.accessoriesChanged() }
                },
                center.addObserver(forName: AVCaptureDevice.wasConnectedNotification, object: nil, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.accessoriesChanged() }
                },
                center.addObserver(forName: AVCaptureDevice.wasDisconnectedNotification, object: nil, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.accessoriesChanged() }
                },
            ]
        }

        accessoriesChanged()
    }

    /// Stops streaming and releases the accessory so other apps can use it.
    func stop() {
        if isRecording {
            stopRecording()
        }
        endSession()
        status = .searching
    }

    /// Does what the shutter button does in the current ``captureMode``.
    func shutterTapped() {
        switch captureMode {
        case .photo: takePhoto()
        case .video: isRecording ? stopRecording() : startRecording()
        }
    }

    /// Saves what is on screen to Photos as a still image.
    func takePhoto() {
        guard let image = displayImage else { return }
        lastCapture = UIImage(cgImage: image)

        Task {
            do {
                try await EndoscopeMediaLibrary.savePhoto(image)
                show(Notice(text: "Photo saved to Photos", isError: false))
            } catch {
                show(Notice(text: error.localizedDescription, isError: true))
            }
        }
    }

    /// Turns the picture a quarter turn clockwise.
    func rotate() {
        orientation.rotateClockwise()
        // Panning is relative to the picture's edges, so a turn would leave the zoom region somewhere odd.
        zoom.reset()
        refreshDisplayImage()
    }

    /// Flips the picture left to right.
    func mirror() {
        orientation.toggleMirror()
        refreshDisplayImage()
    }

    /// Switches between color and black and white.
    func toggleGrayscale() {
        isGrayscale.toggle()
        refreshDisplayImage()
    }

    /// Sets the zoom magnification, clamped to ``EndoscopeZoom/scaleRange``.
    func setZoomScale(_ scale: Double) {
        zoom.setScale(scale)
        refreshDisplayImage()
    }

    /// Zooms in one step.
    func zoomIn() {
        zoom.zoomIn()
        refreshDisplayImage()
    }

    /// Zooms out one step.
    func zoomOut() {
        zoom.zoomOut()
        refreshDisplayImage()
    }

    /// Pans the zoomed view. See ``EndoscopeZoom/pan(dx:dy:)`` for the units.
    func panZoom(dx: Double, dy: Double) {
        zoom.pan(dx: dx, dy: dy)
        refreshDisplayImage()
    }

    /// Returns to the full frame.
    func resetZoom() {
        zoom.reset()
        refreshDisplayImage()
    }

    // MARK: - Private Helpers

    private var endoscope: EAAccessory? {
        EAAccessoryManager.shared().connectedAccessories.first {
            $0.protocolStrings.contains(EndoscopeProtocol.accessoryProtocolName)
        }
    }

    private func accessoriesChanged() {
        let uvcDevices = UVCCameraSession.attachedDevices

        accessorySummaries = EAAccessoryManager.shared().connectedAccessories.map {
            "\($0.name) · \($0.manufacturer) · \($0.protocolStrings.joined(separator: ", "))"
        } + uvcDevices.map {
            "\($0.localizedName) · USB video (UVC) · \($0.modelID)"
        }

        // The MFi "supercamera" wins if present; otherwise use any standard USB video camera.
        if let endoscope {
            guard session == nil, uvcSession == nil else { return }
            connect(to: endoscope)
        } else if let device = uvcDevices.first {
            guard session == nil, uvcSession == nil else { return }
            connect(to: device)
        } else {
            if isRecording {
                stopRecording()
            }
            endSession()
            status = .searching
        }
    }

    private func connect(to accessory: EAAccessory) {
        generation += 1
        let token = generation

        status = .connecting(name: accessory.name.isEmpty ? "Endoscope" : accessory.name)
        resetPicture()

        let session = EndoscopeSession(accessory: accessory) { [weak self] event in
            Task { @MainActor [weak self] in
                self?.handle(event, token: token)
            }
        }
        self.session = session
        session.start()
    }

    private func connect(to device: AVCaptureDevice) {
        generation += 1
        let token = generation

        status = .connecting(name: device.localizedName)
        resetPicture()

        let session = UVCCameraSession(device: device) { [weak self] event in
            Task { @MainActor [weak self] in
                self?.handle(event, token: token)
            }
        }
        uvcSession = session
        session.start()
    }

    private func resetPicture() {
        deviceSummary = nil
        rawImage = nil
        displayImage = nil
        wasButtonPressed = false
    }

    private func endSession() {
        generation += 1
        session?.stop()
        session = nil
        uvcSession?.stop()
        uvcSession = nil
        framesPerSecond = 0
    }

    private func handle(_ event: UVCCameraSession.Event, token: Int) {
        guard token == generation else { return }

        switch event {
        case .started(let name, let width, let height):
            deviceSummary = "\(name) · USB video (UVC) · \(width)×\(height)"
            status = .streaming

        case .frame(let image):
            receive(image)

        case .failed(let message):
            if isRecording {
                stopRecording()
            }
            uvcSession = nil
            framesPerSecond = 0
            status = .failed(message: message)
        }
    }

    /// Shows a new raw frame from either kind of camera.
    private func receive(_ image: CGImage) {
        rawImage = image
        refreshDisplayImage()
        updateFrameRate()
    }

    private func handle(_ event: EndoscopeSession.Event, token: Int) {
        // Ignore stragglers from a session we've already replaced or stopped.
        guard token == generation else { return }

        switch event {
        case .opened:
            break

        case .info(let info):
            deviceSummary = "\(info.vendor) \(info.product) · fw \(info.firmware) · \(info.width)×\(info.height)"
            status = .streaming

        case .frame(let image, let isButtonPressed, _):
            receive(image)

            // Treat the camera's physical button as a shutter: fire on the press, not the hold.
            if isButtonPressed, !wasButtonPressed {
                takePhoto()
            }
            wasButtonPressed = isButtonPressed

        case .failed(let message):
            if isRecording {
                stopRecording()
            }
            session = nil
            framesPerSecond = 0
            status = .failed(message: message)
        }
    }

    /// Rebuilds ``displayImage`` from the latest raw frame and feeds the recorder.
    private func refreshDisplayImage() {
        guard let rawImage else { return }

        let settings = EndoscopeImageProcessor.Settings(
            orientation: orientation,
            zoom: zoom,
            isGrayscale: isGrayscale
        )
        guard let image = processor.process(rawImage, settings: settings) else { return }
        displayImage = image

        if let recorder {
            recorder.append(image)
            recordingDuration = ContinuousClock.now - recordingStart
        }
    }

    private func startRecording() {
        guard let image = displayImage else { return }

        do {
            recorder = try EndoscopeVideoRecorder(canvasSize: CGSize(width: image.width, height: image.height))
        } catch {
            show(Notice(text: error.localizedDescription, isError: true))
            return
        }

        recordingStart = .now
        recordingDuration = .zero
        isRecording = true
        recorder?.append(image)
    }

    private func stopRecording() {
        guard let recorder else { return }
        self.recorder = nil
        isRecording = false

        if let displayImage {
            lastCapture = UIImage(cgImage: displayImage)
        }

        Task {
            do {
                let url = try await recorder.finish()
                try await EndoscopeMediaLibrary.saveVideo(at: url)
                show(Notice(text: "Video saved to Photos", isError: false))
            } catch {
                recorder.cancel()
                show(Notice(text: error.localizedDescription, isError: true))
            }
        }
    }

    private func show(_ notice: Notice) {
        self.notice = notice

        noticeTask?.cancel()
        noticeTask = Task {
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            self.notice = nil
        }
    }

    private func updateFrameRate() {
        framesThisSecond += 1

        let now = ContinuousClock.now
        if now - secondStart >= .seconds(1) {
            framesPerSecond = framesThisSecond
            framesThisSecond = 0
            secondStart = now
        }
    }
}
