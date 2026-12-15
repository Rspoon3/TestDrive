//
//  ShowClosetIntent.swift
//  TestDrive
//

import AppIntents

/// Opens the app to the full closet. Exposed as an App Shortcut for Spotlight and the
/// Action button.
struct ShowClosetIntent: AppIntent {
    static let title: LocalizedStringResource = "Show My Closet"
    static let description = IntentDescription("Opens the sneaker closet.")
    static let supportedModes: IntentModes = .foreground

    @Dependency private var navigator: SneakerNavigator

    // MARK: - Perform

    @MainActor
    func perform() async throws -> some IntentResult {
        navigator.showCloset()
        return .result()
    }
}
