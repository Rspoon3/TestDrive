import UIKit
import ImageIO
import Metal
import UniformTypeIdentifiers

// Build alongside MessageEffectsLab/App/Recreated/Rendering/{Firework*,ReconstructedFireworksScene*}.swift.
@main @MainActor
struct BakeFireworks {
    static func main() throws {
        let cityURL = URL(filePath: "Tools/Scenes/Fireworks.jpg")
        guard let device = MTLCreateSystemDefaultDevice(),
              let source = CGImageSourceCreateWithURL(cityURL as CFURL, nil),
              let skyline = CGImageSourceCreateImageAtIndex(source, 0, nil) else { throw CocoaError(.fileReadUnknown) }
        let width = AmbientScene.width
        let height = AmbientScene.height
        let columns = AmbientScene.columns
        let rows = AmbientScene.rows
        let size = CGSize(width: 1485, height: 693)
        let directory = URL(filePath: "../MessageEffectsLab/build/FireworkAssets", directoryHint: .isDirectory)
        let renderer = try FireworksRenderer(device: device, size: size, resourceDirectory: directory)
        let tile = CGRect(x: 0, y: 0, width: width, height: height)
        let period = AmbientScene.fireworks.duration
        let frames = AmbientScene.frames
        guard let fade = CGContext(
            data: nil, width: 1, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { throw CocoaError(.fileWriteUnknown) }
        for y in 0..<height {
            let t = min(1, max(0, (CGFloat(y) - 54) / 46))
            fade.setFillColor(CGColor(gray: 1, alpha: t * t * (3 - 2 * t)))
            fade.fill(CGRect(x: 0, y: y, width: 1, height: 1))
        }
        guard let skyMask = fade.makeImage() else { throw CocoaError(.fileWriteUnknown) }

        guard let atlas = CGContext(
            data: nil, width: width * columns, height: height * rows,
            bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { throw CocoaError(.fileWriteUnknown) }
        atlas.interpolationQuality = .high
        // Fold the six-second scene into two overlapping passes so the fading trails bridge the loop.
        for i in 0..<(2 * frames) {
            try autoreleasepool {
                let time = Double(i) * period / Double(frames)
                renderer.advance(to: time, size: size)
                renderer.scene.backgroundColor = .clear
                guard let burst = renderer.image(scale: 1) else { throw CocoaError(.fileReadUnknown) }
                let index = (i + frames - 20) % frames
                atlas.saveGState()
                defer { atlas.restoreGState() }
                atlas.translateBy(x: CGFloat(index % columns * width), y: CGFloat((rows - index / columns - 1) * height))
                atlas.clip(to: tile)
                if i < frames { atlas.draw(skyline, in: tile) }
                atlas.setBlendMode(.screen)
                atlas.saveGState()
                atlas.clip(to: tile, mask: skyMask)
                atlas.draw(burst, in: tile)
                atlas.restoreGState()
                for row in 0..<26 {
                    atlas.saveGState()
                    atlas.clip(to: CGRect(x: 0, y: row, width: width, height: 1))
                    atlas.setAlpha(0.38)
                    let ripple = 4.5 * sin(Double(row) * 4.7 + Double(i) * .pi / 12)
                    atlas.translateBy(x: ripple, y: 36 + ripple * 0.42)
                    atlas.scaleBy(x: 1, y: -0.17)
                    atlas.draw(burst, in: tile)
                    atlas.restoreGState()
                }
            }
        }
        let url = URL(filePath: "Shared/Scenes/FireworksLoop.jpg")
        guard let image = atlas.makeImage(),
              let output = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationAddImage(output, image, [kCGImageDestinationLossyCompressionQuality: 0.95] as CFDictionary)
        guard CGImageDestinationFinalize(output) else { throw CocoaError(.fileWriteUnknown) }
    }
}
