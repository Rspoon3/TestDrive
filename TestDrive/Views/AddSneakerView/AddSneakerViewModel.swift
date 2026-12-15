//
//  AddSneakerViewModel.swift
//  TestDrive
//

import AppIntents
import Foundation
import Observation

/// Drives `AddSneakerView`.
@MainActor
@Observable
final class AddSneakerViewModel {
    private let store: SneakerStore

    /// The model name the person is typing.
    var name = ""

    /// The selected brand.
    var brand = SneakerBrand.nike

    /// The current price the person is typing, in US dollars.
    var price: Double?

    /// The usual price the person is typing, in US dollars.
    var typicalPrice: Double?

    // MARK: - Initializer

    /// Creates a view model.
    /// - Parameter store: The closet's data.
    init(store: SneakerStore) {
        self.store = store
    }

    // MARK: - Public Helpers

    /// Whether there is enough information to save.
    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && price != nil
    }

    /// Saves the sneaker and donates the matching intent.
    func save() {
        guard let price else {
            return
        }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        store.add(name: trimmedName, brand: brand, price: price, typicalPrice: typicalPrice)

        AddSneakerIntent(name: trimmedName, brand: brand, price: price, typicalPrice: typicalPrice).donate()
    }
}
