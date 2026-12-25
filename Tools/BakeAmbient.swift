import Foundation
import ImageIO
import MetalKit
import UniformTypeIdentifiers

@main
struct BakeAmbient {
    enum RenderError: Error { case device, pipeline, output }

    static func main() throws {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            throw RenderError.device
        }
        let loader = MTKTextureLoader(device: device)
        let folder = URL(filePath: "Tools/Scenes", directoryHint: .isDirectory)
        let common = try String(contentsOf: folder.appending(path: "Scene.metal"), encoding: .utf8)
        for scene in AmbientScene.allCases where CommandLine.arguments.count == 1 || CommandLine.arguments.contains(scene.rawValue) {
            if scene == .fireworks { continue } // Uses the SpriteKit renderer in BakeFireworks.swift.
            let source = try String(contentsOf: folder.appending(path: scene.rawValue + ".metal"), encoding: .utf8)
            let library = try device.makeLibrary(source: common + "\n" + source, options: nil)
            guard let kernel = library.makeFunction(name: "render") else { throw RenderError.pipeline }
            let pipeline = try device.makeComputePipelineState(function: kernel)
            let photo = try loader.newTexture(
                URL: folder.appending(path: scene.rawValue + ".jpg"),
                options: [.SRGB: false, .generateMipmaps: true, .origin: MTKTextureLoader.Origin.topLeft]
            )
            let width = AmbientScene.width * (scene == .hourglass ? 2 : AmbientScene.columns)
            let height = AmbientScene.height * (scene == .hourglass ? 2 : AmbientScene.rows)
            let spec = MTLTextureDescriptor.texture2DDescriptor(
                pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false
            )
            spec.storageMode = .shared
            spec.usage = .shaderWrite
            guard let texture = device.makeTexture(descriptor: spec),
                  let buffer = queue.makeCommandBuffer(),
                  let encoder = buffer.makeComputeCommandEncoder() else { throw RenderError.device }
            var tileSize = SIMD2<UInt32>(UInt32(AmbientScene.width), UInt32(AmbientScene.height))
            if scene == .hourglass { tileSize = SIMD2(UInt32(width), UInt32(height)) }
            encoder.setComputePipelineState(pipeline)
            encoder.setTexture(photo, index: 0)
            encoder.setTexture(texture, index: 1)
            encoder.setBytes(&tileSize, length: MemoryLayout.size(ofValue: tileSize), index: 0)
            encoder.dispatchThreads(
                MTLSize(width: width, height: height, depth: 1),
                threadsPerThreadgroup: MTLSize(width: 16, height: 8, depth: 1)
            )
            encoder.endEncoding()
            buffer.commit()
            buffer.waitUntilCompleted()
            if let error = buffer.error { throw error }
            let url = URL(filePath: "Shared/Scenes/\(scene.asset).jpg")
            guard let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            ), let bytes = context.data,
            let output = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil)
            else { throw RenderError.output }
            texture.getBytes(bytes, bytesPerRow: width * 4, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
            guard let image = context.makeImage() else { throw RenderError.output }
            let options = [kCGImageDestinationLossyCompressionQuality: 0.94] as CFDictionary
            CGImageDestinationAddImage(output, image, options)
            guard CGImageDestinationFinalize(output) else { throw RenderError.output }
            print("Rendered \(scene.asset)")
        }
    }
}
