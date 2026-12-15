//
//  OpenSneakerIntent.swift
//  TestDrive
//

import AppIntents

/// Opens a sneaker in the app.
///
/// Spotlight uses this intent when someone taps one of the indexed sneakers in search
/// results. It isn't a tool: opening the app is navigation, not an action Siri performs.
struct OpenSneakerIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open Sneaker"
    static let description = IntentDescription("Opens a sneaker in the closet.")
    static let supportedModes: IntentModes = .foreground

    @Parameter(title: "Sneaker")
    var target: SneakerEntity

    @Dependency private var navigator: SneakerNavigator

    // MARK: - Perform

    @MainActor
    func perform() async throws -> some IntentResult {
        navigator.open(target.id)
        return .result()
    }
}
