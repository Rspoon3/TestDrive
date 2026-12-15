//
//  AddSneakerIntent.swift
//  TestDrive
//

import AppIntents

/// A tool Siri calls to add a pair of sneakers to the closet.
///
/// Siri can fill the parameters from one sentence ("Add Nike Air Max 90, $110, usually
/// $130"). When something is missing, the `add-sneaker` app skill tells Siri how to ask.
@AppIntent(.tool)
struct AddSneakerIntent: AppIntent {
    static let title: LocalizedStringResource = "Add Sneaker"
    static let description = IntentDescription("Adds a pair of sneakers to the closet.")

    @Parameter(
        title: "Name",
        description: "The model name without the brand, for example 'Air Max 90'."
    )
    var name: String

    @Parameter(
        title: "Brand",
        description: "The company that makes the sneaker."
    )
    var brand: SneakerBrand

    @Parameter(
        title: "Price",
        description: "The current price in US dollars, for example 109.99."
    )
    var price: Double

    @Parameter(
        title: "Typical Price",
        description: "The price the sneaker usually sells for, in US dollars. Leave empty if the person didn't say."
    )
    var typicalPrice: Double?

    @Dependency private var store: SneakerStore

    // MARK: - Initializer

    init() {}

    /// Creates an intent that is ready to run or donate.
    /// - Parameters:
    ///   - name: The model name, without the brand.
    ///   - brand: The brand that makes the sneaker.
    ///   - price: The current price in US dollars.
    ///   - typicalPrice: The usual price in US dollars.
    init(name: String, brand: SneakerBrand, price: Double, typicalPrice: Double?) {
        self.name = name
        self.brand = brand
        self.price = price
        self.typicalPrice = typicalPrice
    }

    // MARK: - Perform

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<SneakerEntity> & ProvidesDialog {
        let sneaker = store.add(name: name, brand: brand, price: price, typicalPrice: typicalPrice)
        return .result(
            value: SneakerEntity(sneaker),
            dialog: "Added the \(brand.displayName) \(name) to your closet."
        )
    }
}
