import AppIntents

/// Supplies the list of widgets Edit Widget offers, in the order they're declared in ``TestWidget``.
struct WidgetChoiceQuery: EntityQuery {

    /// Looks up previously saved choices. Names that no longer exist are dropped.
    /// - Parameter identifiers: `TestWidget` raw values.
    func entities(for identifiers: [WidgetChoice.ID]) async throws -> [WidgetChoice] {
        identifiers.compactMap { TestWidget(rawValue: $0) }.map(WidgetChoice.init)
    }

    /// Every widget, for the picker list.
    func suggestedEntities() async throws -> [WidgetChoice] {
        TestWidget.allCases.map(WidgetChoice.init)
    }

    /// The widget preselected when someone adds the widget.
    func defaultResult() async -> WidgetChoice? {
        WidgetChoice(.featured)
    }
}
