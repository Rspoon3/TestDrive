//
//  MetalConfettiView.swift
//  TestDrive
//

import MetalKit
import SwiftUI

/// A one-shot confetti burst drawn with Metal.
///
/// Fires when it appears. Give it a new `id` to fire again. Shows nothing when Reduce Motion is on,
/// and never intercepts touches.
struct MetalConfettiView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Body

    var body: some View {
        if !reduceMotion {
            MetalConfettiRepresentable()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .ignoresSafeArea()
        }
    }
}

/// Bridges an `MTKView` driven by ``MetalConfettiRenderer`` into SwiftUI.
private struct MetalConfettiRepresentable: UIViewRepresentable {
    /// Keeps the renderer alive, because `MTKView` only holds its delegate weakly.
    final class Coordinator {
        var renderer: MetalConfettiRenderer?
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView()
        view.device = MTLCreateSystemDefaultDevice()
        view.colorPixelFormat = .bgra8Unorm
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        view.framebufferOnly = true
        view.preferredFramesPerSecond = 120

        let renderer = MetalConfettiRenderer(view: view)
        context.coordinator.renderer = renderer
        view.delegate = renderer
        return view
    }

    func updateUIView(_ uiView: MTKView, context: Context) {}
}

#Preview {
    Color(.systemBackground)
        .overlay { MetalConfettiView() }
}
