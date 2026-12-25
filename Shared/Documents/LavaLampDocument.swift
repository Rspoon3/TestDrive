import ChronoArchiveKit
import Foundation

nonisolated enum LavaLampDocument {
    private struct Lamp {
        let glass: ChronoColor
        let wax: ChronoColor
        let core: ChronoColor
        let speed: Double
    }

    private static let sunset = Lamp(glass: "#A71A45", wax: "#FF672B", core: "#FFCF60", speed: 1)
    private static let orchid = Lamp(glass: "#512498", wax: "#FF4DA8", core: "#FFABCB", speed: 1.27)
    private static let lagoon = Lamp(glass: "#095379", wax: "#25E1C2", core: "#BCFFBC", speed: 0.81)

    static func make(deepLink: String) -> ChronoDocument {
        ChronoDocument(
            id: "lavaLamp", title: "Lava Lamp", defaultURL: deepLink,
            background: ChronoGradient(colors: ["#080715", "#170D23", "#070711"], endX: 0)
        ) {
            ChronoTimelineEntry(
                medium: { scene([(69, orchid), (169, sunset), (269, lagoon)]) },
                small: { scene([(79, sunset)]) }
            )
        }
    }

    @ChronoNodeBuilder
    private static func scene(_ lamps: [(Double, Lamp)]) -> [ChronoNode] {
        for (x, lamp) in lamps {
            RadialGlow.nodes(
                center: (x, 88), radius: 84, rgb: String(lamp.wax.light.dropFirst()), peak: 0.33
            )
            ChronoNode.roundedRect(.init(
                x: x - 46, y: 141, width: 92, height: 12, cornerRadius: 6,
                gradient: .init(colors: ["#00000000", "#000000BA", "#00000000"], endY: 0)
            ))
            shell(x: x, lamp: lamp)
        }
        for (x, lamp) in lamps {
            ChronoNode.effectGroup(
                x: x - 30, y: 21, width: 60, height: 91, clipCornerRadius: 10,
                compositingGroup: true, blurRadius: 3.5,
                alphaThreshold: .init(threshold: 0.42, color: lamp.wax)
            ) {
                ChronoNode.roundedRect(.init(x: 4, y: 77, width: 52, height: 18, cornerRadius: 9, fill: lamp.wax))
                drop(lamp, radius: 12, x: 21, from: 80, to: 19, duration: 6.8)
                drop(lamp, radius: 9, x: 41, from: 13, to: 81, duration: 5.1)
                drop(lamp, radius: 7, x: 16, from: 48, to: 83, duration: 3.7)
                drop(lamp, radius: 5, x: 44, from: 76, to: 32, duration: 4.3)
            }
            ChronoNode.effectGroup(
                x: x - 30, y: 21, width: 60, height: 91, clipCornerRadius: 10,
                opacityAnimation: .init(fromOpacity: 0.64, toOpacity: 0.95, duration: 2.9 * lamp.speed)
            ) {
                ChronoNode.roundedRect(.init(
                    x: 7, y: 65, width: 46, height: 26, cornerRadius: 10,
                    gradient: .init(colors: ["#FFFFFF00", lamp.core], endX: 0)
                ))
                drop(lamp, radius: 12, x: 21, from: 80, to: 19, duration: 6.8, highlight: true)
                drop(lamp, radius: 9, x: 41, from: 13, to: 81, duration: 5.1, highlight: true)
            }
        }
    }

    private static func drop(
        _ lamp: Lamp, radius: Double, x: Double, from: Double, to: Double, duration: Double,
        highlight: Bool = false
    ) -> ChronoNode {
        let r = radius
        let travel = duration * lamp.speed
        return ChronoNode.effectGroup(
            x: 30 - r, y: from - r, width: r * 2, height: r * 2,
            offsetAnimation: .init(
                fromX: from < to ? 0 : x - 30, toX: from < to ? x - 30 : 0,
                toY: to - from, duration: travel
            ),
            scaleAnimation: .init(fromScale: 0.86, toScale: 1.08, duration: travel * 0.41)
        ) {
            if highlight {
                ChronoNode.roundedRect(.init(
                    x: r * 0.32, y: r * 0.33, width: r * 1.36, height: r * 1.36, cornerRadius: r,
                    gradient: .init(colors: [lamp.core, "#FFFFFF00"], endX: 0)
                ))
            } else {
                ChronoNode.circle(.init(cx: r, cy: r, radius: r, fill: lamp.wax))
            }
        }
    }

    private static func shell(x: Double, lamp: Lamp) -> [ChronoNode] {
        let chrome = ChronoGradient(
            colors: ["#1A1724", "#938590", "#E7DDE0", "#665E70", "#282534", "#635C6C"], endY: 0
        )
        let glass = ChronoGradient(
            colors: ["#31192F", lamp.glass, lamp.glass, "#2C153F"], endY: 0
        )
        var nodes: [ChronoNode] = []
        for row in 10..<147 {
            let y = Double(row)
            let width: Double
            switch row {
            case ..<21: width = 23 + (y - 10) * 0.45
            case ..<100: width = 28 + (y - 21) * 0.4
            case ..<112: width = 60 - (y - 100) * 0.6
            case ..<131: width = 53 - (y - 112) * 1.2
            default: width = 30 + (y - 131) * 1.45
            }
            let isGlass = (21..<112).contains(row)
            nodes.append(.roundedRect(.init(
                x: x - width / 2, y: y, width: width, height: 1.5, cornerRadius: 0.45,
                gradient: isGlass ? glass : chrome
            )))
            if isGlass {
                nodes.append(.roundedRect(.init(
                    x: x - width / 2 + 2, y: y, width: 1.7, height: 1.1, cornerRadius: 0.3,
                    fill: "#FFFFFF69"
                )))
            }
        }
        for (y, width) in [(20.0, 28.0), (112, 53), (130, 32), (146, 54)] {
            nodes.append(.roundedRect(.init(
                x: x - width / 2, y: y, width: width, height: 1.8,
                cornerRadius: 0.9, fill: "#14101E"
            )))
        }
        return nodes
    }
}
