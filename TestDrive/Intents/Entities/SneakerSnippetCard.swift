//
//  SneakerSnippetCard.swift
//  TestDrive
//

import AppIntents
import SFSymbols
import SwiftUI

/// The card Siri shows for a sneaker.
///
/// The system renders snippets ahead of time into a static archive, so the view is built
/// only from values already on the entity. The favorite button runs
/// `SetSneakerFavoriteIntent`; Siri then re-renders the card with the entity the intent
/// returns, so the heart updates without opening the app.
struct SneakerSnippetCard: View {
    private let sneaker: SneakerEntity
    private let family: CardSnippetFamily

    // MARK: - Initializer

    /// Creates a card.
    /// - Parameters:
    ///   - sneaker: The sneaker to show.
    ///   - family: How much room the system is giving the card.
    init(sneaker: SneakerEntity, family: CardSnippetFamily) {
        self.sneaker = sneaker
        self.family = family
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(symbol: .shoeFill)
                    .foregroundStyle(.tint)

                VStack(alignment: .leading) {
                    Text(sneaker.name)
                        .font(.headline)
                        .lineLimit(1)
                    Text(sneaker.brand.displayName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                FavoriteButton
            }

            if family != .compact {
                PriceRow
            }
        }
        .containerBackground(.fill.tertiary, for: .cardSnippet)
    }

    // MARK: - Private Views

    private var FavoriteButton: some View {
        Button(
            sneaker.isFavorite ? "Remove Favorite" : "Add Favorite",
            symbol: sneaker.isFavorite ? .heartFill : .heart,
            intent: toggleFavoriteIntent
        )
        .labelStyle(.iconOnly)
        .buttonStyle(.plain)
        .foregroundStyle(sneaker.isFavorite ? Color.red : Color.secondary)
    }

    private var PriceRow: some View {
        HStack(spacing: 8) {
            Text(sneaker.price.formatted(.currency(code: "USD")))
                .font(.title3.bold())

            if sneaker.isOnSale {
                Text(sneaker.typicalPrice.formatted(.currency(code: "USD")))
                    .strikethrough()
                    .foregroundStyle(.secondary)
                Label("On Sale", symbol: .tagFill)
                    .font(.caption.bold())
                    .foregroundStyle(.green)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Private Helpers

    private var toggleFavoriteIntent: SetSneakerFavoriteIntent {
        SetSneakerFavoriteIntent(sneaker: sneaker, isFavorite: !sneaker.isFavorite)
    }
}
