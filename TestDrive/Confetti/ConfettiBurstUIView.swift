//
//  ConfettiBurstUIView.swift
//  PhotoRanker
//

import UIKit

/// Fires the burst once, the first time it has a real size, then removes the layers when the pieces have died.
final class ConfettiBurstUIView: UIView {
    private var hasFired = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !hasFired, bounds.width > 0, bounds.height > 0 else { return }
        hasFired = true

        let layers = ConfettiBurst.makeLayers(bounds: bounds)
        layers.forEach(layer.addSublayer)

        // Particles live for 10 seconds.
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(11))
            layers.forEach { $0.removeFromSuperlayer() }
        }
    }
}
