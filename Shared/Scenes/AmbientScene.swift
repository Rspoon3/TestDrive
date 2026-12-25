import CoreGraphics
import Foundation

nonisolated enum AmbientScene: String, CaseIterable, Sendable {
    case fireworks = "Fireworks"
    case garden = "Garden"
    case hearth = "Hearth"
    case cabin = "Cabin"
    case hourglass = "Hourglass"

    static let columns = 8
    static let rows = 6
    static let frames = columns * rows
    static let width = 480
    static let height = 224

    var duration: Double {
        switch self {
        case .fireworks: 3
        case .garden: 4
        case .hearth: 2.4
        case .cabin: 3
        case .hourglass: 300
        }
    }
    var asset: String { rawValue + "Loop" }

    func frameSize(for viewport: CGSize) -> CGSize {
        let scale = max(viewport.width / Double(Self.width - 4), viewport.height / Double(Self.height - 4))
        return CGSize(width: Double(Self.width) * scale, height: Double(Self.height) * scale)
    }

    struct Layer {
        let filename: String
        let columns: Int
        let rows: Int
        let pixels: CGSize
        let duration: Double
        let viewport: CGRect
        let tile: CGRect
    }

    func layers(for size: CGSize) -> [Layer] {
        let compact = size.width < 1.5 * size.height
        let height = self == .hourglass && compact ? size.height * 0.78 : size.height
        let viewport = CGRect(x: 0, y: 0, width: size.width, height: height)
        let frame = frameSize(for: viewport.size)
        let origin = CGPoint(x: self == .hourglass && compact ? 0 : (size.width - frame.width) / 2,
                             y: (height - frame.height) / 2)
        let resolution = self == .hourglass ? 2 : 1
        let image = Layer(
            filename: asset + ".jpg", columns: self == .hourglass ? 1 : Self.columns,
            rows: self == .hourglass ? 1 : Self.rows,
            pixels: CGSize(width: Self.width * resolution, height: Self.height * resolution),
            duration: duration, viewport: viewport, tile: CGRect(origin: origin, size: frame)
        )
        guard self == .hourglass else { return [image] }
        let dialWidth = compact ? size.width * 0.51 : size.width * 0.43
        let dialSize = CGSize(width: dialWidth, height: dialWidth / 3)
        let dial = CGRect(
            x: size.width * (compact ? 0.5 : 0.708) - dialWidth / 2,
            y: size.height * (compact ? 0.884 : 0.5) - dialSize.height / 2,
            width: dialWidth, height: dialSize.height
        )
        return [
            image,
            Layer(filename: "HourglassDial.png", columns: 20, rows: 15, pixels: CGSize(width: 192, height: 64),
                  duration: duration, viewport: dial, tile: CGRect(origin: .zero, size: dial.size)),
        ]
    }
}
