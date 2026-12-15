//
//  NodeSliderViewModel.swift
//  TestDrive
//

import Observation
import SwiftUI

/// Drives `NodeSliderView`: the fill amount, the timed fill animations and the drag slider.
@MainActor
@Observable
final class NodeSliderViewModel {
    /// How full the track is, from `0` to `1`.
    var progress: Double = 0

    /// Which technique the duration buttons use to animate the fill.
    var method: NodeSliderAnimationMethod = .frameLoop {
        didSet { stopAnimating() }
    }

    /// Whether a `withAnimation` fill is still running. The model's `progress` jumps straight to
    /// `1` in that mode, so the drag slider is disabled until the animation finishes.
    private(set) var isSwiftUIAnimationRunning = false

    /// The animation durations offered as buttons, in seconds.
    let durations: [Double] = [0.5, 1, 3, 10]

    private var animationTask: Task<Void, Never>?
    private var runID = 0

    // MARK: - Public Helpers

    /// The fill amount as a whole-number percentage, such as `"42%"`.
    var percentText: String {
        "\(Int((progress * 100).rounded()))%"
    }

    /// A short label for a duration button, such as `"0.5s"`.
    /// - Parameter duration: The duration in seconds.
    func title(for duration: Double) -> String {
        duration.formatted(.number.precision(.fractionLength(0...1))) + "s"
    }

    /// Empties the track, then fills it in a straight line over `duration` seconds using the
    /// selected `method`.
    /// - Parameter duration: How long the fill takes, in seconds.
    func animateFill(over duration: Double) {
        stopAnimating()

        switch method {
        case .frameLoop:
            animateWithFrameLoop(over: duration)
        case .mask, .shape:
            animateWithSwiftUI(over: duration)
        }
    }

    /// Stops any running fill so the person's finger takes over. Call when a drag begins.
    func beginScrubbing() {
        stopAnimating()
    }

    // MARK: - Private Helpers

    private func stopAnimating() {
        animationTask?.cancel()
        animationTask = nil
        runID += 1
        isSwiftUIAnimationRunning = false
    }

    /// Like the original web version, this steps the value every frame, so the drag slider's
    /// thumb follows the fill and a drag can interrupt it.
    private func animateWithFrameLoop(over duration: Double) {
        animationTask = Task {
            let clock = ContinuousClock()
            let start = clock.now
            progress = 0

            while !Task.isCancelled {
                try? await clock.sleep(for: .milliseconds(8))
                guard !Task.isCancelled else { return }

                let elapsed = start.duration(to: clock.now)
                let seconds = Double(elapsed.components.seconds)
                    + Double(elapsed.components.attoseconds) / 1e18
                progress = min(seconds / duration, 1)

                if progress >= 1 { return }
            }
        }
    }

    /// Changes `progress` once inside `withAnimation` and lets SwiftUI interpolate it.
    private func animateWithSwiftUI(over duration: Double) {
        let id = runID
        isSwiftUIAnimationRunning = true

        animationTask = Task {
            // Jump back to empty without animating.
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                progress = 0
            }

            // Give SwiftUI one frame to draw the empty track. Without it the reset and the
            // fill merge into one update and the animation starts from the old value.
            try? await Task.sleep(for: .milliseconds(50))
            guard !Task.isCancelled else { return }

            withAnimation(.linear(duration: duration)) {
                progress = 1
            } completion: {
                Task { @MainActor in
                    // Ignore the finish of a run that was replaced or stopped.
                    if id == self.runID {
                        self.isSwiftUIAnimationRunning = false
                    }
                }
            }
        }
    }
}
