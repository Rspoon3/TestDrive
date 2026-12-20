import Metal
import UIKit

/// Stores formatted prizes as glyph indices. Texture size depends only on the alphabet,
/// so more prizes never require a taller texture or new text rendering during a spin.
struct PointLabels {
    let atlas: MTLTexture
    let indices: MTLBuffer

    init(device: MTLDevice, points: [Int]) throws {
        var alphabet = [Character]()
        var glyphs = [Character: UInt32]()
        var offsets = [UInt32]()
        var text = [UInt32]()
        for value in points {
            offsets.append(UInt32(points.count + 1 + text.count))
            for character in value.formatted() {
                if glyphs[character] == nil {
                    glyphs[character] = UInt32(alphabet.count)
                    alphabet.append(character)
                }
                // Use half-digit cells: a grouping separator takes one, a digit two.
                // Encode the glyph and cell side together for a single lookup per pixel.
                let glyph = glyphs[character, default: 0] << 2
                if character.isNumber {
                    text.append(glyph)
                    text.append(glyph | 2)
                } else {
                    text.append(glyph | 1)
                }
            }
        }
        offsets.append(UInt32(points.count + 1 + text.count))
        let data = offsets + text
        guard let buffer = device.makeBuffer(bytes: data, length: data.count * MemoryLayout<UInt32>.stride) else {
            throw CocoaError(.fileReadTooLarge)
        }
        indices = buffer

        let width = max(1, alphabet.count) * 64
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .r8Unorm, width: width, height: 96, mipmapped: false
        )
        guard let texture = device.makeTexture(descriptor: descriptor),
              let context = CGContext(data: nil, width: width, height: 96, bitsPerComponent: 8,
                                      bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
                                      bitmapInfo: CGImageAlphaInfo.none.rawValue),
              let pixels = context.data else { throw CocoaError(.fileReadTooLarge) }
        context.translateBy(x: 0, y: 96)
        context.scaleBy(x: 1, y: -1)
        UIGraphicsPushContext(context)
        defer { UIGraphicsPopContext() }
        let font = UIFont.monospacedDigitSystemFont(ofSize: 64, weight: .heavy)
        let style: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UIColor.white]
        for (index, character) in alphabet.enumerated() {
            let glyph = String(character) as NSString
            let bounds = glyph.size(withAttributes: style)
            let center = CGFloat(index * 64 + 32)
            glyph.draw(at: CGPoint(x: center - bounds.width / 2, y: 48 - bounds.height / 2), withAttributes: style)
        }
        texture.replace(region: MTLRegionMake2D(0, 0, width, 96), mipmapLevel: 0, withBytes: pixels, bytesPerRow: width)
        atlas = texture
    }
}
