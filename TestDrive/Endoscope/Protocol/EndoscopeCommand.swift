//
//  EndoscopeCommand.swift
//  TestDrive
//

import Foundation

/// A command the host can send to the endoscope.
///
/// Every command is five bytes: `CC BB <id> 00 00`.
nonisolated enum EndoscopeCommand: UInt8, Sendable {
    /// Requests the 500-byte device-info block (vendor, product, firmware, resolution).
    case deviceInfo = 0x01

    /// Starts streaming YUYV frames.
    case startStream = 0x05

    /// Stops streaming frames.
    case stopStream = 0x06

    /// The bytes to write to the accessory's output stream.
    var packet: Data {
        Data(EndoscopeProtocol.commandHeader + [rawValue, 0x00, 0x00])
    }
}
