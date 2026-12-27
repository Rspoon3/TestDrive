//
//  MetalConfettiParticle.swift
//  TestDrive
//

import SwiftUI
import simd

/// One piece of confetti in the layout the GPU reads. Must match `Particle` in `ConfettiShaders.metal` field for field.
struct MetalConfettiParticle {
    var color: SIMD4<Float>
    var startOffset: SIMD2<Float>
    var birth: Float
    var angle: Float
    var speed: Float
    var spin: Float
    var flipFrequency: Float
    var flipPhase: Float
    var swayAmplitude: Float
    var swayFrequency: Float
    var swayPhase: Float
    var scale: Float
    var opacity: Float
    var timeScale: Float
    var shape: Float
    var padding: Float = 0

    // MARK: - Initializer

    /// Converts a piece from the SwiftUI version, so both tabs launch the same kind of burst.
    /// - Parameter particle: The piece to convert.
    init(_ particle: SwiftUIConfettiParticle) {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        UIColor(particle.color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)

        color = SIMD4(Float(red), Float(green), Float(blue), Float(alpha))
        startOffset = SIMD2(Float(particle.startOffset.width), Float(particle.startOffset.height))
        birth = Float(particle.birth)
        angle = Float(particle.angle)
        speed = Float(particle.speed)
        spin = Float(particle.spin)
        flipFrequency = Float(particle.flipFrequency)
        flipPhase = Float(particle.flipPhase)
        swayAmplitude = Float(particle.swayAmplitude)
        swayFrequency = Float(particle.swayFrequency)
        swayPhase = Float(particle.swayPhase)
        scale = particle.isBackground ? 0.5 : 1
        opacity = particle.isBackground ? 0.5 : 1
        timeScale = particle.isBackground ? 0.95 : 1
        shape = particle.shape == .circle ? 1 : 0
    }
}
