//
//  MetalConfettiTabView.swift
//  TestDrive
//

import SFSymbols
import SwiftUI

/// A tab that fires a confetti burst computed on the GPU with Metal, to compare against the other two versions.
struct MetalConfettiTabView: View {
    @State private var viewModel = MetalConfettiTabViewModel()

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Button {
                viewModel.fireConfetti()
            } label: {
                Label("Fire Confetti", symbol: .sparkles)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay { confetti }
            .navigationTitle("Metal Confetti")
        }
    }

    // MARK: - Private Views

    /// The burst overlay. A new `id` rebuilds the view, which fires a fresh burst.
    @ViewBuilder
    private var confetti: some View {
        if let burstID = viewModel.burstID {
            MetalConfettiView()
                .id(burstID)
        }
    }
}

#Preview {
    MetalConfettiTabView()
}
