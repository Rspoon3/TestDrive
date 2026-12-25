import ChronoArchiveKit
import Foundation

/// An invisible node that splits the compiler's static-layer batches.
///
/// `ChronoArchiveCompiler` merges consecutive static nodes into one full-canvas image. When the second-by-second
/// digits share an image with the unchanging dial, every timeline entry stores its own copy of the dial.
/// Placing a separator between them makes the constant layer byte-identical across entries, so it is stored once.
nonisolated enum LayerSeparator {
    /// A one-point group containing a fully transparent dot.
    static let node: ChronoNode = ChronoNode.effectGroup(x: 0, y: 0, width: 1, height: 1) {
        ChronoNode.circle(.init(cx: 0.5, cy: 0.5, radius: 0.5, fill: "#00000000"))
    }
}
