import Metal
import SwiftUI
import Testing
@testable import TestDrive

@MainActor
struct WheelRendererTests {
    @Test func payRendererCanSwapInTheActualTotal() throws {
        let device = try #require(MTLCreateSystemDefaultDevice())
        let batch = try #require(PaySpinBatch(spins: PayExample.spins, winningIndices: PayExample.winners))
        let layout = SpinLayout(size: CGSize(width: 669, height: 951), insets: EdgeInsets(), isCombined: true)
        let renderer = try WheelRenderer(device: device, model: SpinAndWinModel(), points: batch.tiles,
                                         layout: layout, batch: batch)
        let draw = batch.draw()
        #expect(draw.tiles[draw.winningIndex] == 4_275)
        try renderer.updateLabels(draw.tiles)
        try renderer.updateLabels(batch.tiles)
    }

    @Test func createsPipelineAndLoadsBundledShaders() throws {
        let device = try #require(MTLCreateSystemDefaultDevice())
        let layout = SpinLayout(size: CGSize(width: 402, height: 874), insets: EdgeInsets())
        _ = try WheelRenderer(
            device: device, model: SpinAndWinModel(), points: [0, 25, 25, .max], layout: layout
        )
    }

    @Test func largePrizeListsReuseGlyphTexture() throws {
        let device = try #require(MTLCreateSystemDefaultDevice())
        let sample = [0, 17, 87_654, Int.min, Int.max]
        let small = try PointLabels(device: device, points: sample)
        let many = try PointLabels(device: device, points: Array(repeating: sample, count: 500).flatMap { $0 })
        #expect(small.atlas.width == many.atlas.width)
        #expect(small.atlas.height == many.atlas.height)
        #expect(small.indices.length < many.indices.length)

        var pixels = [UInt8](repeating: 0, count: small.atlas.width * small.atlas.height)
        small.atlas.getBytes(&pixels, bytesPerRow: small.atlas.width, from:
            MTLRegionMake2D(0, 0, small.atlas.width, small.atlas.height), mipmapLevel: 0)
        #expect(pixels.contains { $0 > 0 })
    }
}
