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
            let name = scene == .flock ? "FlockSky" : scene.rawValue
            let source = try String(contentsOf: folder.appending(path: name + ".metal"), encoding: .utf8)
            let photo = try loader.newTexture(
                URL: folder.appending(path: scene.rawValue + ".jpg"),
                options: [.SRGB: false, .generateMipmaps: true, .origin: MTKTextureLoader.Origin.topLeft]
            )
            try render(
                queue: queue, source: common + "\n" + source, photo: photo,
                size: scene.tileSize, columns: scene.tileColumns, rows: scene.tileRows, name: scene.asset
            )
            if scene == .flock {
                let shader = try String(contentsOf: folder.appending(path: "Flock.metal"), encoding: .utf8)
                for flight in AmbientScene.flightDurations.indices {
                    try render(
                        queue: queue, source: shader, photo: nil, size: AmbientScene.flightSize,
                        columns: AmbientScene.columns, rows: AmbientScene.flightRows, name: "Flight\(flight)", flight: flight
                    )
                }
            }
        }
    }

    private static func render(
        queue: MTLCommandQueue, source: String, photo: MTLTexture?, size: CGSize,
        columns: Int, rows: Int, name: String, flight: Int? = nil
    ) throws {
        let device = queue.device
        let library = try device.makeLibrary(source: source, options: nil)
        guard let kernel = library.makeFunction(name: "render") else { throw RenderError.pipeline }
        let pipeline = try device.makeComputePipelineState(function: kernel)
        let width = Int(size.width) * columns
        let height = Int(size.height) * rows
        let spec = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false
        )
        spec.storageMode = .shared
        spec.usage = [.shaderWrite, .renderTarget]
        guard let texture = device.makeTexture(descriptor: spec),
              let buffer = queue.makeCommandBuffer(),
              let encoder = buffer.makeComputeCommandEncoder() else { throw RenderError.device }
        var tileSize = SIMD2<UInt32>(UInt32(size.width), UInt32(size.height))
        encoder.setComputePipelineState(pipeline)
        encoder.setTexture(photo, index: 0)
        encoder.setTexture(texture, index: 1)
        encoder.setBytes(&tileSize, length: MemoryLayout.size(ofValue: tileSize), index: 0)
        if let flight {
            let poses = Boids.poses(flight: flight, frames: columns * rows, duration: AmbientScene.flightDurations[flight])
            let birds = poses.withUnsafeBytes { bytes -> MTLBuffer? in
                guard let base = bytes.baseAddress else { return nil }
                return device.makeBuffer(bytes: base, length: bytes.count, options: .storageModeShared)
            }
            guard let birds else { throw RenderError.output }
            var count = UInt32(Boids.count)
            encoder.setBuffer(birds, offset: 0, index: 1)
            encoder.setBytes(&count, length: MemoryLayout<UInt32>.size, index: 2)
        }
        encoder.dispatchThreads(
            MTLSize(width: width, height: height, depth: 1),
            threadsPerThreadgroup: MTLSize(width: 16, height: 8, depth: 1)
        )
        encoder.endEncoding()
        if name == AmbientScene.aquarium.asset {
            try drawFish(buffer: buffer, library: library, texture: texture, tileSize: tileSize)
        }
        buffer.commit()
        buffer.waitUntilCompleted()
        if let error = buffer.error { throw error }
        let type: UTType = flight == nil ? .jpeg : .png
        let alpha: CGImageAlphaInfo = flight == nil ? .noneSkipLast : .premultipliedLast
        let url = URL(filePath: "Shared/Scenes/\(name)").appendingPathExtension(flight == nil ? "jpg" : "png")
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: alpha.rawValue
        ), let bytes = context.data,
        let output = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, 1, nil)
        else { throw RenderError.output }
        texture.getBytes(bytes, bytesPerRow: width * 4, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
        guard let image = context.makeImage() else { throw RenderError.output }
        let options = [kCGImageDestinationLossyCompressionQuality: 0.94] as CFDictionary
        CGImageDestinationAddImage(output, image, options)
        guard CGImageDestinationFinalize(output) else { throw RenderError.output }
        print("Rendered \(name)")
    }
}

extension BakeAmbient {
    private static func drawFish(
        buffer: MTLCommandBuffer, library: MTLLibrary, texture: MTLTexture, tileSize: SIMD2<UInt32>
    ) throws {
        let device = texture.device
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "swim")
        descriptor.fragmentFunction = library.makeFunction(name: "scales")
        let color = descriptor.colorAttachments[0]!
        color.pixelFormat = texture.pixelFormat
        color.isBlendingEnabled = true
        color.sourceRGBBlendFactor = .one
        color.destinationRGBBlendFactor = .oneMinusSourceAlpha
        let pipeline = try device.makeRenderPipelineState(descriptor: descriptor)
        let loader = MTKTextureLoader(device: device)
        let fish = try ["Angelfish", "Tetra"].map { name in
            try loader.newTexture(
                URL: URL(filePath: "Tools/Scenes/\(name).png"),
                options: [.SRGB: false, .generateMipmaps: true, .origin: MTKTextureLoader.Origin.topLeft]
            )
        }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].loadAction = .load
        pass.colorAttachments[0].storeAction = .store
        guard let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { throw RenderError.device }
        encoder.setRenderPipelineState(pipeline)
        encoder.setCullMode(.back)
        let columns = UInt32(texture.width) / tileSize.x
        let rows = UInt32(texture.height) / tileSize.y
        var grid = SIMD4<UInt32>(columns, rows, 32, 20)
        encoder.setVertexBytes(&grid, length: MemoryLayout.size(ofValue: grid), index: 0)
        encoder.setFragmentTextures(fish, range: 0..<fish.count)
        // Each fish has two sides, with a shared spine and a moving tail.
        encoder.drawPrimitives(
            type: .triangle, vertexStart: 0, vertexCount: 6 * Int(grid.z * grid.w),
            instanceCount: Int(columns * rows) * 12 * 2
        )
        encoder.endEncoding()
    }
}
