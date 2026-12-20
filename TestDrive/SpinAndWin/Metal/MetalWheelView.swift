import MetalKit
import SwiftUI

/// The surrounding stage has the identity of the prize list, so a new list gets a new renderer.
struct MetalWheelView: UIViewRepresentable {
    let model: SpinAndWinModel
    let points: [Int]
    let batch: PaySpinBatch?
    let layout: SpinLayout
    let isPlaying: Bool
    let buttonPressed: Bool
    @Binding var failed: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    func makeCoordinator() -> WheelRenderer? {
        guard let device = MTLCreateSystemDefaultDevice() else { return nil }
        do {
            return try WheelRenderer(device: device, model: model, points: points, layout: layout, batch: batch)
        } catch {
            print("Unable to prepare Spin and Win: \(error)")
            return nil
        }
    }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: MTLCreateSystemDefaultDevice())
        view.isUserInteractionEnabled = false
        view.delegate = context.coordinator
        if context.coordinator == nil {
            Task { @MainActor in failed = true }
        }
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        do {
            try context.coordinator?.updateLabels(points)
        } catch {
            Task { @MainActor in failed = true }
            return
        }
        context.coordinator?.layout = layout
        context.coordinator?.reduceMotion = reduceMotion
        context.coordinator?.buttonPressed = buttonPressed
        view.preferredFramesPerSecond = 60
        view.isPaused = scenePhase != .active || (reduceMotion && !isPlaying)
        if view.isPaused && scenePhase == .active { view.draw() }
    }
}
