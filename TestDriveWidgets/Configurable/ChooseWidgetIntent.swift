import AppIntents
import WidgetKit

/// The configuration shown by Edit Widget: which of our widgets to display.
struct ChooseWidgetIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Choose Widget"
    static let description = IntentDescription("Pick which animated widget to show.")

    /// The chosen widget. `nil` until someone picks one, in which case the featured widget is shown.
    @Parameter(title: "Widget")
    var choice: WidgetChoice?

    static var parameterSummary: some ParameterSummary {
        Summary("Show \(\.$choice)")
    }
}
