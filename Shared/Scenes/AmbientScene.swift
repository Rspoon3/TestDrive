import CoreGraphics
import Foundation

nonisolated enum AmbientScene: String, CaseIterable, Sendable {
    case aquarium = "Aquarium"
    case halloweenMoon = "HalloweenMoon"
    case flock = "Flock"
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

    static let flightDurations = [5.31, 5.67, 5.02, 4.86, 4.53, 4.32]
    static let flightSize = CGSize(width: 360, height: 168)
    static let flightRows = 20
    static let flightPlaybackRate = 0.5

    var tileSize: CGSize {
        switch self {
        case .hourglass: CGSize(width: Self.width * 2, height: Self.height * 2)
        case .aquarium: CGSize(width: 384, height: 180)
        default: CGSize(width: Self.width, height: Self.height)
        }
    }

    var tileRows: Int {
        switch self {
        case .aquarium: 14
        case .halloweenMoon: 18
        case .hourglass: 1
        default: Self.rows
        }
    }

    var tileColumns: Int { self == .hourglass ? 1 : Self.columns }

    var duration: Double {
        switch self {
        case .aquarium: 7
        case .halloweenMoon: 21.6
        case .flock: 12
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
        var drift: CGSize = .zero
        var driftDuration: Double = 0
    }

    func layers(for size: CGSize) -> [Layer] {
        let compact = size.width < 1.5 * size.height
        let height = self == .hourglass && compact ? size.height * 0.78 : size.height
        let viewport = CGRect(x: 0, y: 0, width: size.width, height: height)
        let frame = frameSize(for: viewport.size)
        let center = self == .flock && compact ? 0.453 : 0.5
        let origin = CGPoint(x: self == .hourglass && compact ? 0 : size.width / 2 - center * frame.width,
                             y: (height - frame.height) / 2)
        let image = Layer(
            filename: asset + ".jpg", columns: tileColumns, rows: tileRows, pixels: tileSize,
            duration: duration, viewport: viewport, tile: CGRect(origin: origin, size: frame)
        )
        if self == .flock {
            // Pick a course for each depth band and let the three groups move on independent clocks.
            let birds = (0..<3).map { band in
                let flight = band * 2 + Int.random(in: 0...1)
                let pace = Self.flightDurations[flight] * Double.random(in: 0.95...1.08)
                let scale = CGFloat.random(in: 1.00...1.06)
                let tile = image.tile.insetBy(dx: frame.width * (1 - scale) / 2, dy: frame.height * (1 - scale) / 2)
                return Layer(
                    filename: "Flight\(flight).png", columns: Self.columns, rows: Self.flightRows,
                    pixels: Self.flightSize, duration: pace / Self.flightPlaybackRate, viewport: viewport, tile: tile,
                    drift: CGSize(width: frame.width * .random(in: -0.055...0.055),
                                  height: frame.height * .random(in: 0.035...0.085)),
                    driftDuration: Double.random(in: 5.5...11.5) / Self.flightPlaybackRate
                )
            }
            return [image] + birds
        }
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
