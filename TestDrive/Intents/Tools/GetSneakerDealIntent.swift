//
//  GetSneakerDealIntent.swift
//  TestDrive
//

import AppIntents

/// A tool Siri calls to say whether a sneaker is a good deal right now.
///
/// It shows how to adapt a reply for voice-only contexts such as AirPods or CarPlay audio,
/// where there is no card to look at and the spoken answer has to carry the details.
@AppIntent(.tool)
struct GetSneakerDealIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Sneaker Deal"
    static let description = IntentDescription(
        "Says whether a sneaker's current price is lower than its typical price, and by how much."
    )

    @Parameter(
        title: "Sneaker",
        description: "The sneaker to check."
    )
    var sneaker: SneakerEntity

    @Dependency private var store: SneakerStore

    // MARK: - Perform

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        guard let current = store.sneaker(id: sneaker.id) else {
            throw SneakerIntentError.notFound
        }

        let price = current.price.formatted(.currency(code: "USD"))
        let typical = current.typicalPrice.formatted(.currency(code: "USD"))
        let savings = current.savings.formatted(.currency(code: "USD"))
        let percent = (current.savings / current.typicalPrice).formatted(.percent.precision(.fractionLength(0)))

        if !current.isOnSale {
            return .result(
                value: "Not on sale",
                dialog: "The \(current.name) is \(price), which is its usual price."
            )
        }

        // With no screen, keep the spoken answer short and lead with the savings.
        if systemContext.isVoiceOnly {
            return .result(
                value: "On sale",
                dialog: "The \(current.name) is \(savings) off, at \(price)."
            )
        }

        return .result(
            value: "On sale",
            dialog: "The \(current.brand.displayName) \(current.name) is \(price), \(savings) or \(percent) below its usual \(typical)."
        )
    }
}
