//
//  SneakerDetailViewModel.swift
//  TestDrive
//

import AppIntents
import Foundation
import Observation

/// Drives `SneakerDetailView`.
@MainActor
@Observable
final class SneakerDetailViewModel {
    private let sneakerID: Sneaker.ID
    private let store: SneakerStore

    // MARK: - Initializer

    /// Creates a view model.
    /// - Parameters:
    ///   - sneakerID: The sneaker to show.
    ///   - store: The closet's data.
    init(sneakerID: Sneaker.ID, store: SneakerStore) {
        self.sneakerID = sneakerID
        self.store = store
    }

    // MARK: - Public Helpers

    /// The sneaker being shown, or `nil` if it no longer exists.
    var sneaker: Sneaker? {
        store.sneaker(id: sneakerID)
    }

    /// The identifier that ties this screen to a `SneakerEntity` for Siri's onscreen context.
    var entityIdentifier: EntityIdentifier {
        EntityIdentifier(for: SneakerEntity.self, identifier: sneakerID)
    }

    /// One line describing how the price compares with the usual price.
    var dealSummary: String {
        guard let sneaker else {
            return ""
        }
        guard sneaker.isOnSale else {
            return "At its usual price."
        }
        return "\(sneaker.savings.formatted(.currency(code: "USD"))) below its usual price."
    }

    /// Whether the delete confirmation is showing.
    var isConfirmingDelete = false

    /// Removes the sneaker from the closet.
    func delete() {
        store.remove(ids: [sneakerID])
    }

    /// Toggles the favorite state and tells the system about it.
    func toggleFavorite() {
        guard let sneaker else {
            return
        }
        let isFavorite = !sneaker.isFavorite
        store.setFavorite(id: sneaker.id, isFavorite: isFavorite)
        SetSneakerFavoriteIntent(sneaker: SneakerEntity(sneaker), isFavorite: isFavorite).donate()
    }
}
