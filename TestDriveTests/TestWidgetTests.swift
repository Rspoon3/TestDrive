import Foundation
import Testing
@testable import TestDrive

struct TestWidgetTests {

    // MARK: - Archive Compilation

    @Test(arguments: TestWidget.allCases)
    func documentCompilesToValidArchive(widget: TestWidget) throws {
        let report = try TestWidgetArchiveReport(widget: widget)

        #expect(report.isValidArchive)
        #expect(report.byteCount > 0)
        #expect(report.stateCount > 0)
    }

    // MARK: - Identity

    @Test
    func kindsAreUnique() {
        let kinds = TestWidget.allCases.map(\.kind)

        #expect(Set(kinds).count == kinds.count)
    }

    @Test(arguments: TestWidget.allCases)
    func kindRoundTripsThroughInitializer(widget: TestWidget) {
        #expect(TestWidget(kind: widget.kind) == widget)
    }

    @Test
    func unknownKindReturnsNil() {
        #expect(TestWidget(kind: "com.example.unknown") == nil)
        #expect(TestWidget(kind: nil) == nil)
    }

    // MARK: - Deep Links

    @Test(arguments: TestWidget.allCases)
    func deepLinkRoundTripsThroughInitializer(widget: TestWidget) throws {
        let url = try #require(URL(string: widget.deepLink))

        #expect(TestWidget(url: url) == widget)
    }

    @Test(arguments: [
        "https://example.com/widget/orbit",
        "testdrive://other/orbit",
        "testdrive://widget/doesNotExist",
    ])
    func unrelatedURLsAreRejected(urlString: String) throws {
        let url = try #require(URL(string: urlString))

        #expect(TestWidget(url: url) == nil)
    }

    // MARK: - Details

    @Test(arguments: TestWidget.allCases)
    func detailsAreForwardedAndNonEmpty(widget: TestWidget) {
        #expect(!widget.displayName.isEmpty)
        #expect(!widget.summary.isEmpty)
        #expect(!widget.effects.isEmpty)
    }

    // MARK: - Gallery View Model

    @Test @MainActor
    func viewModelHighlightsWidgetFromDeepLink() throws {
        let viewModel = WidgetGalleryViewModel()
        let url = try #require(URL(string: TestWidget.glass.deepLink))

        viewModel.handle(url: url)

        #expect(viewModel.highlightedWidget == .glass)
    }

    @Test @MainActor
    func viewModelIgnoresUnrelatedURL() throws {
        let viewModel = WidgetGalleryViewModel()
        let url = try #require(URL(string: "https://example.com"))

        viewModel.handle(url: url)

        #expect(viewModel.highlightedWidget == nil)
    }

    @Test @MainActor
    func viewModelReportsValidArchiveForEveryWidget() {
        let viewModel = WidgetGalleryViewModel()

        for widget in viewModel.widgets {
            #expect(viewModel.archiveSummary(for: widget).hasSuffix("valid"))
        }
    }
}
