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
        let layers = layers(for: size)
        for (index, layer) in layers.enumerated() {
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
        if self != .hourglass {
            let moving = animate && !request.isPlaceholder
            let sprites = sprites(in: layers[0].tile, animated: moving)
            var textures: [String: Int] = [:]
            for (index, sprite) in sprites.enumerated() {
                let texture: Int
                if let cached = textures[sprite.name] {
                    texture = cached
                } else {
                    guard let source = Bundle.main.url(forResource: sprite.name, withExtension: "png") else {
                        throw ChronoArchiveError.rasterizationFailed(sprite.name)
                    }
                    texture = writer.addAttachment(try Data(contentsOf: source))
                    textures[sprite.name] = texture
                }
                items.append(spriteItem(sprite, texture: texture, identity: UInt32(300 + index * 4), animate: moving))
            }
            let mask = List.encodeColorFillItem(color: .white, frame: bounds, identity: 201)
            items = [List.encodeMaskItem(maskItems: [mask], childItems: items, frame: bounds, identity: 202)]
        }
        let count = self == .hourglass && !request.isPlaceholder ? max(1, entryCount ?? 6) : 1
        let dates = (0..<count).map { offset in
            request.isPlaceholder ? Date.distantPast : request.baseDate.addingTimeInterval(duration * Double(offset))
        }
        return try writer.finishWidget(
            items: items, request: request, url: url, dates: dates,
            reloadInterval: self == .hourglass ? count * Int(duration) : 900
        )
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
        return clipped
    }

    private func spriteItem(_ sprite: Sprite, texture: Int, identity: UInt32, animate: Bool) -> Data {
        let local = CGRect(origin: .zero, size: sprite.frame.size)
        var item = List.encodeImageItem(
            pngAttachmentIndex: texture, scale: sprite.pixels.width / local.width, pixelSize: sprite.pixels,
            frame: local, identity: identity
        )
        if animate && sprite.scale != CGSize(width: 1, height: 1) {
            item = List.encodeScaleAnimationItem(
                fromScale: CGSize(width: 1, height: 1), toScale: sprite.scale,
                animation: .infiniteEaseInOut(duration: sprite.pulse),
                childItems: [item], frame: local, identity: identity + 1
            )
        }
        if animate && sprite.fadeTo != sprite.opacity {
            item = List.encodeOpacityAnimationItem(
                fromOpacity: sprite.opacity, toOpacity: sprite.fadeTo,
                animation: .infiniteEaseInOut(duration: sprite.pulse),
                childItems: [item], frame: local, identity: identity + 2
            )
        } else if sprite.opacity != 1 {
            item = List.encodeOpacityItem(opacity: sprite.opacity, childItems: [item], frame: local, identity: identity + 2)
        }
        guard animate && sprite.offset != .zero else {
            return List.encodeCompositingGroupItem(childItems: [item], frame: sprite.frame, identity: identity + 3)
        }
        return List.encodeOffsetAnimationItem(
            from: .zero, to: sprite.offset,
            animation: sprite.travels ? .infiniteLinear(duration: sprite.duration) : .infiniteEaseInOut(duration: sprite.duration),
            childItems: [item], frame: sprite.frame, identity: identity + 3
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
