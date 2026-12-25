import AppIntents

/// One entry in the "Widget" list shown by Edit Widget.
///
/// An entity (rather than an enum) because the list is built from ``TestWidget/allCases``. Adding a widget to
/// that enum adds it to the picker, with no second list to keep in sync.
struct WidgetChoice: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Widget")
    static let defaultQuery = WidgetChoiceQuery()

    /// The ``TestWidget`` raw value.
    let id: String

    // MARK: - Initializer

    /// Creates a choice for a widget.
    /// - Parameter widget: The widget to offer.
    init(_ widget: TestWidget) {
        id = widget.rawValue
    }

    // MARK: - Public Helpers

    /// The widget this choice stands for. Falls back to the featured widget if the stored name is no longer known.
    var widget: TestWidget {
        TestWidget(rawValue: id) ?? .featured
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(widget.displayName)", subtitle: "\(widget.summary)")
    }
}
