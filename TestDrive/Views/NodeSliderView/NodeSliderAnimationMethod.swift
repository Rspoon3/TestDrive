//
//  NodeSliderAnimationMethod.swift
//  TestDrive
//

import Foundation

/// The ways the demo can animate the track's fill.
enum NodeSliderAnimationMethod: String, CaseIterable, Identifiable {
    /// Steps `progress` every frame and computes each circle's fill by hand
    /// (`NodeSliderTrack`). A direct port of the original web version.
    case frameLoop

    /// Wraps one change in `withAnimation` and lets SwiftUI animate a mask that reveals a
    /// filled copy of the track (`NodeSliderMaskTrack`).
    case mask

    /// Wraps one change in `withAnimation` and lets SwiftUI animate a custom `Shape` whose
    /// path is cut off at the leading edge (`NodeSliderShapeTrack`).
    case shape

    var id: String { rawValue }

    /// The name shown in the method picker.
    var title: String {
        switch self {
        case .frameLoop: "Frame loop"
        case .mask: "Mask"
        case .shape: "Shape"
        }
    }
}
