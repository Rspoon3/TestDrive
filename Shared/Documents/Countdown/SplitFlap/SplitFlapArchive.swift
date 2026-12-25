import ChronoArchiveKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// ChronoDocument's scale effect scales both axes. The lower-level builder lets the
/// leaves fold vertically while the hinge stays full width. Each PNG is encoded once.
nonisolated final class SplitFlapArchive {
    private typealias List = DisplayListArchiveBuilder
    private let writer = ChronoArchiveWriter()
    private var identity: UInt32 = 100

    private func nextID() -> UInt32 {
        identity += 1
        return identity
    }

    private struct Texture {
        let attachment: Int
        let pixels: CGSize
    }

    private struct Face {
        let top: Texture
        let bottom: Texture
    }

    private struct Lighting {
        let rest: Face
        let tilt: Face
    }

    func compile(
        request: ChronoArchiveCompiler.CompileRequest, url: URL,
        entryCount: Int, metal: Bool, animate: Bool
    ) throws -> Data {
        let board = try (request.family == .systemSmall ? SplitFlapBoard.small : SplitFlapBoard.medium).get()
        let size = request.targetSize
        let bounds = CGRect(origin: .zero, size: size)
        let transform = CGAffineTransform(scaleX: size.width / board.size.width, y: size.height / board.size.height)
        let slots = board.slots.map { $0.applying(transform) }
        let backing = image(try texture(board.backing), in: bounds)
        let digits = try board.digits.map(face)
        let lighting = try metal ? Lighting(rest: load("FlapRest"), tilt: load("FlapTilt")) : nil
        let rootID = nextID()
        let link = try ChronoTemplateExtractor.encodeWidgetURLModifierPlist(url: url, identity: rootID, size: size)
        let linkIndex = writer.addAttachment(link)
        let permutations = try ChronoTemplateExtractor.resolveEnvironmentPermutations(
            templateAuxiliaryPlist: request.templateAuxiliaryPlist
        )

        let start = CountdownTimeline.alignedBase(request.baseDate)
        let count = request.isPlaceholder ? 1 : max(1, entryCount)
        var dates: [Date] = []
        var states: [Int] = []
        var previous = CountdownTarget.digits(forSeconds: CountdownTarget.secondsToMidnight(at: start.addingTimeInterval(-1)))
        for offset in 0..<count {
            let date = start.addingTimeInterval(Double(offset))
            let current = CountdownTarget.digits(forSeconds: CountdownTarget.secondsToMidnight(at: date))
            var items = [backing]
            for (index, frame) in slots.enumerated() {
                let new = digits[current[index]]
                let flip = animate && !request.isPlaceholder && previous[index] != current[index]
                let old = flip ? digits[previous[index]] : new
                let (top, bottom) = frame.divided(atDistance: frame.height / 2, from: .minYEdge)
                items.append(image(new.top, in: top))
                items.append(image(old.bottom, in: bottom))
                if let lighting {
                    items.append(image(lighting.rest.top, in: top))
                    items.append(image(lighting.rest.bottom, in: bottom))
                }
                if flip {
                    items.append(leaf(old.top, in: top, outgoing: true, lighting: lighting))
                    items.append(leaf(new.bottom, in: bottom, outgoing: false, lighting: lighting))
                }
            }
            previous = current
            let root = List.encodeArchivableModifierItem(
                factoryID: "WidgetKit.WidgetURLModifier", bplistAttachmentIndex: linkIndex,
                childItems: items, frame: bounds, identity: rootID
            )
            let state = writer.addAttachment(List.encodeState(size: size, rootItems: [root]))
            // The enamel palette is fixed across appearances. Reuse the same state for each host variant.
            states.append(contentsOf: repeatElement(state, count: permutations.count))
            dates.append(request.isPlaceholder ? .distantPast : date)
        }

        let view: [String: Any] = [
            "containsInteractiveControls": false, "containsPrivacyRedactions": false,
            "supportsForeground": false, "url": ["relative": url.absoluteString],
        ]
        let auxiliary = try ChronoTemplateExtractor.buildAuxiliaryDataPlist(
            templateAuxiliaryPlist: request.templateAuxiliaryPlist, baseDate: start,
            reloadIntervalSeconds: count, isPlaceholder: request.isPlaceholder,
            widgetKind: request.widgetKind, family: request.family,
            containerBundleID: request.containerBundleID, extensionBundleID: request.extensionBundleID,
            entryDates: dates, viewMetadata: Array(repeating: view, count: states.count)
        )
        let metadata = ChronoArchiveMetadata(stateAttachments: states, dataAttachment: writer.addAttachment(auxiliary))
        writer.addAttachment(try JSONEncoder().encode(metadata), deduplicate: false)
        return writer.finalize()
    }

    // MARK: - One-shot motion

    private func leaf(_ texture: Texture, in frame: CGRect, outgoing: Bool, lighting: Lighting?) -> Data {
        let local = CGRect(origin: .zero, size: frame.size)
        let duration = SplitFlapBoard.flipDuration / 2
        let motion = ChronoAnimationSpec(
            duration: duration, curve: outgoing ? .easeIn : .easeOut,
            delay: outgoing ? 0 : duration, repeatForever: false, autoreverses: false
        )
        var children = [image(texture, in: local)]
        if let lighting {
            // WidgetKit plays the two baked Metal lighting samples with the same hinge animation.
            let rest = outgoing ? lighting.rest.top : lighting.rest.bottom
            let tilt = outgoing ? lighting.tilt.top : lighting.tilt.bottom
            children.append(List.encodeOpacityAnimationItem(
                fromOpacity: 0, toOpacity: 1, animation: motion,
                childItems: [image(outgoing ? tilt : rest, in: local)], frame: local, identity: nextID()
            ))
            children.append(List.encodeOpacityAnimationItem(
                fromOpacity: 1, toOpacity: 0, animation: motion,
                childItems: [image(outgoing ? rest : tilt, in: local)], frame: local, identity: nextID()
            ))
        }
        let flat = CGSize(width: 1, height: 1)
        let edge = CGSize(width: 1, height: 0.001)
        return List.encodeScaleAnimationItem(
            fromScale: outgoing ? flat : edge, toScale: outgoing ? edge : flat,
            anchor: CGPoint(x: 0.5, y: outgoing ? 1 : 0), animation: motion,
            childItems: children, frame: frame, identity: nextID()
        )
    }

    // MARK: - Texture atlas

    private func image(_ texture: Texture, in frame: CGRect) -> Data {
        List.encodeImageItem(
            pngAttachmentIndex: texture.attachment, scale: ChronoVectorRenderer.renderScale,
            pixelSize: texture.pixels, frame: frame, identity: nextID()
        )
    }

    private func load(_ name: String) throws -> Face {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw ChronoArchiveError.rasterizationFailed("Missing \(name).png")
        }
        return try face(image)
    }

    private func face(_ image: CGImage) throws -> Face {
        let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let halves = bounds.divided(atDistance: bounds.height / 2, from: .minYEdge)
        guard let top = image.cropping(to: halves.slice),
              let bottom = image.cropping(to: halves.remainder) else {
            throw ChronoArchiveError.rasterizationFailed("Couldn't split the flap.")
        }
        return try Face(top: texture(top), bottom: texture(bottom))
    }

    private func texture(_ image: CGImage) throws -> Texture {
        let bytes = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(bytes, UTType.png.identifier as CFString, 1, nil)
        else { throw ChronoArchiveError.rasterizationFailed("Couldn't create the flap texture.") }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw ChronoArchiveError.rasterizationFailed("Couldn't encode the flap texture.")
        }
        return Texture(attachment: writer.addAttachment(bytes as Data), pixels: CGSize(width: image.width, height: image.height))
    }
}
