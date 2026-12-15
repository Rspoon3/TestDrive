//
//  SneakerListView.swift
//  TestDrive
//

import AppIntents
import SFSymbols
import SwiftUI

/// The closet: every sneaker, a search field, a favorites filter, and a few things to try
/// saying to Siri.
struct SneakerListView: View {
    @State private var viewModel: SneakerListViewModel

    // MARK: - Initializer

    /// Creates the closet screen.
    /// - Parameters:
    ///   - store: The closet's data.
    ///   - navigator: The navigation state shared with App Intents.
    init(store: SneakerStore, navigator: SneakerNavigator) {
        _viewModel = State(initialValue: SneakerListViewModel(store: store, navigator: navigator))
    }

    // MARK: - Body

    var body: some View {
        @Bindable var navigator = viewModel.navigator

        NavigationStack(path: $navigator.path) {
            List {
                Section {
                    ForEach(viewModel.sneakers) { sneaker in
                        SneakerRow(sneaker)
                    }
                }

                Section("Try asking Siri") {
                    ForEach(viewModel.siriPrompts, id: \.self) { prompt in
                        Label(prompt, symbol: .waveform)
                            .font(.subheadline)
                    }
                }
            }
            .navigationTitle("Sneaker Closet")
            .searchable(text: $viewModel.searchText)
            .navigationDestination(for: Sneaker.ID.self) { id in
                SneakerDetailView(sneakerID: id, store: viewModel.store)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Toggle(isOn: $viewModel.showsFavoritesOnly) {
                        Label("Favorites", symbol: .heart)
                    }
                    .toggleStyle(.button)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add Sneaker", symbol: .plus) {
                        viewModel.isShowingAddSheet = true
                    }
                }
            }
            .sheet(isPresented: $viewModel.isShowingAddSheet) {
                AddSneakerView(store: viewModel.store)
            }
            .task {
                // Hand the closet to Spotlight so Siri can find it.
                await SneakerSpotlightIndexer.index(viewModel.store.sneakers)
            }
        }
    }

    // MARK: - Private Views

    private func SneakerRow(_ sneaker: Sneaker) -> some View {
        HStack {
            NavigationLink(value: sneaker.id) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(sneaker.name)
                        .font(.headline)
                    Text(sneaker.brand.displayName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(sneaker.price.formatted(.currency(code: "USD")))
                    if sneaker.isOnSale {
                        Label("Sale", symbol: .tagFill)
                            .font(.caption.bold())
                            .foregroundStyle(.green)
                    }
                }
            }

            Button {
                viewModel.toggleFavorite(sneaker)
            } label: {
                Image(symbol: sneaker.isFavorite ? .heartFill : .heart)
                    .foregroundStyle(sneaker.isFavorite ? Color.red : Color.secondary)
            }
            .buttonStyle(.plain)
        }
        .swipeActions(edge: .trailing) {
            Button("Delete", symbol: .trash, role: .destructive) {
                viewModel.delete(sneaker)
            }
        }
        // Tell Siri which sneaker this row shows, so "favorite the second one" resolves.
        .appEntityIdentifier(EntityIdentifier(for: SneakerEntity.self, identifier: sneaker.id))
    }
}

#Preview {
    SneakerListView(
        store: SneakerStore(defaults: UserDefaults(suiteName: "preview.list")!),
        navigator: SneakerNavigator()
    )
}
