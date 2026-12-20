import CoreText
import Metal
import UIKit

/// Two transparent, high-resolution lettering plates. Like PointLabels, these are
/// typeset only when the prize configuration changes. Metal animates the plates.
struct PayArtwork {
    let texture: MTLTexture

    init(device: MTLDevice, batch: PaySpinBatch) throws {
        let scale = 3
        let width = 400 * scale, height = 600 * scale
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false
        )
        guard let texture = device.makeTexture(descriptor: descriptor),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let pixels = context.data else { throw WheelRenderer.RenderError.noArtwork }
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: CGFloat(scale), y: -CGFloat(scale))
        context.setLineJoin(.round)
        context.setLineCap(.round)

        // Header occupies the first 200 units, the win presentation the remaining 400.
        Self.gold("\(batch.count)×", centerY: 54, width: 195, height: 81, tilt: -0.085, in: context)
        Self.caption("PAY SPINS COMBINED", center: CGPoint(x: 200, y: 122), width: 212, height: 15, in: context)
        let low = batch.range.lowerBound.formatted()
        let high = batch.range.upperBound.formatted()
        let amount = low == high ? low : "\(low) – \(high)"
        Self.caption("\(amount) pts", center: CGPoint(x: 200, y: 170), width: 314, height: 21, in: context)
        Self.gold("BIG WIN!", centerY: 300, width: 309, height: 63, tilt: -0.048, in: context)
        Self.caption("FROM \(batch.count) PAY SPINS", center: CGPoint(x: 200, y: 480), width: 213, height: 17, in: context)

        texture.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0,
                        withBytes: pixels, bytesPerRow: width * 4)
        self.texture = texture
    }

    /// Shape a localized string first, then fit its ink bounds to the marquee.
    private static func lettering(_ text: String, width: CGFloat, height: CGFloat) -> CGPath {
        let font = UIFont.systemFont(ofSize: 100, weight: .black)
        let rounded = UIFont(descriptor: font.fontDescriptor.withDesign(.rounded) ?? font.fontDescriptor, size: 100)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: rounded]))
        let path = CGMutablePath()
        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            let attributes = CTRunGetAttributes(run) as NSDictionary
            let runFont = attributes[kCTFontAttributeName] as! CTFont
            for i in 0..<CTRunGetGlyphCount(run) {
                var glyph: CGGlyph = 0
                var origin = CGPoint.zero
                CTRunGetGlyphs(run, CFRange(location: i, length: 1), &glyph)
                CTRunGetPositions(run, CFRange(location: i, length: 1), &origin)
                if let outline = CTFontCreatePathForGlyph(runFont, glyph, nil) {
                    path.addPath(outline, transform: CGAffineTransform(translationX: origin.x, y: origin.y))
                }
            }
        }
        let box = path.boundingBoxOfPath
        let scale = min(width / max(box.width, 1), height / max(box.height, 1))
        var transform = CGAffineTransform(scaleX: scale, y: -scale).translatedBy(x: -box.midX, y: -box.midY)
        return path.copy(using: &transform) ?? path
    }

    private static func caption(_ text: String, center: CGPoint, width: CGFloat, height: CGFloat, in c: CGContext) {
        let path = lettering(text, width: width, height: height)
        c.saveGState()
        c.translateBy(x: center.x, y: center.y)
        c.setShadow(offset: CGSize(width: 0, height: -1.6), blur: 1, color: UIColor.black.withAlphaComponent(0.32).cgColor)
        c.setFillColor(UIColor.white.cgColor)
        c.addPath(path)
        c.fillPath()
        c.restoreGState()
    }

    private static func gold(_ text: String, centerY: CGFloat, width: CGFloat, height: CGFloat,
                             tilt: CGFloat, in c: CGContext) {
        let path = lettering(text, width: width, height: height)
        c.saveGState()
        c.translateBy(x: 200, y: centerY)
        c.rotate(by: tilt)
        c.concatenate(CGAffineTransform(a: 1, b: 0, c: -0.12, d: 1, tx: 0, ty: 0))
        func layer(_ y: CGFloat, _ stroke: CGFloat, _ color: UIColor) {
            c.saveGState()
            c.translateBy(x: 0, y: y)
            c.setLineWidth(stroke)
            c.setFillColor(color.cgColor)
            c.setStrokeColor(color.cgColor)
            c.addPath(path)
            c.drawPath(using: .fillStroke)
            c.restoreGState()
        }
        layer(7, 18, UIColor(red: 0.22, green: 0.02, blue: 0.42, alpha: 1))
        layer(3, 15, UIColor(red: 0.58, green: 0.08, blue: 0.72, alpha: 1))
        layer(6, 9, UIColor(red: 0.92, green: 0.24, blue: 0.03, alpha: 1))
        layer(2, 9, .orange)
        layer(-1, 5, UIColor(red: 1, green: 1, blue: 0.82, alpha: 1))
        c.addPath(path)
        c.clip()
        let colors: [CGFloat] = [1,1,0.96,1, 1,0.94,0.35,1, 1,0.73,0.02,1, 1,0.91,0.05,1, 1,0.57,0.005,1]
        if let gradient = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: colors,
                                     locations: [0, 0.43, 0.46, 0.72, 1], count: 5) {
            c.drawLinearGradient(gradient, start: CGPoint(x: 0, y: -height/2),
                                 end: CGPoint(x: 0, y: height/2), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        c.restoreGState()
    }
}
