//
//  SneakerListViewModel.swift
//  TestDrive
//

import AppIntents
import Foundation
import Observation

/// Drives `SneakerListView`: filtering, favoriting and the Siri prompt suggestions.
@MainActor
@Observable
final class SneakerListViewModel {
    /// The closet's data.
    let store: SneakerStore

    /// The navigation state shared with App Intents.
    let navigator: SneakerNavigator

    /// Text typed into the search field.
    var searchText = ""

    /// Whether the list shows only favorites.
    var showsFavoritesOnly = false

    /// Whether the add-sneaker sheet is presented.
    var isShowingAddSheet = false

    // MARK: - Initializer

    /// Creates a view model.
    /// - Parameters:
    ///   - store: The closet's data.
    ///   - navigator: The navigation state shared with App Intents.
    init(store: SneakerStore, navigator: SneakerNavigator) {
        self.store = store
        self.navigator = navigator
    }

    // MARK: - Public Helpers

    /// The sneakers that match the search text and the favorites filter.
    var sneakers: [Sneaker] {
        store.search(
            SneakerSearchCriteria(
                text: searchText.isEmpty ? nil : searchText,
                favoritesOnly: showsFavoritesOnly
            )
        )
    }

    /// Example requests to show people, written the way they'd say them to Siri.
    var siriPrompts: [String] {
        let app = appName
        return [
            "Are the sneakers I liked in \(app) on sale?",
            "Find Nike sneakers under $120 in \(app)",
            "Add Adidas Samba for $100 in \(app)",
            "Delete the Dunk Low from \(app)",
            "Send my favorite sneakers to my partner in Messages",
            "Is this a good deal?"
        ]
    }

    /// Toggles a sneaker's favorite state and tells the system about it.
    /// - Parameter sneaker: The sneaker the person tapped.
    func toggleFavorite(_ sneaker: Sneaker) {
        let isFavorite = !sneaker.isFavorite
        store.setFavorite(id: sneaker.id, isFavorite: isFavorite)

        // Donate what the person did in the UI so Siri learns their habits. Don't donate
        // intents the system ran for Siri; it already records those.
        SetSneakerFavoriteIntent(sneaker: SneakerEntity(sneaker), isFavorite: isFavorite).donate()
    }

    /// Removes a sneaker from the closet.
    /// - Parameter sneaker: The sneaker the person swiped to delete.
    func delete(_ sneaker: Sneaker) {
        store.remove(ids: [sneaker.id])
    }

    // MARK: - Private Helpers

    private var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String
            ?? "the app"
    }
}
