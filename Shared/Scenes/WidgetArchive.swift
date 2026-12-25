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

nonisolated extension DisplayListArchiveBuilder {
    private static func linearComponent(_ value: CGFloat) -> Float {
        Float(value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4))
    }

    // Match the solid fill in WidgetKit's SwiftUI templates. ChronoArchiveKit 0.0.1
    // writes content tag 5, which fails to decode here, including inside a mask.
    static func encodeSceneFill(color: ChronoRGBA, frame: CGRect, identity: UInt32) -> Data {
        ChronoProtobufEncoder.encode { item in
            item.messageField(1) { content in
                content.messageField(1) { value in
                    value.messageField(1) { fill in
                        fill.float32Field(1, linearComponent(color.r), omitZero: true)
                        fill.float32Field(2, linearComponent(color.g), omitZero: true)
                        fill.float32Field(3, linearComponent(color.b), omitZero: true)
                        fill.float32Field(5, Float(color.a))
                    }
                }
            }
            item.dataField(3, encodeRect(frame))
            item.varintField(4, UInt64(identity))
        }
    }
}
