//
//  SneakerStoreTests.swift
//  TestDriveTests
//

import Foundation
import Testing
@testable import TestDrive

@MainActor
struct SneakerStoreTests {
    private let defaults: UserDefaults

    init() {
        let suiteName = "SneakerStoreTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func makeStore() -> SneakerStore {
        SneakerStore(defaults: defaults)
    }

    @Test func seedsSampleSneakersWhenEmpty() {
        #expect(makeStore().sneakers.count == 5)
    }

    @Test func doesNotSeedWhenDisabled() {
        #expect(SneakerStore(defaults: defaults, seedIfEmpty: false).sneakers.isEmpty)
    }

    @Test func searchByFavoritesOnly() {
        let results = makeStore().search(SneakerSearchCriteria(favoritesOnly: true))
        #expect(results.count == 3)
        #expect(results.allSatisfy(\.isFavorite))
    }

    @Test func searchByOnSaleOnly() {
        let results = makeStore().search(SneakerSearchCriteria(onSaleOnly: true))
        #expect(results.allSatisfy(\.isOnSale))
        #expect(results.count == 3)
    }

    @Test func searchByBrandAndMaxPrice() {
        let results = makeStore().search(SneakerSearchCriteria(brands: [.nike], maxPrice: 110))
        #expect(results.map(\.name) == ["Air Max 90"])
    }

    @Test func searchTextMatchesBrandAndModel() {
        let store = makeStore()
        #expect(store.search(SneakerSearchCriteria(text: "nike air")).map(\.name) == ["Air Max 90"])
        #expect(store.search(SneakerSearchCriteria(text: "kayano")).count == 1)
        #expect(store.search(SneakerSearchCriteria(text: "no such shoe")).isEmpty)
    }

    @Test func criteriaCombineWithAnd() {
        let results = makeStore().search(
            SneakerSearchCriteria(brands: [.nike], onSaleOnly: true, favoritesOnly: true)
        )
        #expect(results.map(\.name) == ["Air Max 90"])
    }

    @Test func addPersistsAndNotifies() {
        let store = makeStore()
        var notifiedCount: Int?
        store.didChange = { notifiedCount = $0.count }

        let added = store.add(name: "Samba", brand: .adidas, price: 100, typicalPrice: 100)

        #expect(notifiedCount == 6)
        #expect(makeStore().sneaker(id: added.id)?.name == "Samba")
    }

    @Test func addDefaultsTypicalPriceToPrice() {
        let added = makeStore().add(name: "Samba", brand: .adidas, price: 100)
        #expect(added.typicalPrice == 100)
        #expect(!added.isOnSale)
    }

    @Test func setFavoriteUpdatesAndPersists() throws {
        let store = makeStore()
        let id = try #require(store.sneakers.first { !$0.isFavorite }?.id)

        let updated = store.setFavorite(id: id, isFavorite: true)

        #expect(updated?.isFavorite == true)
        #expect(makeStore().sneaker(id: id)?.isFavorite == true)
    }

    @Test func setFavoriteReturnsNilForUnknownSneaker() {
        #expect(makeStore().setFavorite(id: UUID(), isFavorite: true) == nil)
    }

    @Test func sneakersForIdentifiersKeepsOrderAndSkipsUnknown() {
        let store = makeStore()
        let ids = [store.sneakers[2].id, UUID(), store.sneakers[0].id]
        #expect(store.sneakers(ids: ids).map(\.id) == [store.sneakers[2].id, store.sneakers[0].id])
    }

    @Test func removeDeletesPersistsAndNotifies() {
        let store = makeStore()
        let target = store.sneakers[1]
        var removedIDs: [Sneaker.ID] = []
        store.didRemove = { removedIDs = $0 }

        let removed = store.remove(ids: [target.id, UUID()])

        #expect(removed.map(\.id) == [target.id])
        #expect(removedIDs == [target.id])
        #expect(makeStore().sneaker(id: target.id) == nil)
        #expect(makeStore().sneakers.count == 4)
    }

    @Test func removeIgnoresUnknownIdentifiers() {
        let store = makeStore()
        var notified = false
        store.didRemove = { _ in notified = true }

        #expect(store.remove(ids: [UUID()]).isEmpty)
        #expect(!notified)
        #expect(store.sneakers.count == 5)
    }

    @Test func savingsAreZeroWhenNotOnSale() {
        let sneaker = Sneaker(name: "Test", brand: .other, price: 100, typicalPrice: 100)
        #expect(sneaker.savings == 0)
        #expect(Sneaker(name: "Test", brand: .other, price: 80, typicalPrice: 100).savings == 20)
    }
}
