import CoreGraphics
import Foundation

nonisolated extension AmbientScene {
    struct Sprite {
        let name: String
        var pixels: CGSize {
            switch name {
            case "Cloud0", "Cloud1", "Bonsai": CGSize(width: 960, height: 448)
            default: CGSize(width: 256, height: 256)
            }
        }
        let frame: CGRect
        let offset: CGSize
        let duration: Double
        let opacity: Float
        let fadeTo: Float
        let scale: CGSize
        let pulse: Double
        let travels: Bool
    }

    // Use the same normalized photo coordinates in the gallery and the widget.
    func sprites(in photo: CGRect, animated: Bool) -> [Sprite] {
        var result: [Sprite] = []
        func add(_ name: String, _ x: Double, _ y: Double, _ w: Double, _ h: Double,
                 dx: Double = 0, dy: Double = 0, seconds: Double = 1, phase: Double? = nil,
                 alpha: Float = 1, fade: Float? = nil, sx: Double = 1, sy: Double = 1, pulse: Double = 1) {
            let delta = CGSize(width: dx * photo.width, height: dy * photo.height)
            let progress = phase ?? 0
            let frame = CGRect(x: photo.minX + (x - w / 2) * photo.width + delta.width * progress,
                               y: photo.minY + (y - h / 2) * photo.height + delta.height * progress,
                               width: w * photo.width, height: h * photo.height)
            // A second copy enters as the first exits, keeping the initial scene populated.
            var frames = [frame]
            if animated && phase != nil {
                frames.append(frame.offsetBy(dx: -delta.width, dy: -delta.height))
            }
            for position in frames {
                result.append(Sprite(name: name, frame: position, offset: delta, duration: seconds,
                                     opacity: alpha, fadeTo: fade ?? alpha,
                                     scale: CGSize(width: sx, height: sy), pulse: pulse, travels: phase != nil))
            }
        }
        func fraction(_ i: Int) -> Double { Double(i * 37 % 101) / 101 }
        switch self {
        case .aquarium:
            add("Mist", 0.58, 0.04, 0.76, 0.9, dx: 0.09, seconds: 4, alpha: 0.04, fade: 0.2, pulse: 3)
            for i in 0..<15 {
                let w = 0.005 + fraction(i) * 0.007
                add("Bubble", 0.23 + fraction(i + 3) * 0.55, 1.02, w, w * 2.14,
                    dx: 0.03, dy: -1.05, seconds: 4 + fraction(i), phase: fraction(i), alpha: 0.65)
            }
            for i in 0..<12 {
                let large = i % 4 == 0
                add(large ? "Angelfish" : "Tetra", 1.1, 0.25 + fraction(i + 2) * 0.42,
                    large ? 0.15 : 0.084, large ? 0.32 : 0.09,
                    dx: -1.2, dy: i.isMultiple(of: 2) ? 0.09 : -0.09,
                    seconds: large ? 17 : 10, phase: Double(i) / 12, sx: 0.89, pulse: 0.36 + fraction(i) * 0.22)
            }
        case .flock:
            for band in 0..<3 {
                for i in 0..<11 {
                    let distance = Double(i - 5)
                    let w = 0.022 + Double(band) * 0.009
                    add("Swallow", -0.04, 0.24 + Double(band) * 0.16 + distance * 0.034,
                        w, w, dx: 1.08, dy: -0.11, seconds: 15 - Double(band) * 3,
                        phase: 0.36 + Double(band) * 0.14 + abs(distance) * 0.035,
                        sy: 0.16, pulse: 0.19 + fraction(i + band) * 0.1)
                }
            }
        case .halloweenMoon:
            add("Cloud0", 0.44, 0.5, 1.16, 1, dx: 0.12, seconds: 11, alpha: 0.97, fade: 0.56, pulse: 7)
            add("Cloud1", 0.59, 0.5, 1.2, 1, dx: -0.18, seconds: 16, alpha: 0.74, fade: 1, pulse: 9)
        case .cabin:
            add("Glow", 0.53, 0.6, 0.28, 0.47, alpha: 0.08, fade: 0.34, pulse: 1.7)
            for i in 0..<6 {
                let t = Double(i) / 6
                add("Mist", 0.60 + t * 0.06, 0.11 - t * 0.14, 0.05, 0.1, dx: 0.035, dy: -0.055,
                    seconds: 2 + t, alpha: 0.19, fade: 0.05, sx: 1.6, sy: 1.6, pulse: 1.5 + t)
            }
            for i in 0..<68 {
                let w = 0.004 + 0.009 * fraction(i + 7)
                add("Flake", fraction(i), -0.03, w, w * 2.14, dx: 0.07 * sin(Double(i)), dy: 1.06,
                    seconds: 6 - 3 * fraction(i + 7), phase: Double(i * 23 % 68) / 68, alpha: 0.86)
            }
        case .garden:
            add("Bonsai", 0.5, 0.5, 1, 1, dx: 0.004, dy: 0.003, seconds: 2.8)
            add("Glow", 0.302, 0.49, 0.13, 0.24, alpha: 0.09, fade: 0.31, pulse: 2.4)
            for i in 0..<12 {
                add("Ripple", 0.13 + 0.76 * fraction(i), 0.78 + 0.2 * fraction(i + 2), 0.085, 0.022,
                    dx: 0.018, seconds: 2 + fraction(i), alpha: 0.32, fade: 0.01,
                    sx: 2.4, sy: 2, pulse: 1.2 + fraction(i))
            }
        case .hearth:
            add("Glow", 0.5, 0.45, 0.68, 1, alpha: 0.26, fade: 0.62, pulse: 0.48)
            for i in 0..<21 {
                let x = 0.26 + 0.023 * Double(i)
                let h = 0.22 + 0.31 * fraction(i)
                add("Flame", x, 0.79 - x * 0.47 - h * 0.42, 0.09, h,
                    dx: 0.019, dy: -0.04, seconds: 0.28 + fraction(i) * 0.21,
                    alpha: 0.95, fade: 0.56, sx: 0.72, sy: 0.66, pulse: 0.17 + fraction(i + 2) * 0.19)
            }
            for i in 0..<10 {
                add("Glow", 0.32 + fraction(i) * 0.35, 1.04, 0.009, 0.035,
                    dx: 0.04, dy: -1.08, seconds: 1.6 + fraction(i), phase: Double(i) / 10)
            }
        case .hourglass: break
        }
        return result
    }
}
