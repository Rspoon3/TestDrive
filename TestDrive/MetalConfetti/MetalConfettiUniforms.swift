//
//  MetalConfettiUniforms.swift
//  TestDrive
//

import simd

/// Per-frame values for the shader. Must match `Uniforms` in `ConfettiShaders.metal` field for field.
struct MetalConfettiUniforms {
    /// Size of the view, in points.
    var viewSize: SIMD2<Float>
    /// Seconds since the burst started.
    var time: Float
    var lifetime = Float(SwiftUIConfettiParticle.Constants.lifetime)
    var fadeDuration = Float(SwiftUIConfettiParticle.Constants.fadeDuration)
    var drag = Float(SwiftUIConfettiParticle.Constants.drag)
    var terminalFallSpeed = Float(SwiftUIConfettiParticle.Constants.terminalFallSpeed)
    var gravityRamp = Float(SwiftUIConfettiParticle.Constants.gravityRamp)
}
