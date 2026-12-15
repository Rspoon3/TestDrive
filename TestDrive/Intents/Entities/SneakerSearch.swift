//
//  SneakerSearch.swift
//  TestDrive
//

import AppIntents

/// A search Siri builds straight from what the person said.
///
/// Because the entity is generable, Siri's model fills in the properties from the request
/// ("Nike sneakers under $120 that are on sale") and passes the result to the tool. The app
/// never has to look anything up to create it. Every property is a plain value, an
/// `AppEnum`, or an array of one, which is what generable entities require, so "no filter"
/// is expressed with an empty value rather than `nil`.
@AppEntity(.generable)
struct SneakerSearch: TransientAppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sneaker Search"

    @Property(
        title: "Name",
        description: "Words from the sneaker's model name, for example 'Air Max'. Leave empty to match any name."
    )
    var text: String

    @Property(
        title: "Brands",
        description: "Only match these brands. Leave empty to match every brand."
    )
    var brands: [SneakerBrand]

    @Property(
        title: "Maximum Price",
        description: "The most the person wants to pay, in US dollars. Use 0 when they gave no price limit."
    )
    var maxPrice: Double

    @Property(
        title: "On Sale Only",
        description: "True when the person only wants sneakers priced below their typical price."
    )
    var onSaleOnly: Bool

    @Property(
        title: "Favorites Only",
        description: "True when the person refers to sneakers they liked, loved, favorited or saved."
    )
    var favoritesOnly: Bool

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "Sneaker Search")
    }

    // MARK: - Initializer

    init() {}

    // MARK: - Public Helpers

    /// The search rules this entity describes, in the form the store understands.
    var criteria: SneakerSearchCriteria {
        SneakerSearchCriteria(
            text: text.isEmpty ? nil : text,
            brands: Set(brands),
            maxPrice: maxPrice > 0 ? maxPrice : nil,
            onSaleOnly: onSaleOnly,
            favoritesOnly: favoritesOnly
        )
    }
}
