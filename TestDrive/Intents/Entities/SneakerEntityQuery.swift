//
//  SneakerEntityQuery.swift
//  TestDrive
//

import AppIntents
import CoreSpotlight

/// Resolves sneaker entities for Siri, Spotlight and Shortcuts.
///
/// - `entities(for:)` is mandatory: it turns identifiers back into entities.
/// - `entities(matching:)` lets the system search by free text.
/// - `suggestedEntities()` feeds pickers in Shortcuts.
/// - The `IndexedEntityQuery` methods let the system ask for a re-index of Spotlight.
struct SneakerEntityQuery: EntityStringQuery, IndexedEntityQuery {
    @Dependency private var store: SneakerStore

    // MARK: - EntityQuery

    /// Looks up sneakers by identifier. The system calls this to turn a saved or Spotlight
    /// reference back into an entity, so it's the one query method every entity must implement.
    /// - Parameter identifiers: The identifiers to resolve.
    /// - Returns: The matching sneakers. Identifiers for sneakers that no longer exist are skipped.
    func entities(for identifiers: [UUID]) async throws -> [SneakerEntity] {
        await store.sneakers(ids: identifiers).map(SneakerEntity.init)
    }

    /// Offers sneakers to show first when the system presents a picker, such as in Shortcuts.
    /// - Returns: The sneakers the person has marked as favorites.
    func suggestedEntities() async throws -> [SneakerEntity] {
        await store.search(SneakerSearchCriteria(favoritesOnly: true)).map(SneakerEntity.init)
    }

    // MARK: - EntityStringQuery

    /// Finds sneakers that match text the person typed or said.
    /// - Parameter string: The words to look for in the brand and model name.
    /// - Returns: The sneakers whose brand and model name contain the text, ignoring case.
    func entities(matching string: String) async throws -> [SneakerEntity] {
        await store.search(SneakerSearchCriteria(text: string)).map(SneakerEntity.init)
    }

    // MARK: - IndexedEntityQuery

    /// Re-donates every sneaker to Spotlight. The system calls this when it needs the whole
    /// index rebuilt, for example after the index is reset.
    /// - Parameter indexDescription: Describes the index the system wants rebuilt.
    func reindexAllEntities(indexDescription: CSSearchableIndexDescription) async throws {
        await SneakerSpotlightIndexer.index(store.sneakers)
    }

    /// Re-donates specific sneakers to Spotlight. The system calls this when only some
    /// entries in the index need to be refreshed.
    /// - Parameters:
    ///   - identifiers: The identifiers of the sneakers to re-index.
    ///   - indexDescription: Describes the index the system wants updated.
    func reindexEntities(for identifiers: [UUID], indexDescription: CSSearchableIndexDescription) async throws {
        await SneakerSpotlightIndexer.index(store.sneakers(ids: identifiers))
    }
}
