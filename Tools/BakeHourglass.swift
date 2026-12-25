import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

@main
struct BakeHourglass {
    static func main() throws {
        let font = CTFontCreateWithName("AvenirNext-Medium" as CFString, 52, nil)
        let gold = CGColor(srgbRed: 1, green: 0.86, blue: 0.61, alpha: 1)
        let attributes: [CFString: Any] = [
            kCTFontAttributeName: font, kCTForegroundColorAttributeName: gold,
        ]
        try sheet(name: "HourglassDial", width: 192, height: 64, columns: 20, rows: 15) { context, i in
            let seconds = 300 - i
            let digits = [seconds / 600, seconds / 60 % 10, -1, seconds / 10 % 6, seconds % 10]
            for (index, digit) in digits.enumerated() {
                let char = digit < 0 ? ":" : String(digit)
                let text = CFAttributedStringCreate(nil, char as CFString, attributes as CFDictionary)!
                let line = CTLineCreateWithAttributedString(text)
                let x = [30.0, 66, 96, 126, 162][index]
                context.textPosition = CGPoint(x: x - CTLineGetTypographicBounds(line, nil, nil, nil) / 2, y: 17)
                CTLineDraw(line, context)
            }
            context.setFillColor(CGColor(srgbRed: 1, green: 0.78, blue: 0.4, alpha: 0.2))
            context.fill(CGRect(x: 15, y: 4, width: 162, height: 2))
            context.setFillColor(gold)
            context.fill(CGRect(x: 15, y: 4, width: 162 * Double(seconds) / 300, height: 2))
        }
    }

    static func sheet(
        name: String, width: Int, height: Int, columns: Int, rows: Int, draw: (CGContext, Int) -> Void
    ) throws {
        let url = URL(filePath: "Shared/Scenes/\(name).png")
        guard let context = CGContext(
            data: nil, width: width * columns, height: height * rows, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ), let output = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        for i in 0..<(columns * rows) {
            context.saveGState()
            context.translateBy(x: CGFloat(i % columns * width), y: CGFloat((rows - 1 - i / columns) * height))
            context.clip(to: CGRect(x: 0, y: 0, width: width, height: height))
            draw(context, i)
            context.restoreGState()
        }
        guard let image = context.makeImage() else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationAddImage(output, image, nil)
        guard CGImageDestinationFinalize(output) else { throw CocoaError(.fileWriteUnknown) }
    }
}
