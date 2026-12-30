//
//  EndoscopeDeviceInfo.swift
//  TestDrive
//

import Foundation

/// Identity and stream geometry reported by the camera in response to
/// ``EndoscopeCommand/deviceInfo``.
///
/// Response layout (offsets are into the bytes *after* the 6-byte `CC BB 01 xx xx xx` prefix):
///
/// | Offset | Size | Field |
/// |--------|------|-------|
/// | `0x00` | 1    | config version |
/// | `0x01` | 16   | vendor, NUL-terminated |
/// | `0x11` | 16   | product, NUL-terminated |
/// | `0x21` | 16   | firmware version, NUL-terminated |
/// | `0x29` | 1    | pixel format code |
/// | `0x2A` | 4    | max payload (LE) |
/// | `0x2E` | 2    | width (LE) |
/// | `0x30` | 2    | height (LE) |
nonisolated struct EndoscopeDeviceInfo: Equatable, Sendable {
    /// Vendor string, e.g. `i4season`.
    let vendor: String

    /// Product string, e.g. `su4p-002`.
    let product: String

    /// Firmware version string, e.g. `5.0.13`.
    let firmware: String

    /// Raw pixel-format code. The camera reports `2` for YUYV 4:2:2.
    let pixelFormatCode: UInt8

    /// Frame width in pixels.
    let width: Int

    /// Frame height in pixels.
    let height: Int

    /// Number of bytes of pixel data in one YUYV frame (`width * height * 2`).
    var frameByteCount: Int {
        width * height * 2
    }

    // MARK: - Initializer

    /// Creates device info directly. Mostly useful for tests and previews.
    init(
        vendor: String,
        product: String,
        firmware: String,
        pixelFormatCode: UInt8 = 2,
        width: Int,
        height: Int
    ) {
        self.vendor = vendor
        self.product = product
        self.firmware = firmware
        self.pixelFormatCode = pixelFormatCode
        self.width = width
        self.height = height
    }

    /// Parses a device-info response block.
    /// - Parameter response: At least ``EndoscopeProtocol/responseBlockLength`` bytes starting at `CC BB 01`.
    /// - Returns: `nil` if the data is too short, has the wrong header, or reports a zero-sized frame.
    init?(response: Data) {
        let bytes = [UInt8](response)
        let prefixLength = 6
        let minimumPayload = 0x32

        guard
            bytes.count >= prefixLength + minimumPayload,
            Array(bytes[0..<2]) == EndoscopeProtocol.commandHeader,
            bytes[2] == EndoscopeCommand.deviceInfo.rawValue
        else {
            return nil
        }

        let payload = Array(bytes[prefixLength...])
        let width = Int(payload[0x2E]) | Int(payload[0x2F]) << 8
        let height = Int(payload[0x30]) | Int(payload[0x31]) << 8

        guard width > 0, height > 0 else { return nil }

        self.vendor = Self.string(in: payload, at: 0x01)
        self.product = Self.string(in: payload, at: 0x11)
        self.firmware = Self.string(in: payload, at: 0x21)
        self.pixelFormatCode = payload[0x29]
        self.width = width
        self.height = height
    }

    // MARK: - Private Helpers

    /// Reads a NUL-terminated string of at most 16 bytes.
    private static func string(in payload: [UInt8], at offset: Int) -> String {
        let field = payload[offset..<min(offset + 16, payload.count)]
        let text = field.prefix { $0 != 0 }
        return String(decoding: text, as: UTF8.self)
    }
}
