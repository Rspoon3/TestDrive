//
//  NodeSliderPercentText.swift
//  TestDrive
//

import SwiftUI

/// A percentage label that counts up smoothly when `progress` changes inside `withAnimation`.
struct NodeSliderPercentText: View, Animatable {
    /// The value to show, from `0` to `1`.
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Text("\(Int((progress * 100).rounded()))%")
            .font(.system(size: 48, weight: .bold, design: .rounded))
            .monospacedDigit()
    }
}

#Preview {
    NodeSliderPercentText(progress: 0.42)
}
