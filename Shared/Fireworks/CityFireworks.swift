import CoreGraphics

nonisolated enum CityFireworks {
    static let period = 3.0
    static let waterline = 0.88
    static let skyline = "CitySkyline"
    static let still = "CityFireworksStill"

    struct Burst {
        let time: Double
        let x: Double
        let y: Double
        let scale: Double
        let color: Int

        func center(in size: CGSize) -> CGPoint {
            let spread = size.width < size.height * 1.5 ? 0.82 : 1.0
            return CGPoint(x: (0.5 + (x - 0.5) * spread) * size.width, y: y * size.height * 0.9)
        }

        func radius(in size: CGSize) -> CGFloat {
            let scaleFactor = size.width < size.height * 1.5 ? 0.81 : 1.0
            return size.height * scaleFactor * scale * (color == 0 ? 0.15 : 0.105)
        }

        func reflection(in size: CGSize) -> CGPoint {
            let pt = center(in: size)
            return CGPoint(x: pt.x, y: size.height * waterline + (size.height * 0.74 - pt.y) * 0.15)
        }
    }

    // MessageEffectsLab's six launches, with the fading trails overlapping the next volley.
    static let bursts = [
        Burst(time: 0.656, x: 0.48, y: 0.35, scale: 2.10, color: 0),
        Burst(time: 0.838, x: 0.20, y: 0.50, scale: 1.60, color: 1),
        Burst(time: 0.961, x: 0.80, y: 0.30, scale: 1.60, color: 3),
        Burst(time: 1.685, x: 0.10, y: 0.20, scale: 1.44, color: 2),
        Burst(time: 1.995, x: 0.70, y: 0.35, scale: 1.60, color: 1),
        Burst(time: 2.278, x: 0.50, y: 0.40, scale: 2.10, color: 0),
    ]
}
