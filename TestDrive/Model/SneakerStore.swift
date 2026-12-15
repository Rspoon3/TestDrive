//
//  SneakerStore.swift
//  TestDrive
//

import Foundation
import Observation

/// The source of truth for the sneakers in the closet.
///
/// The store is `@MainActor` and therefore `Sendable`, so it can be registered with
/// `AppDependencyManager` and injected into app intents and entity queries with
/// `@Dependency`. It persists to `UserDefaults` as JSON.
@MainActor
@Observable
final class SneakerStore {
    /// Every sneaker in the closet, in insertion order.
    private(set) var sneakers: [Sneaker]

    /// Called after every change with the full list. The app uses it to re-index Spotlight.
    var didChange: (@MainActor ([Sneaker]) -> Void)?

    /// Called with the identifiers of removed sneakers. The app uses it to drop them from Spotlight.
    var didRemove: (@MainActor ([Sneaker.ID]) -> Void)?

    private let defaults: UserDefaults
    private let storageKey = "sneakers.v1"

    // MARK: - Initializer

    /// Creates a store.
    /// - Parameters:
    ///   - defaults: Where to persist the sneakers.
    ///   - seedIfEmpty: Whether to fill an empty closet with sample sneakers.
    init(defaults: UserDefaults = .standard, seedIfEmpty: Bool = true) {
        self.defaults = defaults

        if
            let data = defaults.data(forKey: storageKey),
            let saved = try? JSONDecoder().decode([Sneaker].self, from: data)
        {
            sneakers = saved
        } else {
            sneakers = seedIfEmpty ? Self.sampleSneakers : []
        }
    }

    // MARK: - Public Helpers

    /// Looks up a single sneaker.
    /// - Parameter id: The sneaker's identifier.
    /// - Returns: The sneaker, or `nil` if it no longer exists.
    func sneaker(id: Sneaker.ID) -> Sneaker? {
        sneakers.first { $0.id == id }
    }

    /// Looks up several sneakers, keeping the order of the identifiers.
    /// - Parameter ids: The identifiers to look up. Unknown identifiers are skipped.
    /// - Returns: The matching sneakers.
    func sneakers(ids: [Sneaker.ID]) -> [Sneaker] {
        ids.compactMap { sneaker(id: $0) }
    }

    /// Finds the sneakers that match every filter in `criteria`.
    /// - Parameter criteria: The filters to apply.
    /// - Returns: The matching sneakers, in closet order.
    func search(_ criteria: SneakerSearchCriteria) -> [Sneaker] {
        sneakers.filter { sneaker in
            if let text = criteria.text, !text.isEmpty, !sneaker.fullName.localizedCaseInsensitiveContains(text) {
                return false
            }
            if !criteria.brands.isEmpty, !criteria.brands.contains(sneaker.brand) {
                return false
            }
            if let maxPrice = criteria.maxPrice, sneaker.price > maxPrice {
                return false
            }
            if criteria.onSaleOnly, !sneaker.isOnSale {
                return false
            }
            if criteria.favoritesOnly, !sneaker.isFavorite {
                return false
            }
            return true
        }
    }

    /// Adds a sneaker to the closet.
    /// - Parameters:
    ///   - name: The model name, without the brand.
    ///   - brand: The brand that makes the sneaker.
    ///   - price: The current price in US dollars.
    ///   - typicalPrice: The usual price in US dollars. Defaults to `price`.
    /// - Returns: The sneaker that was added.
    @discardableResult
    func add(name: String, brand: SneakerBrand, price: Double, typicalPrice: Double? = nil) -> Sneaker {
        let sneaker = Sneaker(name: name, brand: brand, price: price, typicalPrice: typicalPrice)
        sneakers.append(sneaker)
        save()
        return sneaker
    }

    /// Marks a sneaker as a favorite, or removes the mark.
    /// - Parameters:
    ///   - id: The sneaker's identifier.
    ///   - isFavorite: Whether the sneaker should be a favorite.
    /// - Returns: The updated sneaker, or `nil` if it doesn't exist.
    @discardableResult
    func setFavorite(id: Sneaker.ID, isFavorite: Bool) -> Sneaker? {
        guard let index = sneakers.firstIndex(where: { $0.id == id }) else {
            return nil
        }
        sneakers[index].isFavorite = isFavorite
        save()
        return sneakers[index]
    }

    /// Removes sneakers from the closet.
    /// - Parameter ids: The identifiers of the sneakers to remove. Unknown identifiers are ignored.
    /// - Returns: The sneakers that were removed.
    @discardableResult
    func remove(ids: [Sneaker.ID]) -> [Sneaker] {
        let removed = sneakers.filter { ids.contains($0.id) }
        guard !removed.isEmpty else {
            return []
        }
        sneakers.removeAll { ids.contains($0.id) }
        save()
        didRemove?(removed.map(\.id))
        return removed
    }

    // MARK: - Private Helpers

    private func save() {
        if let data = try? JSONEncoder().encode(sneakers) {
            defaults.set(data, forKey: storageKey)
        }
        didChange?(sneakers)
    }

    private static let sampleSneakers: [Sneaker] = [
        Sneaker(name: "Air Max 90", brand: .nike, price: 109.99, typicalPrice: 129.99, paidPrice: 109.99, notes: "Size 10.5", isFavorite: true),
        Sneaker(name: "Ultraboost Light", brand: .adidas, price: 159.99, typicalPrice: 189.99, isFavorite: true),
        Sneaker(name: "990v6", brand: .newBalance, price: 199.99, typicalPrice: 199.99),
        Sneaker(name: "Gel-Kayano 14", brand: .asics, price: 119.99, typicalPrice: 149.99, isFavorite: true),
        Sneaker(name: "Dunk Low", brand: .nike, price: 115, typicalPrice: 115)
    ]
}
