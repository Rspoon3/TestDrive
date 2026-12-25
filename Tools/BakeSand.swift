import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

@main
struct BakeSand {
    static let contour: [(y: Double, radius: Double)] = [
        (108,147), (129,154), (158,163), (182,163), (210,157), (242,143),
        (274,122), (301,98), (343,49), (375,16), (394,5), (410,2.7),
        (426,5), (450,22), (480,57), (510,93), (539,120), (570,142),
        (606,157), (643,166), (670,168), (706,164), (742,151), (755,143)
    ]

    static func main() throws {
        try bake("GlassMask", height: 859) { x, y in
            let r = radius(y)
            let edge = min(r - abs(x), y - 110, 750 - 0.0003*x*x - y)
            return SIMD4(1, 1, 1, clamp(edge + 0.5))
        }
        try bake("GlassShine", height: 859) { x, y in
            let r = radius(y)
            guard y >= 110, y < 747, abs(x) < r, r > 8 else { return .zero }
            let u = abs(x) / r
            let height = abs(y - 410)
            let strip = 0.78 + 0.045 * cos(height / 51)
            let broad = bell((u - strip) / 0.075)
            let rim = bell((u - 0.95) / 0.021)
            let fade = clamp((r - 8) / 52) * clamp((747 - y) / 25) * clamp((y - 110) / 30)
            let shine = broad * (x < 0 ? 0.24 : 0.13) + rim * 0.28
            return SIMD4(1, 0.95, 0.83, fade * shine)
        }
        for upper in [true, false] {
            try bake(upper ? "TopSand" : "PileSand", height: 360) { x, y in
                let funnel = 22 * bell(x / 36)
                let depth = y - (upper ? funnel : abs(x) * 0.55)
                guard depth > -1 else { return .zero }
                let u = x / 170
                let fine = noise(x, y)
                let coarse = noise(floor(x / 2.7), floor(y / 2.7))
                let grain = 0.19 * (fine - 0.5) + 0.24 * (coarse - 0.5)
                let crest = bell(depth / 7)
                let slope = upper ? -0.22 * bell(x / 22) : -0.16 * tanh(x / 16)
                var l = 0.87 - 0.14 * u - 0.34 * u * u + 0.11 * bell((u + 0.38) / 0.33)
                l += 0.26 * crest + slope * bell(depth / 60) - 0.13 * clamp(y / 280) + grain
                let glint = max(0, fine - 0.94) * 4.0
                let red = 1.12 * l + glint
                let green = 0.54 * l + 0.24 * l * l + glint
                let blue = 0.16 * l + 0.25 * pow(l, 4) + glint
                return SIMD4(red, green, blue, clamp(depth + 0.5))
            }
        }
    }

    static func radius(_ y: Double) -> Double {
        for i in 1..<contour.count where y <= contour[i].y {
            let a = contour[i - 1], b = contour[i]
            return a.radius + (b.radius - a.radius) * (y - a.y) / (b.y - a.y)
        }
        return 0
    }

    static func clamp(_ v: Double) -> Double { max(0, min(v, 1)) }
    static func bell(_ v: Double) -> Double { exp(-v * v) }
    static func noise(_ x: Double, _ y: Double) -> Double {
        let n = sin(x * 127.1 + y * 311.7) * 43758.5453
        return n - floor(n)
    }

    static func bake(_ name: String, height: Int, pixel: (Double, Double) -> SIMD4<Double>) throws {
        let url = URL(filePath: "Shared/Scenes/\(name).png")
        guard let context = CGContext(
            data: nil, width: 360, height: height, bitsPerComponent: 8, bytesPerRow: 1440,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ), let bytes = context.data?.assumingMemoryBound(to: UInt8.self),
        let output = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        for y in 0..<height {
            for x in 0..<360 {
                let rgba = pixel(Double(x) - 179.5, Double(y) + 0.5)
                let offset = (360 * y + x) * 4
                for c in 0..<3 {
                    bytes[offset + c] = UInt8((255 * clamp(rgba[c]) * rgba.w).rounded())
                }
                bytes[offset + 3] = UInt8((255 * rgba.w).rounded())
            }
        }
        guard let image = context.makeImage() else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationAddImage(output, image, nil)
        guard CGImageDestinationFinalize(output) else { throw CocoaError(.fileWriteUnknown) }
    }
}
