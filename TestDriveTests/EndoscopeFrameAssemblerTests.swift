//
//  EndoscopeFrameAssemblerTests.swift
//  TestDriveTests
//

import Foundation
import Testing
@testable import TestDrive

struct EndoscopeFrameAssemblerTests {
    private static let info = EndoscopeDeviceInfo(
        vendor: "test", product: "test", firmware: "1", width: 8, height: 4
    )
    private static var frameLength: Int { info.frameByteCount }

    /// A well-formed trailer: `DD CC 01 <len LE32>`, the button flag at byte 7, zero padded.
    private static func trailer(button: Bool = false) -> Data {
        var bytes = EndoscopeProtocol.trailerMagic
        let length = UInt32(frameLength)
        bytes += (0..<4).map { UInt8(truncatingIfNeeded: length >> ($0 * 8)) }
        bytes.append(button ? 1 : 0)
        bytes += [UInt8](repeating: 0, count: EndoscopeProtocol.trailerLength - bytes.count)
        return Data(bytes)
    }

    private static func pixels(_ value: UInt8, count: Int? = nil) -> Data {
        Data(repeating: value, count: count ?? frameLength)
    }

    @Test func assemblesFramesFromOneBigRead() {
        var assembler = EndoscopeFrameAssembler(info: Self.info)
        let stream = Self.trailer() + Self.pixels(1) + Self.trailer() + Self.pixels(2) + Self.trailer()

        let frames = assembler.append(stream)

        #expect(frames.map(\.sequence) == [0, 1])
        #expect(frames.map(\.pixels) == [Self.pixels(1), Self.pixels(2)])
        #expect(frames.map(\.width) == [8, 8])
        #expect(frames.map(\.height) == [4, 4])
        #expect(assembler.droppedFrameCount == 0)
    }

    @Test(arguments: [1, 7, 511, 513, 64, 1000])
    func isIndependentOfReadChunking(chunkSize: Int) {
        var assembler = EndoscopeFrameAssembler(info: Self.info)
        let stream = Self.trailer() + Self.pixels(1) + Self.trailer() + Self.pixels(2) + Self.trailer()

        var frames: [EndoscopeFrame] = []
        var offset = 0
        while offset < stream.count {
            let end = min(offset + chunkSize, stream.count)
            frames += assembler.append(stream.subdata(in: offset..<end))
            offset = end
        }

        #expect(frames.map(\.pixels) == [Self.pixels(1), Self.pixels(2)])
    }

    @Test func buttonStateComesFromTheTrailerBeforeTheFrame() {
        var assembler = EndoscopeFrameAssembler(info: Self.info)
        let stream = Self.trailer(button: true) + Self.pixels(1)
            + Self.trailer(button: false) + Self.pixels(2)
            + Self.trailer()

        let frames = assembler.append(stream)

        #expect(frames.map(\.isButtonPressed) == [true, false])
    }

    @Test func dropsShortFrameAndResynchronizes() {
        var assembler = EndoscopeFrameAssembler(info: Self.info)
        let stream = Self.trailer()
            + Self.pixels(1, count: Self.frameLength - 24) // camera dropped some bytes
            + Self.trailer()
            + Self.pixels(2)
            + Self.trailer()

        let frames = assembler.append(stream)

        #expect(frames.map(\.pixels) == [Self.pixels(2)])
        #expect(assembler.droppedFrameCount == 1)
    }

    @Test func skipsLeadingGarbageBeforeFirstTrailer() {
        var assembler = EndoscopeFrameAssembler(info: Self.info)
        let garbage = Data([0xCC, 0xBB, 0x05, 0x01, 0x02, 0x03, 0x04])
        let stream = garbage + Self.trailer() + Self.pixels(9) + Self.trailer()

        let frames = assembler.append(stream)

        #expect(frames.map(\.pixels) == [Self.pixels(9)])
    }

    @Test func emitsNothingUntilAFullFrameArrives() {
        var assembler = EndoscopeFrameAssembler(info: Self.info)

        #expect(assembler.append(Self.trailer() + Self.pixels(1, count: 10)).isEmpty)
    }
}
