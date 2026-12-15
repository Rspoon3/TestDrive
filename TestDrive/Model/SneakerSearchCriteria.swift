//
//  SneakerSearchCriteria.swift
//  TestDrive
//

import Foundation

/// The filters the closet applies when searching for sneakers.
///
/// Both the UI and Siri's `SneakerSearch` entity translate into this type, so the
/// search rules live in one place.
struct SneakerSearchCriteria: Equatable, Sendable {
    /// Words to match against the brand and model name. `nil` matches everything.
    var text: String?

    /// Only match these brands. An empty set matches every brand.
    var brands: Set<SneakerBrand> = []

    /// Only match sneakers at or below this price in US dollars. `nil` means no limit.
    var maxPrice: Double?

    /// Only match sneakers priced below their typical price.
    var onSaleOnly = false

    /// Only match favorites.
    var favoritesOnly = false
}
