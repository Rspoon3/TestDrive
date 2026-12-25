import ChronoArchiveKit
import Foundation

/// Builds the "Liquid Blobs" test widget: droplets that fuse and split in real time.
///
/// Showcases `compositingGroup` + `blurRadius` + `alphaThreshold`, which blurs moving white
/// circles and snaps the contour to a solid color so they merge like liquid metal.
nonisolated enum LiquidDocument {
    /// Creates the compiled-ready document for the Liquid Blobs widget.
    /// - Parameter deepLink: The URL opened when the widget (or its button) is tapped.
    /// - Returns: A `ChronoDocument` with medium and small layouts.
    static func make(deepLink: String) -> ChronoDocument {
        ChronoDocument(
            id: "liquid",
            title: "Liquid Blobs",
            subtitle: "Blur + alpha threshold metaballs",
            defaultURL: deepLink,
            background: ChronoGradient(colors: ["#0B0614", "#2A0F3D"])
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
        ChronoNode.badge(.init(
            text: "LIQUID", icon: .sparkles,
            x: 16, y: 14, height: 22, fontSize: 10,
            background: "#F472B62E", foreground: "#F9A8D4"
        ))
        ChronoNode.text(.init(
            text: "Liquid Blobs",
            x: 16, y: 46, fontSize: 22, weight: .bold, design: .rounded,
            color: "#FDF2F8", maxWidth: 170
        ))
        ChronoNode.text(.init(
            text: "Blurred circles snap into\nmerging droplets.",
            x: 16, y: 76, fontSize: 11, weight: .medium,
            color: "#F9A8D4B3", maxWidth: 170, maxLines: 2, lineSpacing: 2.5
        ))
        ChronoNode.linkButton(.init(
            x: 16, y: 114, width: 120, height: 30, cornerRadius: 15,
            label: "Open", icon: .play, fontSize: 11.5,
            background: "#EC4899", foreground: "#FDF2F8",
            url: deepLink
        ))

        // Card behind the blobs.
        ChronoNode.roundedRect(.init(
            x: 196, y: 16, width: 126, height: 126, cornerRadius: 24,
            fill: "#1A0B2B", stroke: "#3B1B57", lineWidth: 1.2
        ))
        ChronoNode.effectGroup(
            x: 196, y: 16, width: 126, height: 126,
            clipCornerRadius: 24,
            compositingGroup: true,
            blurRadius: 10.5,
            alphaThreshold: .init(threshold: 0.43, color: "#F472B6")
        ) {
            ChronoNode.effectGroup(
                x: 35, y: 35, width: 56, height: 56,
                scaleAnimation: .init(fromScale: 0.88, toScale: 1.12, duration: 2.0)
            ) {
                ChronoNode.circle(.init(cx: 28, cy: 28, radius: 22, fill: "#FFFFFF"))
            }
            ChronoNode.effectGroup(
                x: 41, y: 41, width: 44, height: 44,
                offsetAnimation: .init(fromX: -42, fromY: -8, toX: 42, toY: 8, duration: 2.2)
            ) {
                ChronoNode.circle(.init(cx: 22, cy: 22, radius: 15.5, fill: "#FFFFFF"))
            }
            ChronoNode.effectGroup(
                x: 43, y: 43, width: 40, height: 40,
                offsetAnimation: .init(fromX: 12, fromY: -38, toX: -12, toY: 38, duration: 2.9)
            ) {
                ChronoNode.circle(.init(cx: 20, cy: 20, radius: 14, fill: "#FFFFFF"))
            }
            ChronoNode.effectGroup(
                x: 45, y: 45, width: 36, height: 36,
                offsetAnimation: .init(fromX: 38, fromY: 30, toX: -38, toY: -30, duration: 3.5)
            ) {
                ChronoNode.circle(.init(cx: 18, cy: 18, radius: 11, fill: "#FFFFFF"))
            }
        }
    }

    // MARK: - Small

    @ChronoNodeBuilder
    private static func smallNodes() -> [ChronoNode] {
        ChronoNode.roundedRect(.init(
            x: 10, y: 10, width: 138, height: 96, cornerRadius: 18,
            fill: "#1A0B2B", stroke: "#3B1B57", lineWidth: 1.2
        ))
        ChronoNode.effectGroup(
            x: 10, y: 10, width: 138, height: 96,
            clipCornerRadius: 18,
            compositingGroup: true,
            blurRadius: 9,
            alphaThreshold: .init(threshold: 0.44, color: "#F472B6")
        ) {
            ChronoNode.effectGroup(
                x: 45, y: 24, width: 48, height: 48,
                scaleAnimation: .init(fromScale: 0.9, toScale: 1.1, duration: 1.9)
            ) {
                ChronoNode.circle(.init(cx: 24, cy: 24, radius: 17.5, fill: "#FFFFFF"))
            }
            ChronoNode.effectGroup(
                x: 49, y: 28, width: 40, height: 40,
                offsetAnimation: .init(fromX: -41, fromY: -5, toX: 41, toY: 5, duration: 2.1)
            ) {
                ChronoNode.circle(.init(cx: 20, cy: 20, radius: 14, fill: "#FFFFFF"))
            }
            ChronoNode.effectGroup(
                x: 51, y: 30, width: 36, height: 36,
                offsetAnimation: .init(fromX: 10, fromY: -28, toX: -10, toY: 28, duration: 2.7)
            ) {
                ChronoNode.circle(.init(cx: 18, cy: 18, radius: 12, fill: "#FFFFFF"))
            }
        }
        ChronoNode.text(.init(
            text: "Liquid Blobs",
            x: 14, y: 114, fontSize: 16, weight: .bold, design: .rounded,
            color: "#FDF2F8", maxWidth: 130
        ))
        ChronoNode.text(.init(
            text: "Metaball fusion",
            x: 14, y: 135, fontSize: 10.5, weight: .medium,
            color: "#F9A8D4B3", maxWidth: 130
        ))
    }
}
