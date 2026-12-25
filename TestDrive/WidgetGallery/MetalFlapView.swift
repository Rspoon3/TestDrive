import MetalKit
import SwiftUI

/// One digit. SwiftUI supplies the flip progress, so a stationary tile has no render loop.
struct MetalFlapView: View {
    let previous: CGImage
    let current: CGImage
    let progress: Double

    private static let renderer = Renderer()
    static var isSupported: Bool { renderer != nil }

    var body: some View {
        if let renderer = Self.renderer,
           let front = renderer.texture(for: previous),
           let back = renderer.texture(for: current) {
            Surface(renderer: renderer, front: front, back: back, progress: Float(progress))
        } else {
            Image(decorative: current, scale: 3).resizable()
        }
    }

    /// Share one pipeline, queue and small texture cache across all six slots and both sizes.
    @MainActor
    private final class Renderer {
        let queue: MTLCommandQueue
        let pipeline: MTLRenderPipelineState
        private let loader: MTKTextureLoader
        private var tiles: [(image: CGImage, texture: MTLTexture)] = []

        init?() {
            guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(),
                  let pipeline = try? FlapLighting.pipeline(device: device, format: .bgra8Unorm, fragment: "flipTile")
            else { return nil }
            self.queue = queue
            self.pipeline = pipeline
            loader = MTKTextureLoader(device: device)
        }

        func texture(for image: CGImage) -> MTLTexture? {
            if let tile = tiles.first(where: { $0.image === image }) { return tile.texture }
            guard let texture = try? loader.newTexture(cgImage: image, options: [.SRGB: false]) else { return nil }
            if tiles.count >= 20 { tiles.removeFirst() }
            tiles.append((image, texture))
            return texture
        }
    }

    private struct Surface: UIViewRepresentable {
        let renderer: Renderer
        let front: MTLTexture
        let back: MTLTexture
        let progress: Float

        func makeCoordinator() -> Coordinator { Coordinator() }

        func makeUIView(context: Context) -> MTKView {
            let view = MTKView(frame: .zero, device: renderer.queue.device)
            view.isOpaque = false
            view.backgroundColor = .clear
            view.isPaused = true
            view.enableSetNeedsDisplay = true
            view.delegate = context.coordinator
            return view
        }

        func updateUIView(_ view: MTKView, context: Context) {
            if let last = context.coordinator.frame,
               last.front === front, last.back === back, last.progress == progress { return }
            context.coordinator.frame = self
            view.setNeedsDisplay()
        }

        @MainActor
        final class Coordinator: NSObject, MTKViewDelegate {
            var frame: Surface?

            func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
                view.setNeedsDisplay()
            }

            func draw(in view: MTKView) {
                guard let frame, let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
                      let buffer = frame.renderer.queue.makeCommandBuffer(),
                      let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
                var progress = min(max(frame.progress, 0), 1)
                encoder.setRenderPipelineState(frame.renderer.pipeline)
                encoder.setFragmentTexture(frame.front, index: 0)
                encoder.setFragmentTexture(frame.back, index: 1)
                encoder.setFragmentBytes(&progress, length: MemoryLayout<Float>.size, index: 0)
                encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
                encoder.endEncoding()
                buffer.present(drawable)
                buffer.commit()
            }
        }
    }
}
