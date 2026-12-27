//
//  SwiftUIConfettiParticle.swift
//  TestDrive
//

import SwiftUI

/// One piece of confetti. Its position over time is computed in closed form, so no per-frame simulation state is needed.
struct SwiftUIConfettiParticle: Identifiable {
    /// The silhouette of a piece.
    enum Shape: CaseIterable {
        case rectangle
        case circle
    }

    /// Where a piece is, and how it looks, at one moment.
    struct Frame {
        /// Center of the piece.
        let position: CGPoint
        /// In-plane rotation, in radians.
        let rotation: Double
        /// Vertical squash from -1 to 1 that fakes the piece tumbling in 3D.
        let flip: Double
        /// Overall opacity, including the fade out at the end of life.
        let opacity: Double
        /// Overall scale. Background pieces are smaller.
        let scale: Double
    }

    /// Tunable constants that shape the burst.
    enum Constants {
        /// Seconds the burst keeps emitting new pieces.
        static let emissionDuration = 1.0
        /// Seconds a piece lives after it is emitted.
        static let lifetime = 6.0
        /// Seconds at the end of life spent fading out.
        static let fadeDuration = 1.0
        /// How quickly the outward blast slows down.
        static let drag = 2.5
        /// The fastest speed gravity pulls a piece to, in points per second.
        static let terminalFallSpeed = 260.0
        /// Seconds gravity takes to build toward terminal speed.
        static let gravityRamp = 1.0
        /// Total seconds from the start of a burst until the last piece is gone.
        static var totalDuration: Double { emissionDuration + lifetime }
    }

    static let colors: [Color] = [
        Color(red: 0.95, green: 0.26, blue: 0.33),
        Color(red: 0.98, green: 0.55, blue: 0.20),
        Color(red: 0.99, green: 0.80, blue: 0.20),
        Color(red: 0.45, green: 0.80, blue: 0.35),
        Color(red: 0.20, green: 0.75, blue: 0.70),
        Color(red: 0.25, green: 0.55, blue: 0.95),
        Color(red: 0.45, green: 0.35, blue: 0.90),
        Color(red: 0.85, green: 0.35, blue: 0.80),
        Color(red: 0.95, green: 0.45, blue: 0.60),
    ]

    let id: Int
    let color: Color
    let shape: Shape
    /// Background pieces are smaller, dimmer, and slightly slower to fake depth.
    let isBackground: Bool
    /// Seconds after the burst starts that this piece is emitted.
    let birth: Double
    /// Direction of the blast, in radians.
    let angle: Double
    /// Initial blast speed, in points per second.
    let speed: Double
    /// Where in the emitter circle the piece starts.
    let startOffset: CGSize
    /// In-plane spin, in radians per second.
    let spin: Double
    let flipFrequency: Double
    let flipPhase: Double
    let swayAmplitude: Double
    let swayFrequency: Double
    let swayPhase: Double

    // MARK: - Public Helpers

    /// Makes a full burst: a dimmer background layer, then the foreground layer.
    /// - Parameter countPerLayer: How many pieces each layer has.
    static func makeBurst(countPerLayer: Int = 140) -> [SwiftUIConfettiParticle] {
        let layers = [true, false]
        return layers.enumerated().flatMap { layerIndex, isBackground in
            (0..<countPerLayer).map { index in
                let startAngle = Double.random(in: 0..<(2 * .pi))
                let startRadius = Double.random(in: 0...50)
                return SwiftUIConfettiParticle(
                    id: layerIndex * countPerLayer + index,
                    color: colors.randomElement() ?? .red,
                    shape: Shape.allCases.randomElement() ?? .rectangle,
                    isBackground: isBackground,
                    birth: Double.random(in: 0..<Constants.emissionDuration),
                    angle: Double.random(in: 0..<(2 * .pi)),
                    speed: Double.random(in: 500...1500),
                    startOffset: CGSize(width: cos(startAngle) * startRadius, height: sin(startAngle) * startRadius),
                    spin: Double.random(in: -8...8),
                    flipFrequency: Double.random(in: 0.5...1.5),
                    flipPhase: Double.random(in: 0..<(2 * .pi)),
                    swayAmplitude: Double.random(in: 10...40),
                    swayFrequency: Double.random(in: 0.3...0.8),
                    swayPhase: Double.random(in: 0..<(2 * .pi))
                )
            }
        }
    }

    /// Where the piece is at a given time.
    /// - Parameters:
    ///   - elapsed: Seconds since the burst started.
    ///   - center: Where the burst is centered.
    /// - Returns: The piece's frame, or `nil` if it hasn't been emitted yet or has died.
    func frame(at elapsed: Double, center: CGPoint) -> Frame? {
        let timeScale = isBackground ? 0.95 : 1
        let age = (elapsed - birth) * timeScale
        guard age >= 0, age <= Constants.lifetime else { return nil }

        // The blast launches outward, then drag brings it to a stop (v/k of travel in total).
        let drag = Constants.drag
        let blastDistance = speed / drag * (1 - exp(-drag * age))

        // Gravity ramps up smoothly toward a terminal fall speed, like paper in air.
        let ramp = Constants.gravityRamp
        let fall = Constants.terminalFallSpeed * (age - ramp * (1 - exp(-age / ramp)))

        // A slow sideways sway while falling.
        let sway = swayAmplitude * sin(2 * .pi * swayFrequency * age + swayPhase) * min(age, 1)

        let position = CGPoint(
            x: center.x + startOffset.width + cos(angle) * blastDistance + sway,
            y: center.y + startOffset.height + sin(angle) * blastDistance + fall
        )

        let timeLeft = Constants.lifetime - age
        let opacity = min(1, timeLeft / Constants.fadeDuration) * (isBackground ? 0.5 : 1)

        return Frame(
            position: position,
            rotation: spin * age,
            flip: cos(2 * .pi * flipFrequency * age * 2 + flipPhase),
            opacity: opacity,
            scale: isBackground ? 0.5 : 1
        )
    }
}
