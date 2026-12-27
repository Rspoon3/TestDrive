//
//  SwiftUIConfettiTabViewModel.swift
//  TestDrive
//

import Observation

/// Owns the state for ``SwiftUIConfettiTabView``.
@Observable
final class SwiftUIConfettiTabViewModel {
    /// Identifies the current burst. `nil` until the first burst is fired.
    private(set) var burstID: Int?

    // MARK: - Public Helpers

    /// Fires a new confetti burst, replacing any burst that is still falling.
    func fireConfetti() {
        burstID = (burstID ?? 0) + 1
    }
}
