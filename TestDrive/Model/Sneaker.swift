//
//  Sneaker.swift
//  TestDrive
//

import Foundation

/// A pair of sneakers in the closet.
struct Sneaker: Identifiable, Codable, Hashable, Sendable {
    /// A stable identifier. Siri and Spotlight persist it, so it must never change.
    var id: UUID

    /// The model name, without the brand. For example, "Air Max 90".
    var name: String

    /// The brand that makes the sneaker.
    var brand: SneakerBrand

    /// The current price in US dollars.
    var price: Double

    /// The price the sneaker usually sells for, in US dollars.
    var typicalPrice: Double

    /// What the owner paid in US dollars, if they bought a pair. Sensitive.
    var paidPrice: Double?

    /// Free-form notes. Private to the app, never shown to Siri.
    var notes: String

    /// Whether the person marked the sneaker as a favorite.
    var isFavorite: Bool

    // MARK: - Initializer

    /// Creates a sneaker.
    /// - Parameters:
    ///   - id: The stable identifier. Defaults to a new one.
    ///   - name: The model name, without the brand.
    ///   - brand: The brand that makes the sneaker.
    ///   - price: The current price in US dollars.
    ///   - typicalPrice: The usual price in US dollars. Defaults to `price`.
    ///   - paidPrice: What the owner paid, if they bought a pair.
    ///   - notes: Private notes.
    ///   - isFavorite: Whether the sneaker is a favorite.
    init(
        id: UUID = UUID(),
        name: String,
        brand: SneakerBrand,
        price: Double,
        typicalPrice: Double? = nil,
        paidPrice: Double? = nil,
        notes: String = "",
        isFavorite: Bool = false
    ) {
        self.id = id
        self.name = name
        self.brand = brand
        self.price = price
        self.typicalPrice = typicalPrice ?? price
        self.paidPrice = paidPrice
        self.notes = notes
        self.isFavorite = isFavorite
    }

    // MARK: - Public Helpers

    /// Whether the current price is below the typical price.
    var isOnSale: Bool {
        price < typicalPrice
    }

    /// How many dollars below the typical price the sneaker is. Zero when it isn't on sale.
    var savings: Double {
        max(typicalPrice - price, 0)
    }

    /// The brand and model together, the way people say it. For example, "Nike Air Max 90".
    var fullName: String {
        "\(brand.displayName) \(name)"
    }
}
