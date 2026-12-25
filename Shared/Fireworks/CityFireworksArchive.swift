import ChronoArchiveKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// WidgetKit owns the display surface. Animate independent Metal-rendered shells with host effects.
nonisolated final class CityFireworksArchive {
    private typealias List = DisplayListArchiveBuilder
    private let writer = ChronoArchiveWriter()
    private var identity: UInt32 = 300

    private struct Texture {
        let index: Int
        let pixels: CGSize
    }

    func compile(request: ChronoArchiveCompiler.CompileRequest, url: URL, animate: Bool) throws -> Data {
        let size = request.targetSize
        let moving = animate && !request.isPlaceholder
        let background = try load(moving ? CityFireworks.skyline : CityFireworks.still)
        let width = max(size.width, size.height * background.pixels.width / background.pixels.height)
        let frame = CGRect(x: (size.width - width) / 2, y: 0, width: width, height: size.height)
        var items = [image(background, frame: frame)]
        if moving {
            let textures = try (0..<4).map { try load("CityBurst\($0)") }
            for burst in CityFireworks.bursts {
                let texture = textures[burst.color]
                items.append(shell(texture, burst: burst, size: size, reflection: false))
                items.append(shell(texture, burst: burst, size: size, reflection: true))
            }
        }
        return try writer.finishWidget(
            items: items, request: request, url: url,
            dates: [request.isPlaceholder ? .distantPast : request.baseDate], reloadInterval: 900
        )
    }

    private func nextID() -> UInt32 {
        identity += 1
        return identity
    }

    private func load(_ name: String) throws -> Texture {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw ChronoArchiveError.rasterizationFailed("Missing fireworks asset: \(name)")
        }
        // Xcode can optimize bundled PNGs for iOS. Give the archive standard ImageIO PNG data.
        let png = NSMutableData()
        guard let dst = CGImageDestinationCreateWithData(png, UTType.png.identifier as CFString, 1, nil) else {
            throw ChronoArchiveError.rasterizationFailed(name)
        }
        CGImageDestinationAddImage(dst, image, nil)
        guard CGImageDestinationFinalize(dst) else { throw ChronoArchiveError.rasterizationFailed(name) }
        return Texture(index: writer.addAttachment(png as Data), pixels: CGSize(width: image.width, height: image.height))
    }

    private func image(_ texture: Texture, frame: CGRect) -> Data {
        List.encodeImageItem(
            pngAttachmentIndex: texture.index, scale: texture.pixels.width / frame.width,
            pixelSize: texture.pixels, frame: frame, identity: nextID()
        )
    }

    private func shell(_ texture: Texture, burst: CityFireworks.Burst, size: CGSize, reflection: Bool) -> Data {
        let radius = burst.radius(in: size)
        let center = reflection ? burst.reflection(in: size) : burst.center(in: size)
        let width = radius * 2.2
        let height = width * (reflection ? 0.145 : 1)
        let frame = CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height)
        let local = CGRect(origin: .zero, size: frame.size)
        func timing(_ curve: ChronoAnimationCurve) -> ChronoAnimationSpec {
            .init(duration: CityFireworks.period, curve: curve, delay: burst.time - CityFireworks.bursts[0].time,
                  repeatForever: true, autoreverses: false)
        }
        let expand = List.encodeScaleAnimationItem(
            fromScale: CGSize(width: 0.015, height: 0.015), toScale: CGSize(width: 1.12, height: 1.12),
            animation: timing(.cubicBezier(c1x: 0.10, c1y: 0.77, c2x: 0.29, c2y: 1)),
            childItems: [image(texture, frame: local)], frame: local, identity: nextID()
        )
        let fade = List.encodeOpacityAnimationItem(
            fromOpacity: reflection ? 0.42 : 1, toOpacity: 0,
            animation: timing(.cubicBezier(c1x: 0.40, c1y: 0.15, c2x: 0.48, c2y: 1.0)),
            childItems: [expand], frame: local, identity: nextID()
        )
        return List.encodeOffsetAnimationItem(
            from: .zero, to: CGSize(width: 0, height: radius * (reflection ? -0.05 : 0.38)),
            animation: timing(.easeIn), childItems: [fade], frame: frame, identity: nextID()
        )
    }
}
