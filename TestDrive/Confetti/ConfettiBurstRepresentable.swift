//
//  ConfettiBurstRepresentable.swift
//  PhotoRanker
//

import SwiftUI

/// Bridges ``ConfettiBurstUIView`` into SwiftUI.
struct ConfettiBurstRepresentable: UIViewRepresentable {
    func makeUIView(context: Context) -> ConfettiBurstUIView {
        ConfettiBurstUIView()
    }

    func updateUIView(_ uiView: ConfettiBurstUIView, context: Context) {}
}
