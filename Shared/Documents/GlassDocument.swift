import ChronoArchiveKit
import Foundation

/// Builds the "Glass Float" test widget: frosted glass over drifting orbs, with a tilting 3D card.
///
/// Showcases live `backdropGlass` (a real `CABackdropLayer`), `offsetAnimation` drift, and a
/// `rotation3D` perspective transform. Z-order matters: orbs first, glass next, text last.
nonisolated enum GlassDocument {
    /// Creates the compiled-ready document for the Glass Float widget.
    /// - Parameter deepLink: The URL opened when the widget (or its button) is tapped.
    /// - Returns: A `ChronoDocument` with medium and small layouts.
    static func make(deepLink: String) -> ChronoDocument {
        ChronoDocument(
            id: "glass",
            title: "Glass Float",
            subtitle: "Live backdrop blur + 3D tilt",
            defaultURL: deepLink,
            background: ChronoGradient(colors: ["#0B1020", "#1E1B4B"])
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
        // 1. Drifting orbs (behind the glass so the backdrop layer refracts them).
        orb(x: 20, y: 20, size: 90, color: "#6366F1", toX: 120, toY: 30, duration: 5)
        orb(x: 200, y: 50, size: 80, color: "#EC4899", toX: -110, toY: 25, duration: 6.5)
        orb(x: 120, y: 70, size: 70, color: "#F59E0B", fromX: -80, fromY: 10, toX: 60, toY: -20, duration: 4.2)

        // 2. Frosted glass panel.
        ChronoNode.backdropGlass(.init(
            x: 14, y: 14, width: 200, height: 130,
            cornerRadius: 22, blurRadius: 16, saturation: 1.65,
            tint: "#FFFFFF1F", borderColor: "#FFFFFF4D"
        ))

        // 3. Crisp content on top of the glass.
        ChronoNode.badge(.init(
            text: "GLASS", icon: .sparkles,
            x: 30, y: 28, height: 22, fontSize: 10,
            background: "#FFFFFF26", foreground: "#FFFFFF"
        ))
        ChronoNode.text(.init(
            text: "Glass Float",
            x: 30, y: 58, fontSize: 22, weight: .bold, design: .rounded,
            color: "#FFFFFF", maxWidth: 170
        ))
        ChronoNode.text(.init(
            text: "Live backdrop blur over\nmoving orbs.",
            x: 30, y: 86, fontSize: 11, weight: .medium,
            color: "#FFFFFFCC", maxWidth: 170, maxLines: 2, lineSpacing: 2.5
        ))
        ChronoNode.linkButton(.init(
            x: 30, y: 112, width: 110, height: 28, cornerRadius: 14,
            label: "Open", icon: .play, fontSize: 11,
            background: "#FFFFFF", foreground: "#1E1B4B",
            url: deepLink
        ))

        // 4. Tilting 3D card floating beside the glass.
        ChronoNode.effectGroup(
            x: 226, y: 24, width: 98, height: 110,
            rotation3D: .init(angleDegrees: -18, axisX: 0.22, axisY: 1, axisZ: 0.04, perspective: 0.85),
            offsetAnimation: .init(fromX: 0, fromY: -5, toX: 0, toY: 6, duration: 2.4)
        ) {
            ChronoNode.roundedRect(.init(
                x: 4, y: 6, width: 90, height: 98, cornerRadius: 18,
                gradient: ChronoGradient(colors: ["#6366F1", "#EC4899", "#F59E0B"])
            ))
            ChronoNode.text(.init(
                text: "3D", x: 18, y: 22, fontSize: 30, weight: .heavy, design: .rounded,
                color: "#FFFFFF", maxWidth: 60
            ))
            ChronoNode.text(.init(
                text: "rotation3D\nm34 tilt", x: 18, y: 66, fontSize: 10, weight: .semibold,
                color: "#FFFFFFE6", maxWidth: 70, maxLines: 2, lineSpacing: 2
            ))
        }
    }

    // MARK: - Small

    @ChronoNodeBuilder
    private static func smallNodes() -> [ChronoNode] {
        orb(x: 12, y: 8, size: 70, color: "#6366F1", toX: 60, toY: 20, duration: 4)
        orb(x: 84, y: 14, size: 60, color: "#EC4899", fromX: 0, fromY: 10, toX: -56, toY: 40, duration: 5)
        orb(x: 40, y: 56, size: 50, color: "#F59E0B", fromX: -20, fromY: 0, toX: 44, toY: -28, duration: 3.6)

        ChronoNode.backdropGlass(.init(
            x: 12, y: 44, width: 134, height: 102,
            cornerRadius: 20, blurRadius: 16, saturation: 1.65,
            tint: "#FFFFFF1F", borderColor: "#FFFFFF4D"
        ))
        ChronoNode.text(.init(
            text: "Glass Float",
            x: 24, y: 62, fontSize: 17, weight: .bold, design: .rounded,
            color: "#FFFFFF", maxWidth: 112
        ))
        ChronoNode.text(.init(
            text: "Backdrop blur,\nlive.",
            x: 24, y: 88, fontSize: 10.5, weight: .medium,
            color: "#FFFFFFCC", maxWidth: 112, maxLines: 2, lineSpacing: 2
        ))
    }

    // MARK: - Helpers

    /// A solid circle that drifts back and forth forever.
    private static func orb(
        x: Double,
        y: Double,
        size: Double,
        color: ChronoColor,
        fromX: Double = 0,
        fromY: Double = 0,
        toX: Double,
        toY: Double,
        duration: Double
    ) -> ChronoNode {
        let radius = size / 2
        return ChronoNode.effectGroup(
            x: x, y: y, width: size, height: size,
            offsetAnimation: .init(fromX: fromX, fromY: fromY, toX: toX, toY: toY, duration: duration)
        ) {
            ChronoNode.circle(.init(cx: radius, cy: radius, radius: radius - 2, fill: color))
        }
    }
}
