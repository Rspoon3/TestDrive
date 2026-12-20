import Foundation

/// A position is measured in tile pitches. An integer sits exactly between the pointers.
struct WheelSpin: Equatable {
    let startedAt: TimeInterval
    let winningIndex: Int
    let reduceMotion: Bool
    let awards: [Int]
    private let subtotals: [Int]
    private let travel: Double
    private(set) var landsAt: TimeInterval

    static let entrance = 1.35
    static let duration = 4.0
    /// Time after landing when the curtains completely cover the reel.
    var curtainMidpoint: TimeInterval { awards.isEmpty ? 5.05 : 7.0 }
    var resetAfter: TimeInterval {
        if reduceMotion { return awards.isEmpty ? 2.5 : 4 }
        return curtainMidpoint + 0.5
    }

    init(startedAt: TimeInterval, count: Int, winningIndex: Int, reduceMotion: Bool, awards: [Int] = []) {
        self.startedAt = startedAt
        self.winningIndex = winningIndex
        self.reduceMotion = reduceMotion
        self.awards = awards
        // The batch has already checked that the largest possible total fits in Int.
        var running = 0
        subtotals = awards.map { points in
            defer { running += points }
            return running
        }
        landsAt = startedAt + (reduceMotion ? 0 : Self.entrance + Self.duration)
        travel = Double(count) * 6 + Double(winningIndex)
    }

    mutating func skip(at time: TimeInterval) {
        landsAt = min(landsAt, time)
    }

    func countProgress(afterLanding elapsed: TimeInterval) -> Double {
        guard !reduceMotion else { return 1 }
        let fraction = awards.isEmpty ? (elapsed - 2.92) / 0.94 : (elapsed - 2.4) / 1.75
        return max(0, min(1, fraction))
    }

    /// Each Pay spin contributes its actual award in order, including repeats.
    func countedPoints(total: Int, progress: Double) -> Int {
        guard progress < 1 else { return total }
        guard progress > 0 else { return 0 }
        guard !awards.isEmpty else { return Int(Double(total) * progress) }
        let step = progress * Double(awards.count)
        let index = min(Int(step), awards.count - 1)
        return subtotals[index] + Int(Double(awards[index]) * (step - Double(index)))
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
