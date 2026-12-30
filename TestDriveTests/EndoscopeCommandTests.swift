//
//  EndoscopeCommandTests.swift
//  TestDriveTests
//

import Foundation
import Testing
@testable import TestDrive

struct EndoscopeCommandTests {
    @Test func packetsAreFiveBytesWithCommandHeader() {
        #expect(EndoscopeCommand.deviceInfo.packet == Data([0xCC, 0xBB, 0x01, 0x00, 0x00]))
        #expect(EndoscopeCommand.startStream.packet == Data([0xCC, 0xBB, 0x05, 0x00, 0x00]))
        #expect(EndoscopeCommand.stopStream.packet == Data([0xCC, 0xBB, 0x06, 0x00, 0x00]))
    }

    @Test func accessoryProtocolMatchesInfoPlist() {
        let protocols = Bundle.main.object(forInfoDictionaryKey: "UISupportedExternalAccessoryProtocols") as? [String]
        #expect(protocols?.contains(EndoscopeProtocol.accessoryProtocolName) == true)
    }
}
