//
//  SneakerEntity.swift
//  TestDrive
//

import AppIntents
import CoreSpotlight
import SFSymbols

/// A pair of sneakers, as Siri, Spotlight and Shortcuts see them.
///
/// Every `@Property` carries a `title` and a `description`. Siri's model reads them to
/// understand the content, match it to a request, and quote it back in a reply.
struct SneakerEntity: IndexedEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sneaker"
    static let defaultQuery = SneakerEntityQuery()

    var id: UUID

    @Property(
        title: "Name",
        description: "The model name without the brand, for example 'Air Max 90'.",
        indexingKey: \.displayName
    )
    var name: String

    @Property(
        title: "Brand",
        description: "The company that makes the sneaker."
    )
    var brand: SneakerBrand

    @Property(
        title: "Price",
        description: "The current price in US dollars."
    )
    var price: Double

    @Property(
        title: "Typical Price",
        description: "The price the sneaker usually sells for, in US dollars. Compare it with the current price to tell whether it is on sale."
    )
    var typicalPrice: Double

    @Property(
        title: "On Sale",
        description: "True when the current price is below the typical price."
    )
    var isOnSale: Bool

    @Property(
        title: "Favorite",
        description: "True when the person marked the sneaker as a favorite, liked it, or loves it."
    )
    var isFavorite: Bool

    /// Sensitive, so Siri asks the person to authenticate before it reads the value aloud.
    @Property(
        title: "Paid Price",
        description: "What the person paid for the sneaker in US dollars. Empty when they haven't bought a pair.",
        authenticationPolicy: .requiresLocalDeviceAuthentication
    )
    var paidPrice: Double?

    /// Visible only to the app and its extensions. Siri and Shortcuts never see it.
    @Property(
        title: "Notes",
        description: "Private notes about the sneaker.",
        visibility: .internal
    )
    var notes: String

    // MARK: - Initializer

    /// Creates an entity from a model value.
    /// - Parameter sneaker: The sneaker to represent.
    init(_ sneaker: Sneaker) {
        id = sneaker.id
        name = sneaker.name
        brand = sneaker.brand
        price = sneaker.price
        typicalPrice = sneaker.typicalPrice
        isOnSale = sneaker.isOnSale
        isFavorite = sneaker.isFavorite
        paidPrice = sneaker.paidPrice
        notes = sneaker.notes
    }

    // MARK: - Display

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            subtitle: "\(brand.displayName) · \(price.formatted(.currency(code: "USD")))",
            image: DisplayRepresentation.Image(systemName: SFSymbol.shoeFill.title)
        )
    }

    // MARK: - Public Helpers

    /// The text another app receives when Siri passes this sneaker along. For example,
    /// "Send my favorite sneakers to my partner in Messages".
    var shareText: String {
        let priceText = price.formatted(.currency(code: "USD"))
        let saleText = isOnSale ? " (on sale, usually \(typicalPrice.formatted(.currency(code: "USD"))))" : ""
        return "\(brand.displayName) \(name) – \(priceText)\(saleText)"
    }
}
