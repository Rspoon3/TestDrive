import MetalKit
import OSLog
import SwiftUI

struct CityFireworksView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @State private var visible = false

    var body: some View {
        CityFireworksPoster()
            .overlay {
                if !reduceMotion, visible, phase == .active, let renderer = Renderer.shared {
                    Surface(renderer: renderer)
                }
            }
            .onScrollVisibilityChange(threshold: 0.01) { visible = $0 }
    }

    @MainActor
    private final class Renderer: NSObject, MTKViewDelegate {
        static let shared: Renderer? = {
            do {
                return try Renderer(resources: .main)
            } catch {
                Logger(subsystem: "com.rspoon3.TestDrive", category: "CityFireworks")
                    .error("Metal unavailable. Showing still. \(error.localizedDescription, privacy: .public)")
                return nil
            }
        }()

        let queue: MTLCommandQueue
        let fireworks: CityFireworksMetal
        let skyline: MTLTexture
        let start = CACurrentMediaTime()

        private init(resources: Bundle) throws {
            guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(),
                  let url = resources.url(forResource: CityFireworks.skyline, withExtension: "png") else {
                throw CocoaError(.featureUnsupported)
            }
            self.queue = queue
            fireworks = try CityFireworksMetal(device: device)
            skyline = try MTKTextureLoader(device: device).newTexture(
                URL: url, options: [.SRGB: false, .origin: MTKTextureLoader.Origin.topLeft]
            )
            super.init()
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
                  let buffer = queue.makeCommandBuffer(),
                  let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
            fireworks.render(
                in: encoder, size: view.drawableSize, skyline: skyline, time: CACurrentMediaTime() - start + 1.39
            )
            encoder.endEncoding()
            buffer.present(drawable)
            buffer.commit()
        }
    }

    private struct Surface: UIViewRepresentable {
        let renderer: Renderer

        func makeUIView(context: Context) -> MTKView {
            let view = MTKView(frame: .zero, device: renderer.queue.device)
            view.preferredFramesPerSecond = 60
            view.colorPixelFormat = .bgra8Unorm
            view.delegate = renderer
            return view
        }

        func updateUIView(_ view: MTKView, context: Context) {}
    }
}
