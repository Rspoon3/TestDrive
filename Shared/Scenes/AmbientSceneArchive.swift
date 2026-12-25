import ChronoArchiveKit
import CoreGraphics
import Foundation

nonisolated extension AmbientScene {
    private typealias List = DisplayListArchiveBuilder

    func compile(
        request: ChronoArchiveCompiler.CompileRequest, url: URL, animate: Bool, entryCount: Int? = nil
    ) throws -> Data {
        let writer = ChronoArchiveWriter()
        let size = request.targetSize
        let bounds = CGRect(origin: .zero, size: size)
        var items: [Data] = []
        if self == .hourglass {
            items.append(List.encodeColorFillItem(color: .init(hex: "#140B07"), frame: bounds, identity: 90))
        }
        for (index, layer) in layers(for: size).enumerated() {
            guard let source = Bundle.main.url(forResource: layer.filename, withExtension: nil) else {
                throw ChronoArchiveError.rasterizationFailed("Missing \(layer.filename)")
            }
            let texture = writer.addAttachment(try Data(contentsOf: source, options: .mappedIfSafe))
            let runs = !request.isPlaceholder && (animate || self == .hourglass)
            items.append(layerItem(layer, texture: texture, identity: UInt32(100 + index * 10), animate: runs))
            if self == .hourglass && index == 0 {
                let sand = HourglassSand(tile: layer.tile, particles: animate && !request.isPlaceholder)
                items.append(try sand.archiveItem(writer: writer, animated: runs))
            }
        }
        let rootID: UInt32 = 200
        let link = try ChronoTemplateExtractor.encodeWidgetURLModifierPlist(url: url, identity: rootID, size: size)
        let root = List.encodeArchivableModifierItem(
            factoryID: "WidgetKit.WidgetURLModifier", bplistAttachmentIndex: writer.addAttachment(link),
            childItems: items, frame: bounds, identity: rootID
        )
        let state = writer.addAttachment(List.encodeState(size: size, rootItems: [root]))
        let permutations = try ChronoTemplateExtractor.resolveEnvironmentPermutations(
            templateAuxiliaryPlist: request.templateAuxiliaryPlist
        )
        let view: [String: Any] = [
            "containsInteractiveControls": false, "containsPrivacyRedactions": false,
            "supportsForeground": false, "url": ["relative": url.absoluteString],
        ]
        let count = self == .hourglass && !request.isPlaceholder ? max(1, entryCount ?? 6) : 1
        let dates = (0..<count).map { offset in
            request.isPlaceholder ? Date.distantPast : request.baseDate.addingTimeInterval(duration * Double(offset))
        }
        let stateCount = permutations.count * count
        let auxiliary = try ChronoTemplateExtractor.buildAuxiliaryDataPlist(
            templateAuxiliaryPlist: request.templateAuxiliaryPlist, baseDate: request.baseDate,
            reloadIntervalSeconds: self == .hourglass ? count * Int(duration) : 900, isPlaceholder: request.isPlaceholder,
            widgetKind: request.widgetKind, family: request.family,
            containerBundleID: request.containerBundleID, extensionBundleID: request.extensionBundleID,
            entryDates: dates,
            viewMetadata: Array(repeating: view, count: stateCount)
        )
        let metadata = ChronoArchiveMetadata(
            stateAttachments: Array(repeating: state, count: stateCount),
            dataAttachment: writer.addAttachment(auxiliary)
        )
        writer.addAttachment(try JSONEncoder().encode(metadata), deduplicate: false)
        return writer.finalize()
    }

    private func layerItem(_ layer: Layer, texture: Int, identity: UInt32, animate: Bool) -> Data {
        let bounds = CGRect(origin: .zero, size: layer.viewport.size)
        let sheet = CGRect(
            origin: layer.tile.origin,
            size: CGSize(width: layer.tile.width * CGFloat(layer.columns), height: layer.tile.height * CGFloat(layer.rows))
        )
        var content = List.encodeImageItem(
            pngAttachmentIndex: texture, scale: layer.pixels.width / layer.tile.width,
            pixelSize: CGSize(width: layer.pixels.width * CGFloat(layer.columns), height: layer.pixels.height * CGFloat(layer.rows)),
            frame: sheet, identity: identity
        )
        if animate && layer.rows > 1 {
            if layer.columns > 1 {
                content = stepping(
                    content, in: bounds, by: CGSize(width: layer.tile.width, height: 0),
                    count: layer.columns, cycle: layer.duration / Double(layer.rows), identity: identity + 1
                )
            }
            content = stepping(
                content, in: bounds, by: CGSize(width: 0, height: layer.tile.height),
                count: layer.rows, cycle: layer.duration, identity: identity + 3
            )
        }
        let mask = List.encodeColorFillItem(color: .white, frame: bounds, identity: identity + 5)
        let clipped = List.encodeMaskItem(
            maskItems: [mask], childItems: [content], frame: layer.viewport, identity: identity + 6
        )
        guard animate && layer.driftDuration > 0 else { return clipped }
        return List.encodeOffsetAnimationItem(
            from: CGSize(width: -layer.drift.width, height: -layer.drift.height), to: layer.drift,
            animation: .infiniteEaseInOut(duration: layer.driftDuration),
            childItems: [clipped], frame: bounds, identity: identity + 7
        )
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
