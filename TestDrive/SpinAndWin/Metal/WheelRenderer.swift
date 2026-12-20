import MetalKit

/// A single full-screen triangle composites the stage, scrolling reel, and payout.
final class WheelRenderer: NSObject, MTKViewDelegate {
    private let model: SpinAndWinModel
    private let count: Int
    private let queue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState
    private let labels: PointLabels
    private let createdAt = CACurrentMediaTime()

    var layout: SpinLayout
    var reduceMotion = false
    var buttonPressed = false
    private var pressDepth: Float = 0
    private var lastFrame = CACurrentMediaTime()

    // Keep this layout in sync with WheelUniforms in Wheel.metal.txt.
    private struct Uniforms {
        var screen: SIMD2<Float>
        var clock: Float
        var dim: Float
        var reel: SIMD4<Float>
        var position: Float
        var landed: Float
        var count: Int32
        var winner: Int32
        var buttonCenter: SIMD2<Float>
        var buttonWidth: Float
        var pressDepth: Float
        var playTime: Float
        var curtainTime: Float
        var showHint: UInt32
        var showPointling: UInt32
    }

    init(device: MTLDevice, model: SpinAndWinModel, points: [Int], layout: SpinLayout) throws {
        self.model = model
        self.layout = layout
        count = points.count
        guard let queue = device.makeCommandQueue() else { throw RenderError.noQueue }
        self.queue = queue
        labels = try PointLabels(device: device, points: points)

        // Like Army Men's renderer, ship source in the bundle and compile once per renderer.
        let shaders = try ["Stage", "Plunger", "Hand", "Pointling", "Curtains", "Wheel"].map { name in
            guard let url = Bundle.main.url(forResource: name + ".metal", withExtension: "txt") else {
                throw RenderError.missingShader
            }
            return try String(contentsOf: url, encoding: .utf8)
        }
        let source = "#include <metal_stdlib>\nusing namespace metal;\n" + shaders.joined(separator: "\n")
        let library = try device.makeLibrary(source: source, options: nil)
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "wheelVertex")
        descriptor.fragmentFunction = library.makeFunction(name: "wheelFragment")
        descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        pipeline = try device.makeRenderPipelineState(descriptor: descriptor)
    }

    enum RenderError: Error {
        case noQueue, missingShader
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard layout.size.height > 0, layout.size.width > 0,
              let pass = view.currentRenderPassDescriptor,
              let drawable = view.currentDrawable,
              let command = queue.makeCommandBuffer(),
              let encoder = command.makeRenderCommandEncoder(descriptor: pass) else { return }

        let now = CACurrentMediaTime()
        let position = model.advance(at: now)
        let spin = model.spin
        let elapsed = spin.map { now - $0.landsAt } ?? -1
        let reset = spin == nil || elapsed >= WheelSpin.curtainMidpoint
        let animated = !reduceMotion && spin?.reduceMotion != true
        let step = animated ? Float((now - lastFrame) / 0.08) : 1
        pressDepth = max(0, min(1, pressDepth + (buttonPressed ? step : -step)))
        lastFrame = now
        let scale = view.drawableSize.height / layout.size.height
        let wheel = layout.wheel
        let pitch = Float(layout.pitch * scale)
        let reel = SIMD4(Float(wheel.width * scale), Float(wheel.height * scale), Float(wheel.midY * scale), pitch)
        let dim = spin.map { max(0, 1 - (now - $0.startedAt) * 6) } ?? 1
        var uniforms = Uniforms(
            screen: SIMD2(Float(view.drawableSize.width), Float(view.drawableSize.height)),
            clock: animated ? Float(now - createdAt) : 0,
            dim: reset ? 1 : Float(dim),
            reel: reel,
            position: reset ? 0 : Float(position.truncatingRemainder(dividingBy: Double(count))),
            landed: reset ? -1 : spin?.reduceMotion == true ? 1.05 : Float(elapsed),
            count: Int32(count),
            winner: Int32(spin?.winningIndex ?? 0),
            buttonCenter: SIMD2(Float(layout.buttonCenter.x * scale), Float(layout.buttonCenter.y * scale)),
            buttonWidth: Float(layout.buttonWidth * scale),
            pressDepth: pressDepth,
            playTime: Float(spin.map { now - $0.startedAt } ?? 0),
            curtainTime: animated ? Float(elapsed - WheelSpin.curtainMidpoint) : -1,
            showHint: reset ? 1 : 0,
            showPointling: animated && !reset ? 1 : 0
        )
        encoder.setRenderPipelineState(pipeline)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
        encoder.setFragmentBuffer(labels.indices, offset: 0, index: 1)
        encoder.setFragmentTexture(labels.atlas, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        command.present(drawable)
        command.commit()
    }
}
