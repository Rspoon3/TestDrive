import ChronoArchiveKit
import CoreGraphics
import Foundation

/// Shared artwork for the gallery and the widget. Only the six digit slots change.
nonisolated struct SplitFlapBoard {
    static let flipDuration = 0.36
    static let small = Result { try Self(compact: true) }
    static let medium = Result { try Self(compact: false) }

    let size: CGSize
    let slots: [CGRect]
    let backing: CGImage
    let digits: [CGImage]

    private init(compact: Bool) throws {
        size = (compact ? ChronoWidgetFamily.systemSmall : .systemMedium).defaultPointSize
        let tile = compact ? CGSize(width: 26, height: 34) : CGSize(width: 46, height: 68)
        slots = (0..<6).map { index in
            let pair = Double(index / 2)
            let column = Double(index % 2)
            let origin = compact
                ? CGPoint(x: 91 + column * 29, y: 37 + pair * 38)
                : CGPoint(x: 16 + pair * 105.5 + column * 49, y: 50)
            return CGRect(origin: origin, size: tile)
        }
        backing = try Self.render(size: size, nodes: Self.cabinet(slots: slots, compact: compact))
        digits = try (0...9).map { digit in
            let nodes = Self.tile(
                String(digit), frame: CGRect(origin: .zero, size: tile),
                fontSize: compact ? 30 : 56, isDigit: true
            )
            return try Self.render(size: tile, nodes: nodes)
        }
    }

    private static func render(size: CGSize, nodes: [ChronoNode]) throws -> CGImage {
        let document = ChronoDocument(
            title: "Midnight", designWidth: size.width, designHeight: size.height,
            background: ChronoGradient(colors: ["#0D0E10", "#070809"])
        ) { nodes }
        guard let image = ChronoVectorRenderer.renderCompositePreview(
            document: document, canvasSize: size, isDark: true
        ).image else {
            throw ChronoArchiveError.rasterizationFailed("Couldn't draw the split-flap board.")
        }
        return image
    }

    // MARK: - Cabinet

    private static let accents: [ChronoColor] = [
        "#F55444", "#FF8A36", "#FFD044", "#37C891", "#349CF5", "#9C78F1",
    ]

    @ChronoNodeBuilder
    private static func cabinet(slots: [CGRect], compact: Bool) -> [ChronoNode] {
        let letters = Array("MIDNIGHT")
        for (index, letter) in letters.enumerated() {
            let frame = compact
                ? CGRect(x: 12 + index * 17, y: 11, width: 15, height: 21)
                : CGRect(x: 82 + index * 22, y: 14, width: 20, height: 27)
            tile(String(letter), frame: frame, fontSize: compact ? 14 : 18)
        }
        for (index, color) in accents.enumerated() {
            let frame = compact
                ? CGRect(x: 13 + index % 2 * 14, y: 45 + index / 2 * 38, width: 12, height: 18)
                : CGRect(x: 16 + (index < 3 ? index : index + 8) * 22, y: 14, width: 20, height: 27)
            tile("", frame: frame, fontSize: 0, color: color)
        }
        for frame in slots {
            ChronoNode.roundedRect(.init(
                x: frame.minX - 1, y: frame.minY - 1, width: frame.width + 2, height: frame.height + 2,
                cornerRadius: 5, fill: "#020203", stroke: "#FFFFFF14", lineWidth: 0.6
            ))
        }
        let labels = compact ? ["HRS", "MIN", "SEC"] : ["HOURS", "MINUTES", "SECONDS"]
        for (pair, label) in labels.enumerated() {
            let left = slots[pair * 2]
            let right = slots[pair * 2 + 1]
            ChronoNode.text(.init(
                text: label.map(String.init).joined(separator: "\u{200A}"),
                x: compact ? 65 : (left.minX + right.maxX) / 2,
                y: compact ? left.midY - 6.5 : 126,
                fontSize: compact ? 11 : 10, weight: .semibold, design: .monospaced,
                align: .center, color: "#BDBFC3"
            ))
        }
    }

    // MARK: - Enamel faces

    /// Draw a continuous glyph first. Bisecting the rendered image keeps both halves on the same baseline.
    @ChronoNodeBuilder
    private static func tile(
        _ label: String, frame: CGRect, fontSize: Double, isDigit: Bool = false, color: ChronoColor? = nil
    ) -> [ChronoNode] {
        let radius = frame.width * 0.09
        let seam = frame.height * (isDigit ? 0.027 : 0.04)
        ChronoNode.roundedRect(.init(
            x: frame.minX, y: frame.minY, width: frame.width, height: frame.height,
            cornerRadius: radius, fill: color,
            gradient: color == nil ? ChronoGradient(
                colors: ["#393B40", "#27292D", "#202226"], endX: 0
            ) : nil
        ))
        if !label.isEmpty {
            ChronoNode.text(.init(
                text: label, x: frame.midX, y: frame.midY - fontSize * 0.59,
                fontSize: fontSize, weight: .bold, align: .center, color: "#FAF8F2"
            ))
        }
        ChronoNode.roundedRect(.init(
            x: frame.minX, y: frame.midY, width: frame.width, height: frame.height / 2,
            cornerRadius: radius, gradient: ChronoGradient(colors: ["#00000040", "#FFFFFF0B"], endX: 0)
        ))
        ChronoNode.roundedRect(.init(
            x: frame.minX, y: frame.midY - seam / 2, width: frame.width, height: seam,
            cornerRadius: 0, fill: "#060708"
        ))
        ChronoNode.roundedRect(.init(
            x: frame.minX + radius, y: frame.minY, width: frame.width - 2 * radius,
            height: isDigit ? 0.65 : 0.45, cornerRadius: 0.2, fill: "#FFFFFF35"
        ))
        if isDigit {
            for x in [frame.minX, frame.maxX - radius * 0.7] {
                ChronoNode.roundedRect(.init(
                    x: x, y: frame.midY - radius, width: radius * 0.7, height: 2 * radius,
                    cornerRadius: radius * 0.2, fill: "#08090B"
                ))
                ChronoNode.roundedRect(.init(
                    x: x + 0.3, y: frame.midY - radius * 0.63, width: radius * 0.7 - 0.6,
                    height: radius * 1.26, cornerRadius: 0.3,
                    gradient: ChronoGradient(colors: ["#35363A", "#64656A", "#151619"], endX: 0)
                ))
            }
        }
    }
}
