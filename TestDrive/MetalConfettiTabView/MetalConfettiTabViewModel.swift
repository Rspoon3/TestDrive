//
//  MetalConfettiTabViewModel.swift
//  TestDrive
//

import Observation

/// Owns the state for ``MetalConfettiTabView``.
@Observable
final class MetalConfettiTabViewModel {
    /// Identifies the current burst. `nil` until the first burst is fired.
    private(set) var burstID: Int?

    // MARK: - Public Helpers

    /// Fires a new confetti burst, replacing any burst that is still falling.
    func fireConfetti() {
        burstID = (burstID ?? 0) + 1
    }
}
