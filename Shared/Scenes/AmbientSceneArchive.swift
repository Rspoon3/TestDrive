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
            items.append(List.encodeSceneFill(color: .init(hex: "#140B07"), frame: bounds, identity: 90))
        }
        let layers = layers(for: size)
        var nextLayerID: UInt32 = 1000
        for (index, layer) in layers.enumerated() {
            guard let source = Bundle.main.url(forResource: layer.filename, withExtension: nil) else {
                throw ChronoArchiveError.rasterizationFailed("Missing \(layer.filename)")
            }
            let texture = writer.addAttachment(try Data(contentsOf: source, options: .mappedIfSafe))
            let runs = !request.isPlaceholder && (animate || self == .hourglass)
            items.append(contentsOf: layerItems(layer, texture: texture, identity: nextLayerID, animate: runs))
            nextLayerID += UInt32(4 * layer.rows * layer.columns + 3)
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

    private func layerItems(_ layer: Layer, texture: Int, identity: UInt32, animate: Bool) -> [Data] {
        let bounds = CGRect(origin: .zero, size: layer.viewport.size)
        let count = layer.rows * layer.columns
        let size = CGSize(width: layer.tile.width * CGFloat(layer.columns), height: layer.tile.height * CGFloat(layer.rows))
        let pixels = CGSize(width: layer.pixels.width * CGFloat(layer.columns), height: layer.pixels.height * CGFloat(layer.rows))
        func image(_ index: Int) -> Data {
            let origin = CGPoint(x: layer.tile.minX - CGFloat(index % layer.columns) * layer.tile.width,
                                 y: layer.tile.minY - CGFloat(index / layer.columns) * layer.tile.height)
            return List.encodeImageItem(
                pngAttachmentIndex: texture, scale: layer.pixels.width / layer.tile.width,
                pixelSize: pixels, frame: CGRect(origin: origin, size: size), identity: identity + UInt32(index * 4)
            )
        }
        guard count > 1 else { return [image(0)] }
        // Independent short and long translations drift out of phase on the host.
        // Keep every cell fixed and move its reveal window on the same clock.
        // Neighboring windows meet edge to edge. The dial switches within one tick of a 120 Hz display.
        let pitch = bounds.height * (self == .hourglass ? 128 : 8)
        let frames = (0..<(animate ? count : 1)).map { index in
            // The opaque fireplace fills the widget. Leave its first frame underneath
            // the rest so a late mask at the loop boundary cannot expose the background.
            if !animate || (self == .hearth && index == 0) { return image(index) }
            let id = identity + UInt32(index * 4)
            // Hold the final frame until the first window restarts, avoiding a blank seam.
            let extra = index == count - 1 ? bounds.height : 0
            let start = bounds.height - pitch * CGFloat(index + 1) - extra
            let rect = CGRect(x: 0, y: 0, width: bounds.width, height: pitch + extra)
            let white = List.encodeSceneFill(color: .white, frame: rect, identity: id + 1)
            let window = List.encodeOffsetAnimationItem(
                from: CGSize(width: 0, height: start), to: CGSize(width: 0, height: start + pitch * CGFloat(count)),
                animation: .infiniteLinear(duration: layer.duration), childItems: [white], frame: rect, identity: id + 2
            )
            return List.encodeMaskItem(maskItems: [window], childItems: [image(index)], frame: bounds, identity: id + 3)
        }
        if self == .hearth { return frames }
        let clipID = identity + UInt32(4 * count)
        let mask = List.encodeSceneFill(color: .white, frame: bounds, identity: clipID)
        let clipped = List.encodeMaskItem(
            maskItems: [mask], childItems: frames, frame: layer.viewport, identity: clipID + 1
        )
        guard animate && layer.driftDuration > 0 else { return [clipped] }
        return [List.encodeOffsetAnimationItem(
            from: CGSize(width: -layer.drift.width, height: -layer.drift.height), to: layer.drift,
            animation: .infiniteEaseInOut(duration: layer.driftDuration),
            childItems: [clipped], frame: bounds, identity: clipID + 2
        )]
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
}
