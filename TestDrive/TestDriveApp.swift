//
//  TestDriveApp.swift
//  TestDrive
//
//  Created by Ricky Witherspoon on 10/26/25.
//

import AppIntents
import SwiftUI

@main
struct TestDriveApp: App {
    @State private var store: SneakerStore
    @State private var navigator: SneakerNavigator

    // MARK: - Initializer

    init() {
        let store = SneakerStore()
        let navigator = SneakerNavigator()

        // Keep Spotlight in step with every change so Siri always finds current content.
        store.didChange = { sneakers in
            Task {
                await SneakerSpotlightIndexer.index(sneakers)
            }
        }

        store.didRemove = { ids in
            Task {
                await SneakerSpotlightIndexer.remove(ids: ids)
            }
        }

        // Register what the intents and entity queries inject with `@Dependency`. This has
        // to happen at launch: the system may start the app in the background to run an
        // intent before any view exists.
        AppDependencyManager.shared.add(dependency: store)
        AppDependencyManager.shared.add(dependency: navigator)

        _store = State(initialValue: store)
        _navigator = State(initialValue: navigator)
    }

    // MARK: - Body

    var body: some Scene {
        WindowGroup {
            SneakerListView(store: store, navigator: navigator)
        }
    }
}
