import ChronoArchiveKit
import CoreGraphics
import Foundation

nonisolated extension AmbientScene {
    private typealias List = DisplayListArchiveBuilder

    func compile(request: ChronoArchiveCompiler.CompileRequest, url: URL, animate: Bool) throws -> Data {
        guard let source = Bundle.main.url(forResource: asset, withExtension: "jpg") else {
            throw ChronoArchiveError.rasterizationFailed("Missing \(asset).jpg")
        }
        let writer = ChronoArchiveWriter()
        let atlas = writer.addAttachment(try Data(contentsOf: source, options: .mappedIfSafe))
        let size = request.targetSize
        let bounds = CGRect(origin: .zero, size: size)
        let frame = frameSize(for: size)
        let sheet = CGRect(
            x: (size.width - frame.width) / 2, y: (size.height - frame.height) / 2,
            width: frame.width * CGFloat(Self.columns), height: frame.height * CGFloat(Self.rows)
        )
        var content = List.encodeImageItem(
            pngAttachmentIndex: atlas, scale: CGFloat(Self.width) / frame.width,
            pixelSize: CGSize(width: Self.width * Self.columns, height: Self.height * Self.rows),
            frame: sheet, identity: 101
        )
        if animate && !request.isPlaceholder {
            let rowDuration = duration / Double(Self.rows)
            content = stepping(
                content, in: bounds, by: CGSize(width: frame.width, height: 0),
                count: Self.columns, cycle: rowDuration, identity: 102
            )
            content = stepping(
                content, in: bounds, by: CGSize(width: 0, height: frame.height),
                count: Self.rows, cycle: duration, identity: 104
            )
        }
        // The viewport stays still as the sheet moves behind it.
        let mask = List.encodeColorFillItem(color: .white, frame: bounds, identity: 106)
        let viewport = List.encodeMaskItem(maskItems: [mask], childItems: [content], frame: bounds, identity: 107)
        let rootID: UInt32 = 108
        let link = try ChronoTemplateExtractor.encodeWidgetURLModifierPlist(url: url, identity: rootID, size: size)
        let root = List.encodeArchivableModifierItem(
            factoryID: "WidgetKit.WidgetURLModifier", bplistAttachmentIndex: writer.addAttachment(link),
            childItems: [viewport], frame: bounds, identity: rootID
        )
        let state = writer.addAttachment(List.encodeState(size: size, rootItems: [root]))
        let permutations = try ChronoTemplateExtractor.resolveEnvironmentPermutations(
            templateAuxiliaryPlist: request.templateAuxiliaryPlist
        )
        let view: [String: Any] = [
            "containsInteractiveControls": false, "containsPrivacyRedactions": false,
            "supportsForeground": false, "url": ["relative": url.absoluteString],
        ]
        let auxiliary = try ChronoTemplateExtractor.buildAuxiliaryDataPlist(
            templateAuxiliaryPlist: request.templateAuxiliaryPlist, baseDate: request.baseDate,
            reloadIntervalSeconds: 900, isPlaceholder: request.isPlaceholder,
            widgetKind: request.widgetKind, family: request.family,
            containerBundleID: request.containerBundleID, extensionBundleID: request.extensionBundleID,
            entryDates: [request.isPlaceholder ? .distantPast : request.baseDate],
            viewMetadata: Array(repeating: view, count: permutations.count)
        )
        let metadata = ChronoArchiveMetadata(
            stateAttachments: Array(repeating: state, count: permutations.count),
            dataAttachment: writer.addAttachment(auxiliary)
        )
        writer.addAttachment(try JSONEncoder().encode(metadata), deduplicate: false)
        return writer.finalize()
    }

    /// The short offset cancels the long slide between frames. Each restart advances exactly one cell.
    private func stepping(
        _ item: Data, in bounds: CGRect, by step: CGSize, count: Int, cycle: Double, identity: UInt32
    ) -> Data {
        let reset = List.encodeOffsetAnimationItem(
            from: .zero, to: step, animation: .infiniteLinear(duration: cycle / Double(count)),
            childItems: [item], frame: bounds, identity: identity
        )
        let slide = CGSize(width: -step.width * CGFloat(count), height: -step.height * CGFloat(count))
        return List.encodeOffsetAnimationItem(
            from: .zero, to: slide, animation: .infiniteLinear(duration: cycle),
            childItems: [reset], frame: bounds, identity: identity + 1
        )
    }
}
