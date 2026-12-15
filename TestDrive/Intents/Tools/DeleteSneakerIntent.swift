//
//  DeleteSneakerIntent.swift
//  TestDrive
//

import AppIntents

/// A tool Siri calls to remove a pair of sneakers from the closet.
///
/// Deleting can't be undone, so the intent asks for confirmation first. If the person
/// cancels, `requestConfirmation` throws and the error must propagate: catching it would
/// delete the pair anyway.
@AppIntent(.tool)
struct DeleteSneakerIntent: AppIntent {
    static let title: LocalizedStringResource = "Delete Sneaker"
    static let description = IntentDescription(
        "Permanently removes one pair of sneakers from the closet. Only use it when the person clearly asks to delete or remove a specific pair."
    )

    @Parameter(
        title: "Sneaker",
        description: "The one pair to remove. When the person says 'this one', use the sneaker they are looking at."
    )
    var sneaker: SneakerEntity

    @Dependency private var store: SneakerStore

    // MARK: - Perform

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let current = store.sneaker(id: sneaker.id) else {
            throw SneakerIntentError.notFound
        }

        try await requestConfirmation(
            actionName: .do,
            dialog: "Delete the \(current.fullName) from your closet? This can't be undone."
        )

        store.remove(ids: [current.id])
        return .result(dialog: "Deleted the \(current.name).")
    }
}
