import ChronoArchiveKit
import CoreGraphics
import Foundation

/// Motion in the coordinate system of the glass, shared by the gallery and widget host.
nonisolated struct HourglassSand {
    struct Motion {
        var x: CGFloat = 0
        var y: CGFloat
        var duration: Double
        var delay: Double = 0
        var curve: ChronoAnimationCurve = .linear
    }

    indirect enum Node {
        case image(String, CGRect)
        case grain(ChronoRGBA, CGRect)
        case move(Motion, [Node])
        case clip(Node, [Node])
    }

    let viewport: CGRect
    let nodes: [Node]

    init(tile: CGRect, particles: Bool) {
        let sx = tile.width / 1831
        let sy = tile.height / 859
        let bounds = CGRect(x: 0, y: 0, width: 360 * sx, height: 859 * sy)
        viewport = bounds.offsetBy(dx: tile.minX + (734 - 0.19 * 1831) * sx, dy: tile.minY)

        let period = AmbientScene.hourglass.duration
        let drain = Motion(y: 268 * sy, duration: period,
                           curve: .cubicBezier(c1x: 0.46, c1y: 0.28, c2x: 0.98, c2y: 0.54))
        let rise = Motion(y: -209 * sy, duration: period,
                          curve: .cubicBezier(c1x: 0.001, c1y: 0.45, c2x: 0.23, c2y: 0.53))
        let upper = Node.clip(.grain(.white, CGRect(x: 0, y: 0, width: bounds.width, height: 410 * sy)), [
            .move(drain, [.image("TopSand", CGRect(x: 0, y: 124 * sy, width: bounds.width, height: 360 * sy))])
        ])
        var stream: [Node] = []
        var pile: [Node] = []
        if particles {
            var seed: UInt32 = 7
            func random() -> Double {
                seed = seed &* 1664525 &+ 1013904223
                return Double(seed) / Double(UInt32.max)
            }
            func grain(y: Double, length: Double) -> Node {
                let width = 3.2 + random() * 3
                let tint = random()
                let color = ChronoRGBA(r: 1, g: 0.55 + tint * 0.4, b: 0.17 + tint * 0.55, a: 0.72 + 0.28 * tint)
                let x = 180 - width / 2 + (random() - 0.5) * 3
                return .grain(color, CGRect(x: x * sx, y: y * sy, width: width * sx, height: length * sy))
            }
            // Free fall with a small initial velocity. The opaque pile hides each trajectory after impact.
            for i in 0..<48 {
                let fall = Motion(
                    x: (random() - 0.5) * 27 * sx, y: 350 * sy,
                    duration: 0.39 + 0.09 * random(), delay: Double(i) * 0.008,
                    curve: .cubicBezier(c1x: 1.0/3, c1y: 0.06, c2x: 2.0/3, c2y: 0.393)
                )
                stream.append(.move(fall, [grain(y: 404, length: 4 + random() * 5)]))
            }
            // Translate the landing point with the apex. Secondary grains bounce and roll down either face.
            for i in 0..<20 {
                let distance = 14 + random() * 82
                let lift = 12 + random() * 35
                let time = 0.25 + distance * 0.003
                let drift = Motion(x: (i.isMultiple(of: 2) ? -distance : distance) * sx,
                                   y: -lift * sy, duration: time, delay: Double(i) * 0.019)
                let gravity = Motion(y: (lift + distance * 0.55 + 6) * sy, duration: time, delay: drift.delay,
                                     curve: .cubicBezier(c1x: 1.0/3, c1y: 0, c2x: 2.0/3, c2y: 1.0/3))
                pile.append(.move(drift, [.move(gravity, [grain(y: 743, length: 4)])]))
            }
        }
        pile.append(.image("PileSand", CGRect(x: 0, y: 746 * sy, width: bounds.width, height: 360 * sy)))
        nodes = [
            .clip(.image("GlassMask", bounds), [upper] + stream + [.move(rise, pile)]),
            .image("GlassShine", bounds)
        ]
    }
}
