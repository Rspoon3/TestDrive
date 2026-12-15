//
//  SetSneakerFavoriteIntent.swift
//  TestDrive
//

import AppIntents

/// A tool Siri calls to favorite or unfavorite a sneaker.
///
/// The same intent powers the heart button on `SneakerSnippetCard`. It returns the updated
/// entity so the system can re-render the card with the new state. When someone says
/// "favorite this one" while a sneaker is onscreen, Siri resolves `sneaker` from the
/// onscreen context the detail view provides.
@AppIntent(.tool)
struct SetSneakerFavoriteIntent: AppIntent {
    static let title: LocalizedStringResource = "Set Sneaker Favorite"
    static let description = IntentDescription("Marks a sneaker as a favorite, or removes it from the favorites.")

    @Parameter(
        title: "Sneaker",
        description: "The sneaker to change. When the person says 'this one', use the sneaker they are looking at."
    )
    var sneaker: SneakerEntity

    @Parameter(
        title: "Favorite",
        description: "True to add the sneaker to the favorites, false to remove it.",
        default: true
    )
    var isFavorite: Bool

    @Dependency private var store: SneakerStore

    // MARK: - Initializer

    init() {}

    /// Creates an intent that is ready to run, donate, or attach to a button.
    /// - Parameters:
    ///   - sneaker: The sneaker to change.
    ///   - isFavorite: Whether the sneaker should be a favorite.
    init(sneaker: SneakerEntity, isFavorite: Bool) {
        self.sneaker = sneaker
        self.isFavorite = isFavorite
    }

    // MARK: - Perform

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<SneakerEntity> & ProvidesDialog {
        guard let updated = store.setFavorite(id: sneaker.id, isFavorite: isFavorite) else {
            throw SneakerIntentError.notFound
        }

        let entity = SneakerEntity(updated)
        return .result(
            value: entity,
            dialog: isFavorite
                ? "Added the \(updated.name) to your favorites."
                : "Removed the \(updated.name) from your favorites."
        )
    }
}
