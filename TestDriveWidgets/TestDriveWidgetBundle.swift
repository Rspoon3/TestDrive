import ChronoArchiveExtension
import SwiftUI
import WidgetKit

/// Entry point of the widget extension. Registers every animated test widget and installs
/// the provider that maps each requesting widget kind to its ``ChronoDocument``.
@main
struct TestDriveWidgetBundle: WidgetBundle {

    // MARK: - Initializer

    init() {
        ChronoArchiveExtensionRuntime.installDocumentProvider { context in
            // Returning `nil` leaves the shell widget untouched for unknown kinds.
            TestWidget(kind: context.widgetKind)?.document
        }
    }

    // MARK: - Body

    var body: some Widget {
        OrbitWidget()
        PulseWidget()
        LiquidWidget()
        GlassWidget()
    }
}
