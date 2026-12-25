import ChronoArchiveKit
import Foundation

nonisolated enum LivingWeatherDocument {
    static func make(deepLink: String) -> ChronoDocument {
        ChronoDocument(
            id: "livingWeather", title: "Living Weather", defaultURL: deepLink,
            background: .init(colors: ["#101B35", "#354D74", "#9AB6CD", "#E5CBD2"], endX: 0)
        ) {
            ChronoTimelineEntry(medium: { scene(width: 338) }, small: { scene(width: 158) })
        }
    }

    @ChronoNodeBuilder
    private static func scene(width: Double) -> [ChronoNode] {
        let moon = width * 0.64
        RadialGlow.nodes(center: (moon, 45), radius: 67, rgb: "BDEBFF", peak: 0.5)
        ChronoNode.circle(.init(cx: moon, cy: 45, radius: 16, fill: "#FFF6DD"))
        for i in 0..<Int(width / 7) {
            ChronoNode.circle(.init(
                cx: Double(i * 73 % Int(width)), cy: Double(i * 31 % 66),
                radius: i.isMultiple(of: 4) ? 0.9 : 0.5, fill: "#FFFFFFB0"
            ))
        }
        cloud(x: width * 0.16, y: 34, travel: 34, duration: 13)
        cloud(x: width * 0.72, y: 62, travel: -44, duration: 18)
        landscape(width: width, moon: moon)
        for snow in [false, true] {
            ChronoNode.effectGroup(
                x: 0, y: 0, width: width, height: 158, compositingGroup: true,
                opacityAnimation: .init(fromOpacity: snow ? 0 : 1, toOpacity: snow ? 1 : 0, duration: 14)
            ) {
                ChronoNode.roundedRect(.init(
                    x: 0, y: 0, width: width, height: 158, cornerRadius: 0,
                    gradient: .init(
                        colors: snow ? ["#91C9FF0D", "#B8E1FF38"] : ["#0C172DB0", "#182C455C"], endX: 0
                    )
                ))
                precipitation(width: width, snow: snow)
            }
        }
    }

    private static func cloud(x: Double, y: Double, travel: Double, duration: Double) -> ChronoNode {
        ChronoNode.effectGroup(
            x: x - 65, y: y - 24, width: 130, height: 48, blurRadius: 4,
            offsetAnimation: .init(fromX: -travel, toX: travel, duration: duration)
        ) {
            for (i, height) in [5.0, 11, 18, 13, 9, 5].enumerated() {
                ChronoNode.roundedRect(.init(
                    x: 7 + Double(i) * 16, y: 31 - height, width: 36, height: height + 5,
                    cornerRadius: 12, gradient: .init(colors: ["#90A4C6A0", "#475D80C0"], endX: 0)
                ))
            }
        }
    }

    @ChronoNodeBuilder
    private static func landscape(width: Double, moon: Double) -> [ChronoNode] {
        for (index, color) in [ChronoColor.solid("#52678A"), "#304669", "#172F4C"].enumerated() {
            for column in stride(from: 0, through: Int(width), by: 2) {
                let x = Double(column)
                let phase = x * 0.041 + Double(index) * 2
                let y = 80 + Double(index) * 10 + 8 * sin(phase) + 3 * sin(phase * 2.6)
                ChronoNode.roundedRect(.init(
                    x: x, y: y, width: 2.5, height: 118 - y, cornerRadius: 0.8, fill: color
                ))
            }
        }
        ChronoNode.roundedRect(.init(
            x: 0, y: 115, width: width, height: 43, cornerRadius: 0,
            gradient: .init(colors: ["#819EB8", "#344C70", "#0C1D3A"], endX: 0)
        ))
        ChronoNode.effectGroup(
            x: moon - 37, y: 116, width: 74, height: 42,
            opacityAnimation: .init(fromOpacity: 0.35, toOpacity: 0.9, duration: 2.8)
        ) {
            for i in 0..<15 {
                let length = Double(5 + i * 17 % 28)
                ChronoNode.roundedRect(.init(
                    x: 29 + Double(i * 13 % 18) - length / 2, y: Double(i) * 2.9,
                    width: length, height: 1, cornerRadius: 0.5, fill: "#FFF0CAAA"
                ))
            }
        }
        for i in 0..<13 {
            let x = i.isMultiple(of: 2) ? Double(i * 5) : width - Double(i * 3)
            let height = Double(81 - 4 * i + i * 17 % 19)
            for branch in 0..<9 {
                let size = height * (0.055 + Double(branch) * 0.033)
                ChronoNode.roundedRect(.init(
                    x: x - size / 2, y: 158 - height + Double(branch) * height * 0.105,
                    width: size, height: height * 0.18, cornerRadius: size * 0.32, fill: "#09182A"
                ))
            }
        }
    }

    private static func precipitation(width: Double, snow: Bool) -> [ChronoNode] {
        let weights = [0.32, 0.28, 0.21, 0.13, 0.06]
        let speeds = snow ? [24.0, 38, 56, 78, 105] : [380.0, 470, 590, 720, 860]
        let sizes = snow ? [1.8, 2.6, 3.8, 5.5, 8] : [17.0, 21, 26, 32, 39]
        let colors: [ChronoColor] = snow
            ? ["#FFFFFF68", "#FFFFFF88", "#FFFFFFA8", "#FFFFFFC0", "#FFFFFFDE"]
            : ["#D1E8FF29", "#D1E8FF3C", "#D1E8FF50", "#D1E8FF63", "#D1E8FF75"]
        var state: UInt32 = snow ? 0xA341316C : 0xC6124A91
        func random() -> Double {
            state ^= state << 13
            state ^= state >> 17
            state ^= state << 5
            return Double(state >> 8) / Double(1 << 24)
        }
        return weights.indices.map { band in
            let wind = snow ? 23 - Double(band) * 3 : 0
            let count = Int(width * weights[band] * (snow ? 0.56 : 0.8))
            var particles: [ChronoNode] = []
            for _ in 0..<count {
                let x = random() * (width + wind)
                let y = random() * 180
                let size = sizes[band] * (0.85 + random() * 0.3) * 0.5
                for copy in 0...1 {
                    let px = x + Double(copy) * wind
                    let py = y + Double(copy) * 180
                    if snow {
                        particles.append(.circle(.init(cx: px, cy: py, radius: size / 2, fill: colors[band])))
                    } else {
                        particles.append(.roundedRect(.init(
                            x: px, y: py, width: 0.7 + Double(band) * 0.13, height: size,
                            cornerRadius: 0.5, fill: colors[band]
                        )))
                    }
                }
            }
            return ChronoNode.effectGroup(
                x: 0, y: -11, width: width + wind * 2, height: 380,
                offsetAnimation: .init(
                    fromX: -wind, fromY: -180, duration: 180 / speeds[band],
                    easeInOut: false, autoreverses: false
                )
            ) { particles }
        }
    }
}
