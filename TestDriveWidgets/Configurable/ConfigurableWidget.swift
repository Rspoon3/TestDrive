import SwiftUI
import WidgetKit

/// The one widget in the picker. It comes in small and medium, and Edit Widget chooses which animated widget it shows.
struct ConfigurableWidget: Widget {
    static let kind = "com.rspoon3.TestDrive.widget.configurable"

    // MARK: - Body

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: Self.kind,
            intent: ChooseWidgetIntent.self,
            provider: ConfigurableProvider()
        ) { entry in
            ConfigurableShellView(entry: entry)
        }
        .configurationDisplayName("Animated Widget")
        .description("Touch and hold the widget, tap Edit Widget, and choose which animation to show.")
        .contentMarginsDisabled()
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
