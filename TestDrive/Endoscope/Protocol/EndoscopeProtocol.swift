//
//  EndoscopeProtocol.swift
//  TestDrive
//

import Foundation

/// Constants describing the wire protocol spoken by the "supercamera" USB endoscope
/// (USB `2CE3:3828`, manufacturer "Geek szitman", firmware family `i4season su4p`).
///
/// The camera is an MFi accessory. iOS only exposes it through `ExternalAccessory`, using the
/// protocol string below, which must also be listed under
/// `UISupportedExternalAccessoryProtocols` in the app's Info.plist.
///
/// See `Documentation/EndoscopeProtocol.md` for the full write-up.
nonisolated enum EndoscopeProtocol {
    /// The `EAAccessory` protocol string the camera advertises.
    static let accessoryProtocolName = "com.ihighsky.dptl"

    /// Every command and command response starts with these two bytes.
    static let commandHeader: [UInt8] = [0xCC, 0xBB]

    /// Length of a command response block (the device-info response is exactly this long).
    static let responseBlockLength = 500

    /// Length of the trailer that follows each frame's pixel data.
    static let trailerLength = 511

    /// The first three bytes of every frame trailer (`DD CC 01`). The next four bytes are the
    /// little-endian pixel payload length.
    static let trailerMagic: [UInt8] = [0xDD, 0xCC, 0x01]

    /// Offset inside the trailer of the "hardware snapshot button is pressed" flag.
    static let trailerButtonOffset = 7
}
