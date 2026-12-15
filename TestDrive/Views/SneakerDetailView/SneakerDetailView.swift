//
//  SneakerDetailView.swift
//  TestDrive
//

import AppIntents
import SFSymbols
import SwiftUI

/// One sneaker, in full.
///
/// The view is annotated with the sneaker's entity identifier. That is what lets someone say
/// "favorite this one" or "is this a good deal?" without naming the sneaker.
struct SneakerDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: SneakerDetailViewModel

    // MARK: - Initializer

    /// Creates a detail screen.
    /// - Parameters:
    ///   - sneakerID: The sneaker to show.
    ///   - store: The closet's data.
    init(sneakerID: Sneaker.ID, store: SneakerStore) {
        _viewModel = State(initialValue: SneakerDetailViewModel(sneakerID: sneakerID, store: store))
    }

    // MARK: - Body

    var body: some View {
        Group {
            if let sneaker = viewModel.sneaker {
                Content(sneaker)
            } else {
                ContentUnavailableView("Sneaker Not Found", symbol: .shoe)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .appEntityIdentifier(viewModel.entityIdentifier)
    }

    // MARK: - Private Views

    private func Content(_ sneaker: Sneaker) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(sneaker.name)
                        .font(.largeTitle.bold())
                    Text(sneaker.brand.displayName)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section("Price") {
                LabeledContent("Now", value: sneaker.price.formatted(.currency(code: "USD")))
                LabeledContent("Usually", value: sneaker.typicalPrice.formatted(.currency(code: "USD")))
                Label(viewModel.dealSummary, symbol: sneaker.isOnSale ? .tagFill : .equal)
                    .foregroundStyle(sneaker.isOnSale ? Color.green : Color.secondary)
            }

            if !sneaker.notes.isEmpty {
                Section("Notes") {
                    Text(sneaker.notes)
                }
            }

            Section {
                Button(
                    sneaker.isFavorite ? "Remove from Favorites" : "Add to Favorites",
                    symbol: sneaker.isFavorite ? .heartFill : .heart
                ) {
                    viewModel.toggleFavorite()
                }

                Button("Delete Sneaker", symbol: .trash, role: .destructive) {
                    viewModel.isConfirmingDelete = true
                }
                .confirmationDialog(
                    "Delete the \(sneaker.name)?",
                    isPresented: $viewModel.isConfirmingDelete,
                    titleVisibility: .visible
                ) {
                    Button("Delete", role: .destructive) {
                        viewModel.delete()
                        dismiss()
                    }
                } message: {
                    Text("This can't be undone.")
                }
            }
        }
    }
}

#Preview {
    let store = SneakerStore(defaults: UserDefaults(suiteName: "preview.detail")!)
    NavigationStack {
        SneakerDetailView(sneakerID: store.sneakers[0].id, store: store)
    }
}
