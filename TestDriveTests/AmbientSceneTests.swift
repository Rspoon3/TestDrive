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
            switch scene {
            case .hourglass:
                #expect(layers.count == 2)
                #expect(layers[1].columns * layers[1].rows == 300)
            case .flock, .hearth:
                #expect(background.columns * background.rows == 48)
                #expect(layers.count == (scene == .flock ? 4 : 1))
                for flight in layers.dropFirst() {
                    #expect(flight.columns * flight.rows == 160)
                    #expect(flight.driftDuration > 0)
                }
            default:
                #expect(layers.count == 1)
                #expect(background.columns == 1 && background.rows == 1)
                let sprites = scene.sprites(in: background.tile, animated: true)
                #expect(!sprites.isEmpty)
                #expect(sprites.allSatisfy { !$0.frame.isEmpty && $0.duration > 0 && $0.pulse > 0 })
            }
            let url = try #require(URL(string: "testdrive://scene"))
            for placeholder in [false, true] {
                let data = try scene.compile(request: .init(targetSize: size, isPlaceholder: placeholder),
                                             url: url, animate: true)
                let windows = try verifySceneEffects(in: data, fireplace: scene == .hearth)
                if scene == .hearth {
                    #expect(windows == (placeholder ? 0 : 47))
                    continue
                }
                let expected = layers.reduce(0) { $0 + ($1.rows > 1 ? $1.rows * $1.columns : 0) }
                #expect(windows == (placeholder ? 0 : expected))
            }
        }
    }

    // A valid container alone does not guarantee a decodable display list. Check
    // the mask contents too, counting the animated windows that select the frames.
    private func verifySceneEffects(in data: Data, fireplace: Bool) throws -> Int {
        let reader = try ChronoArchiveReader(data: data)
        let metadata = try reader.decodeMetadata()
        let index = try #require(metadata.stateAttachments.first)
        let state = try reader.attachmentData(at: index)

        func messages(_ data: Data, tag: UInt64) throws -> [Data] {
            let fields = try #require(ChronoProtobufReader.decodeFields(from: data))
            return fields.compactMap { field in
                guard field.tag == tag, case let .lengthDelimited(bytes) = field.value else { return nil }
                return bytes
            }
        }

        var windows = 0
        func checkList(_ list: Data, insideMask: Bool = false) throws {
            let items = try messages(list, tag: 1)
            #expect(!items.isEmpty)
            for item in items {
                for content in try messages(item, tag: 1) {
                    for value in try messages(content, tag: 1) {
                        let unsupportedFills = try messages(value, tag: 5)
                        #expect(unsupportedFills.isEmpty)
                    }
                }
                for effect in try messages(item, tag: 2) {
                    let value = try #require(try messages(effect, tag: 1).first)
                    if insideMask {
                        windows += try messages(value, tag: 11).count
                    }
                    for mask in try messages(value, tag: 6) {
                        let contents = try #require(try messages(mask, tag: 1).first)
                        try checkList(contents, insideMask: true)
                    }
                    for children in try messages(effect, tag: 2) {
                        try checkList(children)
                    }
                }
            }
        }
        let root = try #require(try messages(state, tag: 2).first)
        if fireplace {
            // The first child of the widget URL modifier must be an unmasked image.
            let widget = try #require(try messages(root, tag: 1).first)
            let modifier = try #require(try messages(widget, tag: 2).first)
            let children = try #require(try messages(modifier, tag: 2).first)
            let backing = try #require(try messages(children, tag: 1).first)
            let content = try #require(try messages(backing, tag: 1).first)
            let value = try #require(try messages(content, tag: 1).first)
            let images = try messages(value, tag: 2)
            #expect(images.count == 1)
        }
        try checkList(root)
        return windows
    }
}
