// swiftc Shared/Scenes/AmbientScene.swift Tools/BakeAmbient.swift -o /tmp/BakeAmbient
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
            let name = scene == .flock ? "FlockSky" : scene.rawValue
            let source: String
            if scene == .cabin || scene == .hearth {
                source = """
                float3 radiance(texture2d<float> photo, float2 uv, float cycle) {
                    return photo.sample(surface, uv, level(1.0)).rgb;
                }
                """
            } else {
                source = try String(contentsOf: folder.appending(path: name + ".metal"), encoding: .utf8)
            }
            let photo = try loader.newTexture(
                URL: folder.appending(path: scene.rawValue + ".jpg"),
                options: [.SRGB: false, .generateMipmaps: true, .origin: MTKTextureLoader.Origin.topLeft]
            )
            try render(queue: queue, source: common + "\n" + source, photo: photo, name: scene.asset)
            if scene == .halloweenMoon {
                for band in 0...1 {
                    let code = "#define CLOUD_BAND \(band).0\n" + common + "\n" + source
                    try render(queue: queue, source: code, photo: photo, name: "Cloud\(band)", kernelName: "clouds")
                }
            } else if scene == .garden {
                try render(queue: queue, source: common + "\n" + source, photo: photo, name: "Bonsai", kernelName: "leaves")
            }
        }
        try bakeDetails()
    }

    private static func render(queue: MTLCommandQueue, source: String, photo: MTLTexture, name: String,
                               kernelName: String = "render") throws {
        let overlay = kernelName != "render"
        let size = CGSize(width: 960, height: 448)
        let device = queue.device
        let library = try device.makeLibrary(source: source, options: nil)
        guard let kernel = library.makeFunction(name: kernelName) else { throw RenderError.pipeline }
        let pipeline = try device.makeComputePipelineState(function: kernel)
        let width = Int(size.width)
        let height = Int(size.height)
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
        encoder.dispatchThreads(
            MTLSize(width: width, height: height, depth: 1),
            threadsPerThreadgroup: MTLSize(width: 16, height: 8, depth: 1)
        )
        encoder.endEncoding()
        buffer.commit()
        buffer.waitUntilCompleted()
        if let error = buffer.error { throw error }
        let type: UTType = overlay ? .png : .jpeg
        let alpha: CGImageAlphaInfo = overlay ? .premultipliedLast : .noneSkipLast
        let url = URL(filePath: "Shared/Scenes/\(name)").appendingPathExtension(overlay ? "png" : "jpg")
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
    static func bakeDetails() throws {
        func sprite(_ name: String, _ draw: (CGContext) -> Void) throws {
            let url = URL(filePath: "Shared/Scenes/\(name).png")
            guard let c = CGContext(data: nil, width: 256, height: 256, bitsPerComponent: 8, bytesPerRow: 0,
                                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
                  let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
            else { throw RenderError.output }
            draw(c)
            guard let image = c.makeImage() else { throw RenderError.output }
            CGImageDestinationAddImage(dest, image, nil)
            guard CGImageDestinationFinalize(dest) else { throw RenderError.output }
        }
        for name in ["Angelfish", "Tetra"] {
            guard let source = CGImageSourceCreateWithURL(URL(filePath: "Tools/Scenes/\(name).png") as CFURL, nil),
                  let fish = CGImageSourceCreateImageAtIndex(source, 0, nil) else { throw RenderError.output }
            try sprite(name) { $0.draw(fish, in: CGRect(x: 0, y: 0, width: 256, height: 256)) }
        }
        try sprite("Swallow") { c in
            c.setFillColor(gray: 0.08, alpha: 1)
            c.move(to: CGPoint(x: 0, y: 250))
            c.addQuadCurve(to: CGPoint(x: 128, y: 82), control: CGPoint(x: 90, y: 230))
            c.addQuadCurve(to: CGPoint(x: 256, y: 246), control: CGPoint(x: 168, y: 238))
            c.addQuadCurve(to: CGPoint(x: 128, y: 0), control: CGPoint(x: 176, y: 170))
            c.addQuadCurve(to: .init(x: 0, y: 250), control: .init(x: 80, y: 150))
            c.fillPath()
        }
        try sprite("Flame") { c in
            c.move(to: .init(x: 170, y: 256))
            c.addCurve(to: .init(x: 36, y: 40), control1: .init(x: 222, y: 160), control2: .init(x: -20, y: 122))
            c.addCurve(to: .init(x: 170, y: 256), control1: .init(x: 180, y: -50), control2: .init(x: 255, y: 68))
            c.clip()
            let colors = [CGColor(red: 1, green: 1, blue: 0.65, alpha: 1),
                          CGColor(red: 1, green: 0.48, blue: 0.01, alpha: 0.87),
                          CGColor(red: 1, green: 0.15, blue: 0, alpha: 0)]
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: nil)!
            c.drawLinearGradient(gradient, start: .zero, end: .init(x: 0, y: 256), options: [])
        }
        for name in ["Mist", "Glow", "Flake", "Ripple", "Bubble"] {
            try sprite(name) { c in
                if name == "Ripple" || name == "Bubble" {
                    c.setStrokeColor(gray: 1, alpha: 0.65)
                    c.setLineWidth(name == "Ripple" ? 3 : 12)
                    c.strokeEllipse(in: CGRect(x: 8, y: 8, width: 240, height: 240))
                    if name == "Bubble" {
                        c.setFillColor(gray: 1, alpha: 0.9)
                        c.fillEllipse(in: CGRect(x: 51, y: 161, width: 42, height: 42))
                    }
                    return
                }
                let color = name == "Glow" ? CGColor(red: 1, green: 0.58, blue: 0.05, alpha: 1) : CGColor(gray: 1, alpha: 1)
                let colors = [color, color.copy(alpha: name == "Flake" ? 1 : 0.35)!, color.copy(alpha: 0)!]
                let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: nil)!
                let center = CGPoint(x: 128, y: 128)
                c.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: 128, options: [])
            }
        }
    }
}
