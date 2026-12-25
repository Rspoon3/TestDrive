import ChronoArchiveKit
import Foundation

/// A summary of compiling one ``TestWidget`` into a `.chrono-timeline` archive.
///
/// Used by the gallery to show that each widget compiles, and by tests to validate the
/// archive container without importing `ChronoArchiveKit` from the test target.
nonisolated struct TestWidgetArchiveReport: Equatable, Sendable {
    /// Size of the compiled archive, in bytes.
    let byteCount: Int

    /// Number of timeline states (entries × environment permutations) in the archive.
    let stateCount: Int

    /// Number of independent tap hotspots in the archive.
    let hotspotCount: Int

    /// Whether the bytes form a well-formed `0xD1561A71` container.
    let isValidArchive: Bool

    // MARK: - Initializer

    /// Compiles a widget's document and summarizes the result.
    /// - Parameter widget: The widget to compile.
    /// - Throws: Any error thrown by `ChronoArchiveCompiler`.
    init(widget: TestWidget) throws {
        let report = try ChronoArchiveCompiler.compile(document: widget.document)
        byteCount = report.archiveData.count
        stateCount = report.stateCount
        hotspotCount = report.interactiveHotspotCount
        isValidArchive = ChronoArchiveReader.isValidArchive(report.archiveData)
    }
}
