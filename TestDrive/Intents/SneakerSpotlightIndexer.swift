//
//  SneakerSpotlightIndexer.swift
//  TestDrive
//

import AppIntents
import CoreSpotlight
import OSLog

/// Donates sneakers to Spotlight's semantic index.
///
/// Siri finds app content through Spotlight, even when a request describes it vaguely, so a
/// sneaker that isn't indexed is invisible to "the sneakers I liked". Entities are indexed
/// in a named index, as Apple recommends for production code; the default index is for
/// prototyping only.
enum SneakerSpotlightIndexer {
    private static let logger = Logger(subsystem: "com.rspoon3.TestDrive", category: "Spotlight")
    private static let indexName = "SneakerCloset"

    // MARK: - Public Helpers

    /// Adds or updates sneakers in the Spotlight index. Indexing an entity whose identifier
    /// is already present updates the existing entry.
    /// - Parameter sneakers: The sneakers to index.
    static func index(_ sneakers: [Sneaker]) async {
        do {
            try await CSSearchableIndex(name: indexName).indexAppEntities(sneakers.map(SneakerEntity.init))
        } catch {
            logger.error("Failed to index sneakers: \(error.localizedDescription)")
        }
    }

    /// Removes sneakers from the Spotlight index, so Siri stops finding pairs that no longer exist.
    /// - Parameter ids: The identifiers of the removed sneakers.
    static func remove(ids: [Sneaker.ID]) async {
        do {
            try await CSSearchableIndex(name: indexName).deleteAppEntities(identifiedBy: ids, ofType: SneakerEntity.self)
        } catch {
            logger.error("Failed to remove sneakers from the index: \(error.localizedDescription)")
        }
    }
}
