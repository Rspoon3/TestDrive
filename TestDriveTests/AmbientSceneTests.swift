import ChronoArchiveKit
import CoreGraphics
import Foundation
import Testing
@testable import TestDrive

struct AmbientSceneTests {
    @Test(arguments: AmbientScene.allCases)
    func sceneLayers(_ scene: AmbientScene) throws {
        for size in [CGSize(width: 158, height: 158), CGSize(width: 338, height: 158)] {
            let layers = scene.layers(for: size)
            let background = try #require(layers.first)
            #expect(background.columns == 1 && background.rows == 1)
            if scene == .hourglass {
                #expect(layers.count == 2)
                #expect(layers[1].columns * layers[1].rows == 300)
                continue
            }
            #expect(layers.count == 1)
            let sprites = scene.sprites(in: background.tile, animated: true)
            #expect(!sprites.isEmpty)
            #expect(sprites.allSatisfy { !$0.frame.isEmpty && $0.duration > 0 && $0.pulse > 0 })
            let url = try #require(URL(string: "testdrive://scene"))
            for placeholder in [false, true] {
                let data = try scene.compile(request: .init(targetSize: size, isPlaceholder: placeholder),
                                             url: url, animate: true)
                #expect(!data.isEmpty)
            }
        }
    }
}
