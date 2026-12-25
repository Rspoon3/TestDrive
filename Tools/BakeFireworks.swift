import Foundation
import ImageIO
import MetalKit
import UniformTypeIdentifiers

// swiftc Shared/Fireworks/CityFireworks.swift TestDrive/WidgetGallery/CityFireworksMetal.swift Tools/BakeFireworks.swift -o /tmp/BakeFireworks
@main
struct BakeFireworks {
    static func main() throws {
        let file = URL(filePath: "Tools/Scenes/Fireworks.jpg")
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(),
              let source = CGImageSourceCreateWithURL(file as CFURL, nil) else { throw CocoaError(.fileReadUnknown) }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: 676,
        ]
        guard let city = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        try save(city, name: CityFireworks.skyline)
        let skyline = try MTKTextureLoader(device: device).newTexture(
            URL: URL(filePath: "Shared/Fireworks/\(CityFireworks.skyline).png"),
            options: [.SRGB: false, .origin: MTKTextureLoader.Origin.topLeft]
        )
        let renderer = try CityFireworksMetal(device: device)
        try render(queue: queue, name: CityFireworks.still, width: 676, height: 316) { encoder in
            renderer.render(in: encoder, size: CGSize(width: 676, height: 316), skyline: skyline, time: 1.39)
        }

        for color in 0..<4 {
            let width = color == 0 ? 268 : 160
            let side = Float(width)
            try render(queue: queue, name: "CityBurst\(color)", width: width, height: width) { encoder in
                renderer.draw(
                    in: encoder, size: SIMD2(repeating: side), center: SIMD2(repeating: side / 2),
                    radius: side * 0.48, color: color, age: 0.8, seed: color + 1
                )
            }
        }
    }

    static func render(
        queue: MTLCommandQueue, name: String, width: Int, height: Int,
        draw: (MTLRenderCommandEncoder) -> Void
    ) throws {
        let spec = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false
        )
        spec.storageMode = .shared
        spec.usage = .renderTarget
        let pass = MTLRenderPassDescriptor()
        guard let texture = queue.device.makeTexture(descriptor: spec),
              let buffer = queue.makeCommandBuffer() else { throw CocoaError(.fileWriteUnknown) }
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0)
        pass.colorAttachments[0].storeAction = .store
        guard let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { throw CocoaError(.fileWriteUnknown) }
        draw(encoder)
        encoder.endEncoding()
        buffer.commit()
        buffer.waitUntilCompleted()
        if let error = buffer.error { throw error }

        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ), let bytes = context.data else { throw CocoaError(.fileWriteUnknown) }
        texture.getBytes(bytes, bytesPerRow: width*4, from: MTLRegionMake2D(0,0,width,height), mipmapLevel: 0)
        guard let image = context.makeImage() else { throw CocoaError(.fileWriteUnknown) }
        try save(image, name: name)
    }

    static func save(_ image: CGImage, name: String) throws {
        let url = URL(filePath: "Shared/Fireworks/\(name).png")
        guard let output = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationAddImage(output, image, nil)
        guard CGImageDestinationFinalize(output) else { throw CocoaError(.fileWriteUnknown) }
    }
}
