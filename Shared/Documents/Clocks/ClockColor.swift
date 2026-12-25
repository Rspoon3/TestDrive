import Foundation

/// Color math for the clock faces.
nonisolated enum ClockColor {
    /// The color a hex color becomes at a given opacity over a black background.
    ///
    /// The ring covers must be opaque to hide the colored ring beneath them, yet match the translucent track.
    /// - Parameters:
    ///   - rgb: Six hex digits without `#`, for example `"FF9F0A"`.
    ///   - alpha: The track opacity, `0...1`.
    /// - Returns: An opaque `#RRGGBB` string.
    static func overBlack(_ rgb: String, alpha: Double) -> String {
        let value = Int(rgb, radix: 16) ?? 0
        let red = Int(Double((value >> 16) & 0xFF) * alpha)
        let green = Int(Double((value >> 8) & 0xFF) * alpha)
        let blue = Int(Double(value & 0xFF) * alpha)
        return String(format: "#%02X%02X%02X", red, green, blue)
    }
}
