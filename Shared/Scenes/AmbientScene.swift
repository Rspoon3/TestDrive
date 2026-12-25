import CoreGraphics
import Foundation

nonisolated enum AmbientScene: String, CaseIterable, Sendable {
    case garden = "Garden"
    case hearth = "Hearth"

    static let columns = 8
    static let rows = 6
    static let frames = columns * rows
    static let width = 480
    static let height = 224

    var duration: Double { self == .garden ? 4 : 2.4 }
    var asset: String { rawValue + "Loop" }

    func frameSize(for viewport: CGSize) -> CGSize {
        let scale = max(viewport.width / Double(Self.width - 4), viewport.height / Double(Self.height - 4))
        return CGSize(width: Double(Self.width) * scale, height: Double(Self.height) * scale)
    }
}
