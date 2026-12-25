// From the project root, run these commands after changing the lighting shader.
// swiftc TestDrive/WidgetGallery/FlapLighting.swift Tools/BakeFlapLighting.swift -o /tmp/BakeFlapLighting
// /tmp/BakeFlapLighting

import CoreGraphics
import Foundation
import ImageIO
import Metal
import UniformTypeIdentifiers

/// Bake two lighting samples so the extension can use them without GPU access.
@main
struct BakeFlapLighting {
    static func main() throws {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            throw BakeError.noGPU
        }
        let pipeline = try FlapLighting.pipeline(device: device, format: .rgba8Unorm, fragment: "bakeLighting")
        let width = 138, height = 204
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false
        )
        descriptor.storageMode = .shared
        descriptor.usage = .renderTarget
        guard let texture = device.makeTexture(descriptor: descriptor) else { throw BakeError.noGPU }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].storeAction = .store

        for (name, value) in ["FlapRest": Float(0), "FlapTilt": Float(1)] {
            var tilt = value
            guard let buffer = queue.makeCommandBuffer(),
                  let encoder = buffer.makeRenderCommandEncoder(descriptor: pass)
            else { throw BakeError.noGPU }
            encoder.setRenderPipelineState(pipeline)
            encoder.setFragmentBytes(&tilt, length: MemoryLayout<Float>.size, index: 0)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            encoder.endEncoding()
            buffer.commit()
            buffer.waitUntilCompleted()
            if let error = buffer.error { throw error }

            let url = URL(filePath: "Shared/\(name).png")
            guard let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ), let bytes = context.data,
            let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
            else { throw BakeError.encoding }
            texture.getBytes(bytes, bytesPerRow: width * 4, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
            guard let image = context.makeImage() else { throw BakeError.encoding }
            CGImageDestinationAddImage(destination, image, nil)
            guard CGImageDestinationFinalize(destination) else { throw BakeError.encoding }
        }
    }

    enum BakeError: Error {
        case noGPU, encoding
    }
}
