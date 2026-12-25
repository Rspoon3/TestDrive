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

    /// Compiles a widget and summarizes the result.
    /// - Parameters:
    ///   - widget: The widget to compile.
    ///   - entryCount: One-second entries for countdown widgets. Defaults to the full timeline the widget ships with.
    /// - Throws: Any error thrown by `ChronoArchiveCompiler`.
    init(widget: TestWidget, entryCount: Int? = nil, family: ChronoWidgetFamily = .systemMedium) throws {
        let request = ChronoArchiveCompiler.CompileRequest(
            targetSize: family.defaultPointSize, family: family, widgetKind: widget.kind
        )
        let archive = try widget.compile(request: request, entryCount: entryCount)
        byteCount = archive.data.count
        stateCount = try ChronoArchiveReader(data: archive.data).decodeMetadata().stateAttachments.count
        hotspotCount = archive.hotspots
        isValidArchive = ChronoArchiveReader.isValidArchive(archive.data)
    }
}
