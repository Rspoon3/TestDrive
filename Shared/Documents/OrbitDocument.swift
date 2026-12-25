import ChronoArchiveKit
import Foundation

/// Builds the "Orbit" test widget: a pulsing sun with planets circling it.
///
/// Showcases continuous `rotationAnimation` loops at different speeds (one counter-rotating),
/// a breathing `scaleAnimation` + `opacityAnimation` halo, and twinkling stars.
nonisolated enum OrbitDocument {
    /// Creates the compiled-ready document for the Orbit widget.
    /// - Parameter deepLink: The URL opened when the widget (or its button) is tapped.
    /// - Returns: A `ChronoDocument` with medium and small layouts.
    static func make(deepLink: String) -> ChronoDocument {
        ChronoDocument(
            id: "orbit",
            title: "Orbit",
            subtitle: "Rotation loops at three speeds",
            defaultURL: deepLink,
            background: ChronoGradient(colors: ["#020617", "#1E1B4B"])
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
        twinklingStar(x: 168, y: 22, size: 3, duration: 1.3)
        twinklingStar(x: 322, y: 20, size: 2.5, duration: 1.9)
        twinklingStar(x: 186, y: 138, size: 2.5, duration: 2.4)
        twinklingStar(x: 318, y: 140, size: 3, duration: 1.6)

        // Static orbit guides, centered on the sun at (250, 79).
        ChronoNode.circle(.init(cx: 250, cy: 79, radius: 56, stroke: "#FFFFFF1F", lineWidth: 1))
        ChronoNode.circle(.init(cx: 250, cy: 79, radius: 38, stroke: "#FFFFFF1F", lineWidth: 1))

        // Breathing halo.
        ChronoNode.effectGroup(
            x: 216, y: 45, width: 68, height: 68,
            scaleAnimation: .init(fromScale: 0.88, toScale: 1.18, duration: 1.8),
            opacityAnimation: .init(fromOpacity: 0.3, toOpacity: 0.85, duration: 1.8)
        ) {
            ChronoNode.circle(.init(cx: 34, cy: 34, radius: 28, fill: "#F59E0B55"))
        }

        // Sun.
        ChronoNode.circle(.init(cx: 250, cy: 79, radius: 16, fill: "#FBBF24", stroke: "#FDE68A", lineWidth: 1.5))

        // Outer planet: 9s clockwise.
        ChronoNode.effectGroup(
            x: 190, y: 19, width: 120, height: 120,
            rotationAnimation: .init(fromDegrees: 0, toDegrees: 360, duration: 9, easeInOut: false, autoreverses: false)
        ) {
            ChronoNode.circle(.init(cx: 60, cy: 5, radius: 6, fill: "#38BDF8", stroke: "#BAE6FD", lineWidth: 1))
        }

        // Outer moon: 14s counter-clockwise.
        ChronoNode.effectGroup(
            x: 190, y: 19, width: 120, height: 120,
            rotationAnimation: .init(fromDegrees: 360, toDegrees: 0, duration: 14, easeInOut: false, autoreverses: false)
        ) {
            ChronoNode.circle(.init(cx: 115, cy: 60, radius: 3.5, fill: "#A78BFA"))
        }

        // Inner planet: 5s clockwise.
        ChronoNode.effectGroup(
            x: 208, y: 37, width: 84, height: 84,
            rotationAnimation: .init(fromDegrees: 0, toDegrees: 360, duration: 5, easeInOut: false, autoreverses: false)
        ) {
            ChronoNode.circle(.init(cx: 42, cy: 4, radius: 4.5, fill: "#F472B6", stroke: "#FBCFE8", lineWidth: 1))
        }

        ChronoNode.badge(.init(
            text: "ORBIT", icon: .star,
            x: 16, y: 14, height: 22, fontSize: 10,
            background: "#FBBF2426", foreground: "#FCD34D"
        ))
        ChronoNode.text(.init(
            text: "Orbit",
            x: 16, y: 46, fontSize: 24, weight: .bold, design: .rounded,
            color: "#F8FAFC", maxWidth: 150
        ))
        ChronoNode.text(.init(
            text: "3 planets, 3 speeds.\nZero timeline reloads.",
            x: 16, y: 78, fontSize: 11, weight: .medium,
            color: "#94A3B8", maxWidth: 150, maxLines: 2, lineSpacing: 2.5
        ))
        ChronoNode.linkButton(.init(
            x: 16, y: 114, width: 120, height: 30, cornerRadius: 15,
            label: "Open", icon: .play, fontSize: 11.5,
            background: "#FBBF24", foreground: "#1C1917",
            url: deepLink
        ))
    }

    // MARK: - Small

    @ChronoNodeBuilder
    private static func smallNodes() -> [ChronoNode] {
        twinklingStar(x: 18, y: 18, size: 2.5, duration: 1.4)
        twinklingStar(x: 140, y: 24, size: 3, duration: 2.1)
        twinklingStar(x: 136, y: 106, size: 2.5, duration: 1.7)

        // Static orbit guides, centered on the sun at (79, 62).
        ChronoNode.circle(.init(cx: 79, cy: 62, radius: 48, stroke: "#FFFFFF1F", lineWidth: 1))
        ChronoNode.circle(.init(cx: 79, cy: 62, radius: 31, stroke: "#FFFFFF1F", lineWidth: 1))

        ChronoNode.effectGroup(
            x: 51, y: 34, width: 56, height: 56,
            scaleAnimation: .init(fromScale: 0.88, toScale: 1.18, duration: 1.8),
            opacityAnimation: .init(fromOpacity: 0.3, toOpacity: 0.85, duration: 1.8)
        ) {
            ChronoNode.circle(.init(cx: 28, cy: 28, radius: 23, fill: "#F59E0B55"))
        }
        ChronoNode.circle(.init(cx: 79, cy: 62, radius: 13, fill: "#FBBF24", stroke: "#FDE68A", lineWidth: 1.2))

        ChronoNode.effectGroup(
            x: 31, y: 14, width: 96, height: 96,
            rotationAnimation: .init(fromDegrees: 0, toDegrees: 360, duration: 9, easeInOut: false, autoreverses: false)
        ) {
            ChronoNode.circle(.init(cx: 48, cy: 4, radius: 5, fill: "#38BDF8", stroke: "#BAE6FD", lineWidth: 1))
        }
        ChronoNode.effectGroup(
            x: 48, y: 31, width: 62, height: 62,
            rotationAnimation: .init(fromDegrees: 0, toDegrees: 360, duration: 5, easeInOut: false, autoreverses: false)
        ) {
            ChronoNode.circle(.init(cx: 31, cy: 3.5, radius: 3.8, fill: "#F472B6", stroke: "#FBCFE8", lineWidth: 1))
        }

        ChronoNode.text(.init(
            text: "Orbit",
            x: 14, y: 120, fontSize: 17, weight: .bold, design: .rounded,
            color: "#F8FAFC", maxWidth: 130
        ))
        ChronoNode.text(.init(
            text: "3 rotation loops",
            x: 14, y: 140, fontSize: 10.5, weight: .medium,
            color: "#94A3B8", maxWidth: 130
        ))
    }

    // MARK: - Helpers

    /// A tiny star that fades in and out forever.
    private static func twinklingStar(x: Double, y: Double, size: Double, duration: Double) -> ChronoNode {
        ChronoNode.effectGroup(
            x: x, y: y, width: size * 2, height: size * 2,
            opacityAnimation: .init(fromOpacity: 0.15, toOpacity: 1, duration: duration)
        ) {
            ChronoNode.circle(.init(cx: size, cy: size, radius: size, fill: "#FFFFFF"))
        }
    }
}
