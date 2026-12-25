import Foundation
import Testing
@testable import TestDrive

struct TestWidgetTests {

    // MARK: - Archive Compilation

    @Test(arguments: TestWidget.allCases)
    func documentCompilesToValidArchive(widget: TestWidget) throws {
        let report = try TestWidgetArchiveReport(widget: widget, entryCount: 2)

        #expect(report.isValidArchive)
        #expect(report.byteCount > 0)
        #expect(report.stateCount > 0)
    }

    @Test(arguments: TestWidget.allCases.filter(\.isCountdown))
    func countdownCarriesOneStatePerEntry(widget: TestWidget) throws {
        let report = try TestWidgetArchiveReport(widget: widget, entryCount: 5)

        // A few opening entries align the clock to a minute boundary, then one entry per minute.
        #expect(report.stateCount >= 5)
    }

    @Test("A full countdown timeline stays small enough for a widget extension's memory",
          arguments: TestWidget.allCases.filter(\.isCountdown))
    func fullCountdownTimelineStaysSmall(widget: TestWidget) throws {
        let report = try TestWidgetArchiveReport(widget: widget)

        #expect(report.isValidArchive)
        #expect(report.byteCount < 6_000_000)
    }

    @Test
    func countdownReloadIntervalMatchesTimelineLength() {
        for widget in TestWidget.allCases {
            if case .splitFlap = widget.renderer {
                #expect(widget.reloadInterval == TimeInterval(TestWidget.flapTimelineLength))
            } else if widget.isCountdown {
                #expect(widget.reloadInterval == TimeInterval(TestWidget.timelineLength * 60))
            } else {
                #expect(widget.reloadInterval == 900)
            }
        }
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
    func viewModelShowsCompilingUntilReportsAreReady() {
        let viewModel = WidgetGalleryViewModel()

        for widget in viewModel.widgets {
            #expect(viewModel.archiveSummary(for: widget) == "Compiling…")
        }
    }

    @Test(.timeLimit(.minutes(3))) @MainActor
    func viewModelReportsValidArchiveForEveryWidget() async {
        let viewModel = WidgetGalleryViewModel()

        await viewModel.compileReports()

        for widget in viewModel.widgets {
            #expect(viewModel.archiveSummary(for: widget).hasSuffix("valid"))
        }
    }
}
