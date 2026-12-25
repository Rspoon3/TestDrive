import ChronoArchiveKit
import CoreGraphics
import Foundation

nonisolated extension HourglassSand {
    func archiveItem(writer: ChronoArchiveWriter, animated: Bool) throws -> Data {
        typealias List = DisplayListArchiveBuilder
        let bounds = CGRect(origin: .zero, size: viewport.size)
        var nextID: UInt32 = 300
        func encode(_ node: Node) throws -> Data {
            let id = nextID
            nextID += 1
            switch node {
            case let .image(name, frame):
                guard let url = Bundle.main.url(forResource: name, withExtension: "png") else {
                    throw ChronoArchiveError.rasterizationFailed("Missing \(name).png")
                }
                let scale = 360 / frame.width
                return List.encodeImageItem(
                    pngAttachmentIndex: writer.addAttachment(try Data(contentsOf: url)), scale: scale,
                    pixelSize: CGSize(width: 360, height: (frame.height * scale).rounded()),
                    frame: frame, identity: id
                )
            case let .grain(color, frame):
                return List.encodeColorFillItem(color: color, frame: frame, identity: id)
            case let .clip(mask, children):
                return try List.encodeMaskItem(
                    maskItems: [encode(mask)], childItems: children.map(encode), frame: bounds, identity: id
                )
            case let .move(motion, children):
                let items = try children.map(encode)
                guard animated else {
                    return List.encodeCompositingGroupItem(childItems: items, frame: bounds, identity: id)
                }
                return List.encodeOffsetAnimationItem(
                    from: .zero, to: CGSize(width: motion.x, height: motion.y),
                    animation: .init(
                        duration: motion.duration, curve: motion.curve, delay: motion.delay,
                        repeatForever: true, autoreverses: false
                    ),
                    childItems: items, frame: bounds, identity: id
                )
            }
        }
        return try List.encodeCompositingGroupItem(childItems: nodes.map(encode), frame: viewport, identity: 299)
    }
}
