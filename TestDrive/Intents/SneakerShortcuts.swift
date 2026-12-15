//
//  SneakerShortcuts.swift
//  TestDrive
//

import AppIntents

/// App Shortcuts for Spotlight, the Action button and the Shortcuts app.
///
/// Once an app has any tool intent, its App Shortcuts stop being available to Siri, which
/// uses the tool intents instead. They stay available everywhere else, so keep them.
struct SneakerShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ShowClosetIntent(),
            phrases: [
                "Show my closet in \(.applicationName)",
                "Open \(.applicationName)"
            ],
            shortTitle: "Show My Closet",
            // Must be a literal: App Shortcut metadata is extracted at build time.
            systemImageName: "shoe.fill"
        )
    }
}
