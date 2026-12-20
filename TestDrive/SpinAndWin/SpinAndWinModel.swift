import Observation
import Foundation

/// The Metal display clock drives both the reel and the discrete UI transitions.
@Observable
final class SpinAndWinModel {
    enum Phase {
        case ready, spinning, revealing, counting, closing
    }

    private(set) var phase = Phase.ready
    private(set) var spin: WheelSpin?
    private(set) var result: Int?
    private(set) var tick = 0
    @ObservationIgnored private var selectedPoints = 0
    @ObservationIgnored private var previousRow = 0
    @ObservationIgnored private var lastFeedback = -Double.infinity

    /// Select once per play. An explicit index can represent a server-provided outcome.
    func start(points: [Int], winningIndex: Int?, at time: TimeInterval, reduceMotion: Bool) {
        guard phase == .ready,
              let index = winningIndex ?? points.indices.randomElement(),
              points.indices.contains(index) else { return }
        selectedPoints = points[index]
        previousRow = 0
        spin = WheelSpin(startedAt: time, count: points.count, winningIndex: index, reduceMotion: reduceMotion)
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
        } else if elapsed >= (spin.reduceMotion ? 2.5 : WheelSpin.curtainMidpoint + 0.5) {
            reset()
            return 0
        } else if !spin.reduceMotion && elapsed >= WheelSpin.curtainMidpoint - 0.5 {
            phase = .closing
        } else if elapsed >= (spin.reduceMotion ? 0.5 : 1.1) {
            phase = .counting
        }
        return position
    }

    func reset() {
        spin = nil
        result = nil
        phase = .ready
    }
}
