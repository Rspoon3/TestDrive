import ChronoArchiveExtension
import SwiftUI
import WidgetKit

/// A zero-ViewGraph shell widget for one ``TestWidget``.
///
/// `Widget` requires a parameterless `init()`, so each widget is a tiny conforming type that only
/// names its ``TestWidget``. The shared `body` renders `Color.clear`;
/// `ChronoArchiveExtensionRuntime` swaps in the compiled `.chrono-timeline` archive before
/// `chronod` finalizes the render.
protocol TestAnimatedWidget: Widget {
    /// The test widget this shell registers and renders.
    static var testWidget: TestWidget { get }
}

extension TestAnimatedWidget {
    var body: some WidgetConfiguration {
        makeChronoShellWidgetConfiguration(
            kind: Self.testWidget.kind,
            displayName: LocalizedStringKey(Self.testWidget.displayName),
            description: LocalizedStringKey(Self.testWidget.summary),
            families: [.systemSmall, .systemMedium],
            reloadInterval: Self.testWidget.reloadInterval
        )
    }
}
