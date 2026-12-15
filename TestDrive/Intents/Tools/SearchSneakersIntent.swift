//
//  SearchSneakersIntent.swift
//  TestDrive
//

import AppIntents

/// A tool Siri calls to find sneakers.
///
/// `@AppIntent(.tool)` adds `ToolIntent` conformance. The `title`, `description` and
/// each parameter's `description` are what Siri's model reads to decide when to call it
/// and how to fill it in, so they are written for someone who has never seen the app.
@AppIntent(.tool)
struct SearchSneakersIntent: AppIntent {
    static let title: LocalizedStringResource = "Search Sneakers"
    static let description = IntentDescription(
        "Finds sneakers in the closet by name, brand, price limit, sale status, or whether the person favorited them."
    )

    @Parameter(
        title: "Search",
        description: "What to look for. Fill in only the fields the person mentioned and leave the rest empty."
    )
    var search: SneakerSearch

    @Dependency private var store: SneakerStore

    // MARK: - Perform

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[SneakerEntity]> & ProvidesDialog {
        let results = store.search(search.criteria).map(SneakerEntity.init)

        switch results.count {
        case 0:
            return .result(value: results, dialog: "I couldn't find any matching sneakers.")
        case 1:
            return .result(value: results, dialog: "I found one pair.")
        default:
            return .result(value: results, dialog: "I found \(results.count) pairs.")
        }
    }
}
