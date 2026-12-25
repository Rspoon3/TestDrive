import ChronoArchiveKit
import Foundation
import Observation

/// Drives ``WidgetGalleryView``: the previewed size, deep-link highlighting, and per-widget
/// compile results.
@Observable
final class WidgetGalleryViewModel {
    /// The widget size used by every in-app preview.
    var family: ChronoWidgetFamily = .systemMedium

    /// The widget most recently opened through a deep link, briefly highlighted in the list.
    private(set) var highlightedWidget: TestWidget?

    /// Every widget shown in the gallery, in display order.
    let widgets = TestWidget.allCases

    private var documents: [TestWidget: ChronoDocument] = [:]
    private var reports: [TestWidget: TestWidgetArchiveReport] = [:]
    private var failures: [TestWidget: String] = [:]

    // MARK: - Initializer

    /// Builds each widget's document once and compiles it to verify the archive.
    init() {
        for widget in widgets {
            documents[widget] = widget.document
            do {
                reports[widget] = try TestWidgetArchiveReport(widget: widget)
            } catch {
                failures[widget] = error.localizedDescription
            }
        }
    }

    // MARK: - Public Helpers

    /// The cached document for a widget.
    /// - Parameter widget: The widget to look up.
    func document(for widget: TestWidget) -> ChronoDocument {
        documents[widget] ?? widget.document
    }

    /// A one-line, human-readable result of compiling a widget's archive.
    /// - Parameter widget: The widget to describe.
    func archiveSummary(for widget: TestWidget) -> String {
        if let failure = failures[widget] {
            return "Compile failed: \(failure)"
        }
        guard let report = reports[widget] else {
            return "Not compiled"
        }
        let size = Int64(report.byteCount).formatted(.byteCount(style: .file))
        let validity = report.isValidArchive ? "valid" : "INVALID"
        return "\(size) · \(report.stateCount) states · \(report.hotspotCount) hotspots · \(validity)"
    }

    /// Highlights the widget targeted by a deep link, then clears the highlight shortly after.
    /// - Parameter url: A URL such as `testdrive://widget/orbit`. Unrecognized URLs are ignored.
    func handle(url: URL) {
        guard let widget = TestWidget(url: url) else { return }
        highlightedWidget = widget

        Task {
            try? await Task.sleep(for: .seconds(2))
            if highlightedWidget == widget {
                highlightedWidget = nil
            }
        }
    }
}
