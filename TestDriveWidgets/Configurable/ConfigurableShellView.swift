import SwiftUI
import WidgetKit

/// A lightweight shell plus the chosen widget's deep link.
///
/// The link does two jobs. Tapping the widget opens the app on that widget, and WidgetKit writes the link into the
/// template archive, which is how the archive hook learns which widget to compile (see ``TestWidget/init(templateArchive:)``).
struct ConfigurableShellView: View {
    let entry: ConfigurableEntry

    // MARK: - Body

    var body: some View {
        Group {
            if entry.widget == .fireworks {
                CityFireworksPoster()
            } else {
                Color.clear
            }
        }
        .widgetURL(URL(string: entry.widget.deepLink))
        .containerBackground(.clear, for: .widget)
    }
}
