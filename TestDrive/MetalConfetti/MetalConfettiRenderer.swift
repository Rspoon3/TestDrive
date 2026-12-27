//
//  MetalConfettiRenderer.swift
//  TestDrive
//

import MetalKit
import QuartzCore

/// Draws one confetti burst with Metal: one instanced quad per piece, positioned entirely in the vertex shader.
final class MetalConfettiRenderer: NSObject, MTKViewDelegate {
    private let commandQueue: MTLCommandQueue
    private let pipelineState: MTLRenderPipelineState
    private let particleBuffer: MTLBuffer
    private let particleCount: Int
    private let startTime = CACurrentMediaTime()

    // MARK: - Initializer

    /// Creates a renderer for a fresh burst, or returns `nil` if Metal can't be set up.
    /// - Parameter view: The view the renderer will draw into. Its device and pixel format are used.
    init?(view: MTKView) {
        guard
            let device = view.device,
            let commandQueue = device.makeCommandQueue(),
            let library = device.makeDefaultLibrary(),
            let vertexFunction = library.makeFunction(name: "confettiVertex"),
            let fragmentFunction = library.makeFunction(name: "confettiFragment")
        else { return nil }

        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertexFunction
        descriptor.fragmentFunction = fragmentFunction

        // The fragment shader outputs premultiplied color, so blend with `one` instead of `sourceAlpha`.
        let attachment = descriptor.colorAttachments[0]!
        attachment.pixelFormat = view.colorPixelFormat
        attachment.isBlendingEnabled = true
        attachment.rgbBlendOperation = .add
        attachment.alphaBlendOperation = .add
        attachment.sourceRGBBlendFactor = .one
        attachment.sourceAlphaBlendFactor = .one
        attachment.destinationRGBBlendFactor = .oneMinusSourceAlpha
        attachment.destinationAlphaBlendFactor = .oneMinusSourceAlpha

        let particles = SwiftUIConfettiParticle.makeBurst().map(MetalConfettiParticle.init)
        guard
            let pipelineState = try? device.makeRenderPipelineState(descriptor: descriptor),
            let particleBuffer = device.makeBuffer(
                bytes: particles,
                length: MemoryLayout<MetalConfettiParticle>.stride * particles.count,
                options: .storageModeShared
            )
        else { return nil }

        self.commandQueue = commandQueue
        self.pipelineState = pipelineState
        self.particleBuffer = particleBuffer
        self.particleCount = particles.count
        super.init()
    }

    // MARK: - MTKViewDelegate

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard
            view.bounds.width > 0,
            let drawable = view.currentDrawable,
            let passDescriptor = view.currentRenderPassDescriptor,
            let commandBuffer = commandQueue.makeCommandBuffer(),
            let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: passDescriptor)
        else { return }

        let elapsed = CACurrentMediaTime() - startTime
        var uniforms = MetalConfettiUniforms(
            viewSize: SIMD2(Float(view.bounds.width), Float(view.bounds.height)),
            time: Float(elapsed)
        )

        encoder.setRenderPipelineState(pipelineState)
        encoder.setVertexBuffer(particleBuffer, offset: 0, index: 0)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<MetalConfettiUniforms>.stride, index: 1)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: particleCount)
        encoder.endEncoding()

        commandBuffer.present(drawable)
        commandBuffer.commit()

        // The frame just drawn is empty once every piece has died, so stop the display link.
        if elapsed > SwiftUIConfettiParticle.Constants.totalDuration {
            view.isPaused = true
        }
    }
}
