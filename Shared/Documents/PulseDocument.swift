import ChronoArchiveKit
import Foundation

/// Builds the "Radar Pulse" test widget: staggered expanding rings plus a rotating sweep.
///
/// Showcases `scaleAnimation` + `opacityAnimation` with staggered `delay`, a blinking "LIVE"
/// badge, and a `rotationAnimation` radar sweep.
nonisolated enum PulseDocument {
    /// Creates the compiled-ready document for the Radar Pulse widget.
    /// - Parameter deepLink: The URL opened when the widget (or its button) is tapped.
    /// - Returns: A `ChronoDocument` with medium and small layouts.
    static func make(deepLink: String) -> ChronoDocument {
        ChronoDocument(
            id: "pulse",
            title: "Radar Pulse",
            subtitle: "Staggered expanding rings + sweep",
            defaultURL: deepLink,
            background: ChronoGradient(colors: ["#04141A", "#0B3B3C"])
        ) {
            ChronoTimelineEntry(
                medium: { mediumNodes(deepLink: deepLink) },
                small: { smallNodes() }
            )
        }
    }

    // MARK: - Medium

    @ChronoNodeBuilder
    private static func mediumNodes(deepLink: String) -> [ChronoNode] {
        // Crosshair, centered on (250, 79).
        ChronoNode.roundedRect(.init(x: 190, y: 78.5, width: 120, height: 1, cornerRadius: 0.5, fill: "#FFFFFF14"))
        ChronoNode.roundedRect(.init(x: 249.5, y: 19, width: 1, height: 120, cornerRadius: 0.5, fill: "#FFFFFF14"))
        ChronoNode.circle(.init(cx: 250, cy: 79, radius: 58, stroke: "#2DD4BF40", lineWidth: 1))

        expandingRing(centerX: 250, centerY: 79, radius: 58, delay: 0)
        expandingRing(centerX: 250, centerY: 79, radius: 58, delay: 0.8)
        expandingRing(centerX: 250, centerY: 79, radius: 58, delay: 1.6)

        // Radar sweep: a thin line rotating about the center.
        ChronoNode.effectGroup(
            x: 190, y: 19, width: 120, height: 120,
            rotationAnimation: .init(fromDegrees: 0, toDegrees: 360, duration: 3, easeInOut: false, autoreverses: false)
        ) {
            ChronoNode.roundedRect(.init(
                x: 59, y: 4, width: 2, height: 56, cornerRadius: 1,
                gradient: ChronoGradient(colors: ["#5EEAD4", "#5EEAD400"], startX: 0, startY: 0, endX: 0, endY: 1)
            ))
        }

        // Center dot.
        ChronoNode.effectGroup(
            x: 240, y: 69, width: 20, height: 20,
            scaleAnimation: .init(fromScale: 0.8, toScale: 1.3, duration: 0.8)
        ) {
            ChronoNode.circle(.init(cx: 10, cy: 10, radius: 6, fill: "#5EEAD4"))
        }

        // Blinking LIVE badge.
        ChronoNode.effectGroup(
            x: 16, y: 14, width: 90, height: 22,
            opacityAnimation: .init(fromOpacity: 1, toOpacity: 0.25, duration: 0.9)
        ) {
            ChronoNode.badge(.init(
                text: "LIVE", icon: .bolt,
                x: 0, y: 0, height: 22, fontSize: 10,
                background: "#2DD4BF26", foreground: "#5EEAD4"
            ))
        }
        ChronoNode.text(.init(
            text: "Radar Pulse",
            x: 16, y: 46, fontSize: 22, weight: .bold, design: .rounded,
            color: "#F0FDFA", maxWidth: 170
        ))
        ChronoNode.text(.init(
            text: "Staggered rings with a\nrotating sweep line.",
            x: 16, y: 76, fontSize: 11, weight: .medium,
            color: "#99F6E4B3", maxWidth: 170, maxLines: 2, lineSpacing: 2.5
        ))
        ChronoNode.linkButton(.init(
            x: 16, y: 114, width: 120, height: 30, cornerRadius: 15,
            label: "Open", icon: .play, fontSize: 11.5,
            background: "#2DD4BF", foreground: "#042F2E",
            url: deepLink
        ))
    }

    // MARK: - Small

    @ChronoNodeBuilder
    private static func smallNodes() -> [ChronoNode] {
        ChronoNode.roundedRect(.init(x: 31, y: 61.5, width: 96, height: 1, cornerRadius: 0.5, fill: "#FFFFFF14"))
        ChronoNode.roundedRect(.init(x: 78.5, y: 14, width: 1, height: 96, cornerRadius: 0.5, fill: "#FFFFFF14"))
        ChronoNode.circle(.init(cx: 79, cy: 62, radius: 46, stroke: "#2DD4BF40", lineWidth: 1))

        expandingRing(centerX: 79, centerY: 62, radius: 46, delay: 0)
        expandingRing(centerX: 79, centerY: 62, radius: 46, delay: 0.8)
        expandingRing(centerX: 79, centerY: 62, radius: 46, delay: 1.6)

        ChronoNode.effectGroup(
            x: 31, y: 14, width: 96, height: 96,
            rotationAnimation: .init(fromDegrees: 0, toDegrees: 360, duration: 3, easeInOut: false, autoreverses: false)
        ) {
            ChronoNode.roundedRect(.init(
                x: 47, y: 3, width: 2, height: 45, cornerRadius: 1,
                gradient: ChronoGradient(colors: ["#5EEAD4", "#5EEAD400"], startX: 0, startY: 0, endX: 0, endY: 1)
            ))
        }
        ChronoNode.effectGroup(
            x: 71, y: 54, width: 16, height: 16,
            scaleAnimation: .init(fromScale: 0.8, toScale: 1.3, duration: 0.8)
        ) {
            ChronoNode.circle(.init(cx: 8, cy: 8, radius: 5, fill: "#5EEAD4"))
        }

        ChronoNode.text(.init(
            text: "Radar Pulse",
            x: 14, y: 120, fontSize: 16, weight: .bold, design: .rounded,
            color: "#F0FDFA", maxWidth: 130
        ))
        ChronoNode.text(.init(
            text: "3 rings + sweep",
            x: 14, y: 140, fontSize: 10.5, weight: .medium,
            color: "#99F6E4B3", maxWidth: 130
        ))
    }

    // MARK: - Helpers

    /// A ring that grows from the center while fading out, looping forever.
    private static func expandingRing(centerX: Double, centerY: Double, radius: Double, delay: Double) -> ChronoNode {
        let size = radius * 2
        return ChronoNode.effectGroup(
            x: centerX - radius, y: centerY - radius, width: size, height: size,
            scaleAnimation: .init(
                fromScale: 0.1, toScale: 1, duration: 2.4,
                easeInOut: false, autoreverses: false, delay: delay
            ),
            opacityAnimation: .init(
                fromOpacity: 0.85, toOpacity: 0, duration: 2.4,
                easeInOut: false, autoreverses: false, delay: delay
            )
        ) {
            ChronoNode.circle(.init(cx: radius, cy: radius, radius: radius - 1, stroke: "#2DD4BF", lineWidth: 2))
        }
    }
}
