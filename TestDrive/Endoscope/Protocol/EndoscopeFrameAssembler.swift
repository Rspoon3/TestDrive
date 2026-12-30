//
//  EndoscopeFrameAssembler.swift
//  TestDrive
//

import Foundation

/// Reassembles the camera's byte stream into complete frames.
///
/// Once streaming starts the camera sends: `T D T D T D …` where `D` is `width * height * 2`
/// bytes of YUYV pixels and `T` is a 511-byte trailer beginning `DD CC 01 <len LE32>`. The
/// trailer *precedes* the frame it describes. Over raw USB each `D+T` arrives as one bulk
/// transfer, but `EAInputStream` may split or merge reads arbitrarily, so this type never relies
/// on read boundaries. It locks on to the trailer signature and, if a frame arrives short
/// (the camera occasionally drops data), discards it and re-locks on the next trailer.
nonisolated struct EndoscopeFrameAssembler {
    /// Number of malformed/short frames discarded so far.
    private(set) var droppedFrameCount = 0

    private let width: Int
    private let height: Int
    private let frameLength: Int
    private let signature: [UInt8]

    private var buffer: [UInt8] = []
    private var head = 0
    private var isSynchronized = false
    private var isButtonPressed = false
    private var sequence = 0

    // MARK: - Initializer

    /// Creates an assembler for a stream with the given geometry.
    /// - Parameter info: The device info reported by the camera.
    init(info: EndoscopeDeviceInfo) {
        self.width = info.width
        self.height = info.height
        self.frameLength = info.frameByteCount

        let length = UInt32(info.frameByteCount)
        let lengthBytes = (0..<4).map { UInt8(truncatingIfNeeded: length >> ($0 * 8)) }
        self.signature = EndoscopeProtocol.trailerMagic + lengthBytes
    }

    // MARK: - Public Helpers

    /// Feeds newly received bytes and returns any frames that are now complete.
    /// - Parameter data: Bytes read from the accessory's input stream, in order.
    /// - Returns: Zero or more complete frames, oldest first.
    mutating func append(_ data: Data) -> [EndoscopeFrame] {
        buffer.append(contentsOf: data)

        var frames: [EndoscopeFrame] = []

        while true {
            if isSynchronized {
                let needed = frameLength + EndoscopeProtocol.trailerLength
                guard buffer.count - head >= needed else { break }

                guard matchesSignature(at: head + frameLength) else {
                    // The frame was short, so the next trailer isn't where we expected.
                    isSynchronized = false
                    droppedFrameCount += 1
                    continue
                }

                let pixels = Data(buffer[head..<head + frameLength])
                frames.append(
                    EndoscopeFrame(
                        pixels: pixels,
                        width: width,
                        height: height,
                        isButtonPressed: isButtonPressed,
                        sequence: sequence
                    )
                )
                sequence += 1

                let trailerStart = head + frameLength
                isButtonPressed = buffer[trailerStart + EndoscopeProtocol.trailerButtonOffset] != 0
                head += needed
            } else {
                guard let start = indexOfSignature(from: head) else {
                    // Keep a tail in case a signature straddles two reads.
                    head = max(head, buffer.count - (signature.count - 1))
                    break
                }

                guard buffer.count - start >= EndoscopeProtocol.trailerLength else {
                    head = start
                    break
                }

                isButtonPressed = buffer[start + EndoscopeProtocol.trailerButtonOffset] != 0
                head = start + EndoscopeProtocol.trailerLength
                isSynchronized = true
            }
        }

        compactIfNeeded()
        return frames
    }

    // MARK: - Private Helpers

    private func matchesSignature(at index: Int) -> Bool {
        guard index + signature.count <= buffer.count else { return false }
        for offset in 0..<signature.count where buffer[index + offset] != signature[offset] {
            return false
        }
        return true
    }

    private func indexOfSignature(from start: Int) -> Int? {
        guard buffer.count - start >= signature.count else { return nil }
        let last = buffer.count - signature.count
        var index = start
        while index <= last {
            if buffer[index] == signature[0], matchesSignature(at: index) {
                return index
            }
            index += 1
        }
        return nil
    }

    private mutating func compactIfNeeded() {
        guard head > 0, head >= buffer.count || head > 1 << 20 else { return }
        buffer.removeFirst(head)
        head = 0
    }
}
