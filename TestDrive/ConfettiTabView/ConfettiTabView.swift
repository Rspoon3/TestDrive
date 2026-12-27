//
//  ConfettiTabView.swift
//  TestDrive
//

import SFSymbols
import SwiftUI

/// A tab that fires an iMessage-style confetti burst when the button is tapped.
struct ConfettiTabView: View {
    @State private var viewModel = ConfettiTabViewModel()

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
            .navigationTitle("Confetti")
        }
    }

    // MARK: - Private Views

    /// The burst overlay. A new `id` rebuilds the view, which fires a fresh burst.
    @ViewBuilder
    private var confetti: some View {
        if let burstID = viewModel.burstID {
            ResultsConfettiView()
                .id(burstID)
        }
    }
}

#Preview {
    ConfettiTabView()
}
