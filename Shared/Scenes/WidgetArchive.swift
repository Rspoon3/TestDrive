import ChronoArchiveKit
import CoreGraphics
import Foundation

nonisolated extension ChronoArchiveWriter {
    func finishWidget(
        items: [Data], request: ChronoArchiveCompiler.CompileRequest, url: URL,
        dates: [Date], reloadInterval: Int
    ) throws -> Data {
        let size = request.targetSize
        let bounds = CGRect(origin: .zero, size: size)
        let rootID: UInt32 = 200
        let link = try ChronoTemplateExtractor.encodeWidgetURLModifierPlist(url: url, identity: rootID, size: size)
        let root = DisplayListArchiveBuilder.encodeArchivableModifierItem(
            factoryID: "WidgetKit.WidgetURLModifier", bplistAttachmentIndex: addAttachment(link),
            childItems: items, frame: bounds, identity: rootID
        )
        let state = addAttachment(DisplayListArchiveBuilder.encodeState(size: size, rootItems: [root]))
        let permutations = try ChronoTemplateExtractor.resolveEnvironmentPermutations(
            templateAuxiliaryPlist: request.templateAuxiliaryPlist
        )
        let view: [String: Any] = [
            "containsInteractiveControls": false, "containsPrivacyRedactions": false,
            "supportsForeground": false, "url": ["relative": url.absoluteString],
        ]
        let stateCount = permutations.count * dates.count
        let auxiliary = try ChronoTemplateExtractor.buildAuxiliaryDataPlist(
            templateAuxiliaryPlist: request.templateAuxiliaryPlist, baseDate: request.baseDate,
            reloadIntervalSeconds: reloadInterval, isPlaceholder: request.isPlaceholder,
            widgetKind: request.widgetKind, family: request.family,
            containerBundleID: request.containerBundleID, extensionBundleID: request.extensionBundleID,
            entryDates: dates,
            viewMetadata: Array(repeating: view, count: stateCount)
        )
        let metadata = ChronoArchiveMetadata(
            stateAttachments: Array(repeating: state, count: stateCount),
            dataAttachment: addAttachment(auxiliary)
        )
        addAttachment(try JSONEncoder().encode(metadata), deduplicate: false)
        return finalize()
    }
}
