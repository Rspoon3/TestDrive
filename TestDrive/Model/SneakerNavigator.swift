//
//  SneakerNavigator.swift
//  TestDrive
//

import Foundation
import Observation

/// Owns the app's navigation path so App Intents can drive the UI.
///
/// Registered with `AppDependencyManager`, which lets `OpenSneakerIntent` push a sneaker
/// onto the stack when someone taps a Spotlight result or asks Siri to open one.
@MainActor
@Observable
final class SneakerNavigator {
    /// The identifiers of the sneakers pushed onto the navigation stack.
    var path: [Sneaker.ID] = []

    // MARK: - Public Helpers

    /// Shows the detail screen for a sneaker.
    /// - Parameter id: The identifier of the sneaker to show.
    func open(_ id: Sneaker.ID) {
        path = [id]
    }

    /// Pops back to the list.
    func showCloset() {
        path = []
    }
}
