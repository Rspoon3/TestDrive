import ChronoArchiveKit
import Foundation

/// A soft radial glow built from stacked translucent circles.
///
/// Unlike a blurred shape this needs no filter, so it looks the same in the widget and in the in-app preview,
/// and it lives in the constant layer that every timeline entry shares.
nonisolated enum RadialGlow {
    /// Concentric circles whose alpha accumulates toward the center.
    /// - Parameters:
    ///   - center: Center of the glow on the canvas.
    ///   - radius: Radius where the glow fades to nothing.
    ///   - rgb: Six hex digits without `#`, for example `"8CFFA6"`.
    ///   - peak: Approximate opacity at the center, `0...1`.
    ///   - steps: How many circles to stack. More steps give a smoother falloff.
    static func nodes(
        center: (x: Double, y: Double),
        radius: Double,
        rgb: String,
        peak: Double,
        steps: Int = 14
    ) -> [ChronoNode] {
        let alpha = min(255, max(1, Int(peak * 255 / Double(steps) * 1.25)))
        let hex = "#\(rgb)\(String(format: "%02X", alpha))"
        return (0..<steps).map { step in
            .circle(.init(
                cx: center.x, cy: center.y,
                radius: radius * (1 - Double(step) / Double(steps)),
                fill: ChronoColor.solid(hex)
            ))
        }
    }
}
