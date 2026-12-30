//
//  EndoscopeDeviceInfoTests.swift
//  TestDriveTests
//

import Foundation
import Testing
@testable import TestDrive

struct EndoscopeDeviceInfoTests {
    /// The first 56 bytes of the 500-byte block a real camera (USB 2CE3:3828) returned for
    /// `CC BB 01 00 00`. The remainder of the block is zero padding.
    static let realResponseHex =
        "ccbb0101e000016934736561736f6e0000000000000000737534702d3030320000000000000000352e302e3133000002006009008002e001"

    static func block(hex: String = realResponseHex) -> Data {
        var data = Data()
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2)
            data.append(UInt8(hex[index..<next], radix: 16)!)
            index = next
        }
        data.append(Data(count: EndoscopeProtocol.responseBlockLength - data.count))
        return data
    }

    @Test func parsesRealCameraResponse() throws {
        let info = try #require(EndoscopeDeviceInfo(response: Self.block()))

        #expect(info.vendor == "i4season")
        #expect(info.product == "su4p-002")
        #expect(info.firmware == "5.0.13")
        #expect(info.pixelFormatCode == 2)
        #expect(info.width == 640)
        #expect(info.height == 480)
        #expect(info.frameByteCount == 614_400)
    }

    @Test func rejectsWrongHeader() {
        var data = Self.block()
        data[0] = 0x00
        #expect(EndoscopeDeviceInfo(response: data) == nil)
    }

    @Test func rejectsOtherCommandResponses() {
        var data = Self.block()
        data[2] = EndoscopeCommand.startStream.rawValue
        #expect(EndoscopeDeviceInfo(response: data) == nil)
    }

    @Test func rejectsTruncatedResponse() {
        #expect(EndoscopeDeviceInfo(response: Self.block().prefix(40)) == nil)
    }

    @Test func rejectsZeroSizedFrames() {
        var data = Self.block()
        // Width lives at 6 + 0x2E.
        data[6 + 0x2E] = 0
        data[6 + 0x2F] = 0
        #expect(EndoscopeDeviceInfo(response: data) == nil)
    }
}
