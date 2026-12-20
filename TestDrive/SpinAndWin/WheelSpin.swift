import Foundation

/// A position is measured in tile pitches. An integer sits exactly between the pointers.
struct WheelSpin: Equatable {
    let startedAt: TimeInterval
    let winningIndex: Int
    let reduceMotion: Bool
    private let travel: Double
    private(set) var landsAt: TimeInterval

    static let entrance = 1.35
    static let duration = 4.0
    /// Time after landing when the curtains completely cover the reel.
    static let curtainMidpoint = 5.05

    init(startedAt: TimeInterval, count: Int, winningIndex: Int, reduceMotion: Bool) {
        self.startedAt = startedAt
        self.winningIndex = winningIndex
        self.reduceMotion = reduceMotion
        landsAt = startedAt + (reduceMotion ? 0 : Self.entrance + Self.duration)
        travel = Double(count) * 6 + Double(winningIndex)
    }

    mutating func skip(at time: TimeInterval) {
        landsAt = min(landsAt, time)
    }

    func position(at time: TimeInterval) -> Double {
        if time >= landsAt { return Double(winningIndex) }
        let progress = (time - startedAt - Self.entrance) / Self.duration
        guard progress > 0 else { return 0 }

        // Solve x(t) before sampling y(t) for Fetch's (0.14, 0, 0.32, 1.07) timing curve.
        var low = 0.0
        var high = 1.0
        for _ in 0..<24 {
            let t = (low + high) / 2
            let x = t * (0.42 + t * (0.12 + 0.46 * t))
            if x < progress { low = t } else { high = t }
        }
        let t = (low + high) / 2
        let eased = t * t * (3.21 - 2.21 * t)
        // Keep the settling bounce below half a tile even with a very long prize list.
        return travel * min(1, eased) + min(100, travel) * max(0, eased - 1)
    }
}
