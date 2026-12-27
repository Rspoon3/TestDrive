//
//  ResultsConfettiView.swift
//  PhotoRanker
//

import SwiftUI

/// A one-shot, iMessage-style confetti burst shown when the final ranking appears.
///
/// Shows nothing when Reduce Motion is on, and never intercepts touches.
struct ResultsConfettiView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Body

    var body: some View {
        if !reduceMotion {
            ConfettiBurstRepresentable()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .ignoresSafeArea()
        }
    }
}

#Preview {
    Color(.systemBackground)
        .overlay { ResultsConfettiView() }
}
