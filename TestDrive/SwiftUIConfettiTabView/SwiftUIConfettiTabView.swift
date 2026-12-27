//
//  SwiftUIConfettiTabView.swift
//  TestDrive
//

import SFSymbols
import SwiftUI

/// A tab that fires a confetti burst built with only SwiftUI, to compare against the Core Animation version.
struct SwiftUIConfettiTabView: View {
    @State private var viewModel = SwiftUIConfettiTabViewModel()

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
            .navigationTitle("SwiftUI Confetti")
        }
    }

    // MARK: - Private Views

    /// The burst overlay. A new `id` rebuilds the view, which fires a fresh burst.
    @ViewBuilder
    private var confetti: some View {
        if let burstID = viewModel.burstID {
            SwiftUIConfettiView()
                .id(burstID)
        }
    }
}

#Preview {
    SwiftUIConfettiTabView()
}
