//
//  EndoscopeSession.swift
//  TestDrive
//

import CoreGraphics
import ExternalAccessory
import Foundation

/// Talks to the endoscope over an `EASession`.
///
/// The session owns a dedicated thread with a run loop on which the accessory's streams are
/// scheduled. Events are reported through `onEvent` **on that thread**; hop to the main actor
/// before touching UI state.
///
/// Handshake:
/// 1. Send `stopStream` (in case a previous run left the camera streaming), then `deviceInfo`.
/// 2. Wait for the 500-byte info block, resending `deviceInfo` once a second if nothing arrives.
/// 3. Send `startStream`, then feed every received byte to ``EndoscopeFrameAssembler``.
nonisolated final class EndoscopeSession: NSObject, StreamDelegate, @unchecked Sendable {
    /// Something that happened on the session.
    enum Event {
        /// The streams opened and the handshake began.
        case opened
        /// The camera identified itself.
        case info(EndoscopeDeviceInfo)
        /// A decoded video frame.
        case frame(image: CGImage, isButtonPressed: Bool, sequence: Int)
        /// The session ended unexpectedly. No further events follow.
        case failed(String)
    }

    private let accessory: EAAccessory
    private let onEvent: @Sendable (Event) -> Void

    // Everything below is only touched on `thread`.
    private var thread: Thread?
    private var session: EASession?
    private var assembler: EndoscopeFrameAssembler?
    private var incoming = Data()
    private var pendingWrites: [Data] = []
    private var infoRetryTimer: Timer?
    private var infoRetryCount = 0
    private var didFinish = false

    private static let readChunkSize = 64 * 1024
    private static let maxInfoRetries = 5

    // MARK: - Initializer

    /// Creates a session for a connected endoscope. Call ``start()`` to open it.
    /// - Parameters:
    ///   - accessory: An accessory advertising ``EndoscopeProtocol/accessoryProtocolName``.
    ///   - onEvent: Called on the session's thread for every ``Event``.
    init(accessory: EAAccessory, onEvent: @escaping @Sendable (Event) -> Void) {
        self.accessory = accessory
        self.onEvent = onEvent
        super.init()
    }

    // MARK: - Public Helpers

    /// Opens the session on a new background thread.
    func start() {
        let thread = Thread { [weak self] in
            self?.runLoopMain()
        }
        thread.name = "EndoscopeSession"
        thread.qualityOfService = .userInitiated
        self.thread = thread
        thread.start()
    }

    /// Asks the camera to stop streaming and closes the session. Safe to call more than once.
    func stop() {
        guard let thread else { return }
        perform(#selector(shutdown), on: thread, with: nil, waitUntilDone: false)
    }

    // MARK: - StreamDelegate

    func stream(_ aStream: Stream, handle eventCode: Stream.Event) {
        switch eventCode {
        case .hasBytesAvailable:
            if let input = aStream as? InputStream {
                readAvailableBytes(from: input)
            }
        case .hasSpaceAvailable:
            flushWrites()
        case .errorOccurred:
            fail("Stream error: \(aStream.streamError?.localizedDescription ?? "unknown")")
        case .endEncountered:
            fail("The camera closed the connection.")
        default:
            break
        }
    }

    // MARK: - Private Helpers

    private func runLoopMain() {
        guard let session = EASession(
            accessory: accessory,
            forProtocol: EndoscopeProtocol.accessoryProtocolName
        ), let input = session.inputStream, let output = session.outputStream else {
            fail("Couldn't open an accessory session for \(EndoscopeProtocol.accessoryProtocolName).")
            return
        }

        self.session = session
        let runLoop = RunLoop.current

        for stream in [input, output] as [Stream] {
            stream.delegate = self
            stream.schedule(in: runLoop, forMode: .default)
            stream.open()
        }

        onEvent(.opened)

        // Reset any stream left running by a previous launch, then ask who we're talking to.
        enqueue(.stopStream)
        requestDeviceInfo()

        while !didFinish, runLoop.run(mode: .default, before: .distantFuture) {}
    }

    private func requestDeviceInfo() {
        enqueue(.deviceInfo)

        infoRetryTimer?.invalidate()
        infoRetryTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: false) { [weak self] _ in
            guard let self, self.assembler == nil else { return }
            self.infoRetryCount += 1
            if self.infoRetryCount > Self.maxInfoRetries {
                self.fail("The camera didn't answer the device-info request.")
            } else {
                self.requestDeviceInfo()
            }
        }
    }

    private func enqueue(_ command: EndoscopeCommand) {
        pendingWrites.append(command.packet)
        flushWrites()
    }

    private func flushWrites() {
        guard let output = session?.outputStream else { return }

        while output.hasSpaceAvailable, !pendingWrites.isEmpty {
            let data = pendingWrites.removeFirst()
            let written = data.withUnsafeBytes { buffer in
                output.write(buffer.bindMemory(to: UInt8.self).baseAddress!, maxLength: data.count)
            }

            if written < 0 {
                fail("Couldn't write to the camera: \(output.streamError?.localizedDescription ?? "unknown")")
                return
            }
            if written < data.count {
                pendingWrites.insert(data.subdata(in: written..<data.count), at: 0)
            }
        }
    }

    private func readAvailableBytes(from input: InputStream) {
        var buffer = [UInt8](repeating: 0, count: Self.readChunkSize)

        while input.hasBytesAvailable {
            let count = input.read(&buffer, maxLength: buffer.count)
            guard count > 0 else {
                if count < 0 {
                    fail("Couldn't read from the camera: \(input.streamError?.localizedDescription ?? "unknown")")
                }
                return
            }
            handle(Data(buffer[0..<count]))
        }
    }

    private func handle(_ data: Data) {
        guard assembler != nil else {
            incoming.append(data)
            guard let info = extractDeviceInfo() else { return }

            infoRetryTimer?.invalidate()
            incoming.removeAll()
            assembler = EndoscopeFrameAssembler(info: info)
            onEvent(.info(info))
            enqueue(.startStream)
            return
        }

        let frames = assembler?.append(data) ?? []

        for frame in frames {
            guard let image = YUYVImageConverter.makeImage(from: frame) else { continue }
            onEvent(.frame(
                image: image,
                isButtonPressed: frame.isButtonPressed,
                sequence: frame.sequence
            ))
        }
    }

    /// Looks for a valid 500-byte device-info block in `incoming`.
    private func extractDeviceInfo() -> EndoscopeDeviceInfo? {
        let marker = EndoscopeProtocol.commandHeader + [EndoscopeCommand.deviceInfo.rawValue]
        let bytes = [UInt8](incoming)
        var index = 0

        while index + EndoscopeProtocol.responseBlockLength <= bytes.count {
            if Array(bytes[index..<index + marker.count]) == marker {
                let block = Data(bytes[index..<index + EndoscopeProtocol.responseBlockLength])
                if let info = EndoscopeDeviceInfo(response: block) {
                    return info
                }
            }
            index += 1
        }

        // Don't let leftover frame data from a still-streaming camera grow without bound.
        if incoming.count > 2 * 1024 * 1024 {
            incoming = incoming.suffix(EndoscopeProtocol.responseBlockLength)
        }
        return nil
    }

    @objc private func shutdown() {
        guard !didFinish else { return }

        if let output = session?.outputStream, output.hasSpaceAvailable {
            let stop = EndoscopeCommand.stopStream.packet
            _ = stop.withUnsafeBytes { buffer in
                output.write(buffer.bindMemory(to: UInt8.self).baseAddress!, maxLength: stop.count)
            }
        }
        finish()
    }

    private func fail(_ message: String) {
        guard !didFinish else { return }
        finish()
        onEvent(.failed(message))
    }

    private func finish() {
        didFinish = true
        infoRetryTimer?.invalidate()
        infoRetryTimer = nil

        for stream in [session?.inputStream, session?.outputStream] as [Stream?] {
            stream?.delegate = nil
            stream?.remove(from: .current, forMode: .default)
            stream?.close()
        }
        session = nil
        pendingWrites.removeAll()
    }
}
