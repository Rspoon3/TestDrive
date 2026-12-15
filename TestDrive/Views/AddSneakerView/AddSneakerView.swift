//
//  AddSneakerView.swift
//  TestDrive
//

import SwiftUI

/// A form for adding a pair of sneakers by hand.
struct AddSneakerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: AddSneakerViewModel

    // MARK: - Initializer

    /// Creates the add screen.
    /// - Parameter store: The closet's data.
    init(store: SneakerStore) {
        _viewModel = State(initialValue: AddSneakerViewModel(store: store))
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name (for example, Air Max 90)", text: $viewModel.name)

                Picker("Brand", selection: $viewModel.brand) {
                    ForEach(SneakerBrand.allCases, id: \.self) { brand in
                        Text(brand.displayName).tag(brand)
                    }
                }

                TextField("Price", value: $viewModel.price, format: .currency(code: "USD"))
                    .keyboardType(.decimalPad)
                TextField("Usual price", value: $viewModel.typicalPrice, format: .currency(code: "USD"))
                    .keyboardType(.decimalPad)
            }
            .navigationTitle("Add Sneaker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        viewModel.save()
                        dismiss()
                    }
                    .disabled(!viewModel.canSave)
                }
            }
        }
    }
}

#Preview {
    AddSneakerView(store: SneakerStore(defaults: UserDefaults(suiteName: "preview.add")!))
}
