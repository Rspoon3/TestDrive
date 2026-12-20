import Observation
import Foundation

/// The Metal display clock drives both the reel and the discrete UI transitions.
@Observable
final class SpinAndWinModel {
    enum Phase {
        case ready, spinning, revealing, counting, celebrating, closing
    }

    private(set) var phase = Phase.ready
    private(set) var spin: WheelSpin?
    private(set) var result: Int?
    private(set) var tick = 0
    private(set) var combinedTiles: [Int]?
    @ObservationIgnored private var selectedPoints = 0
    @ObservationIgnored private var previousRow = 0
    @ObservationIgnored private var countedAwards = 0
    @ObservationIgnored private var lastFeedback = -Double.infinity

    /// Select once per play. An explicit index can represent a server-provided outcome.
    func start(points: [Int], winningIndex: Int?, at time: TimeInterval, reduceMotion: Bool) {
        guard phase == .ready,
              let index = winningIndex ?? points.indices.randomElement(),
              points.indices.contains(index) else { return }
        begin(points: points, index: index, at: time, reduceMotion: reduceMotion, awards: [])
    }

    func start(batch: PaySpinBatch, at time: TimeInterval, reduceMotion: Bool) {
        guard phase == .ready else { return }
        let draw = batch.draw()
        combinedTiles = draw.tiles
        begin(points: draw.tiles, index: draw.winningIndex, at: time, reduceMotion: reduceMotion, awards: draw.awards)
    }

    private func begin(points: [Int], index: Int, at time: TimeInterval, reduceMotion: Bool, awards: [Int]) {
        selectedPoints = points[index]
        previousRow = 0
        countedAwards = 0
        spin = WheelSpin(startedAt: time, count: points.count, winningIndex: index, reduceMotion: reduceMotion,
                         awards: awards)
        phase = .spinning
    }

    func skip(at time: TimeInterval) {
        guard phase == .spinning else { return }
        spin?.skip(at: time)
    }

    /// Returns the fractional position without publishing frame-rate changes to SwiftUI.
    func advance(at time: TimeInterval) -> Double {
        guard let spin else { return 0 }
        let elapsed = time - spin.landsAt
        let position = spin.position(at: time)
        if elapsed < 0 {
            let row = Int(position.rounded())
            if row != previousRow, time - lastFeedback > 0.055 {
                tick += 1
                lastFeedback = time
            }
            previousRow = row
        } else if phase == .spinning {
            result = selectedPoints
            phase = .revealing
        } else if elapsed >= spin.resetAfter {
            reset()
            return 0
        } else if !spin.reduceMotion && elapsed >= spin.curtainMidpoint - 0.5 {
            phase = .closing
        } else if !spin.awards.isEmpty && (spin.reduceMotion || elapsed >= 4.15) {
            phase = .celebrating
        } else if elapsed >= (spin.reduceMotion ? 0.5 : 1.1) {
            phase = .counting
            let progress = spin.countProgress(afterLanding: elapsed)
            let stars = Int(progress * Double(min(12, spin.awards.count)))
            if stars > countedAwards {
                countedAwards = stars
                tick += 1
            }
        }
        return position
    }

    func reset() {
        spin = nil
        combinedTiles = nil
        result = nil
        phase = .ready
    }
}
