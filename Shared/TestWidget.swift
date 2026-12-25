import ChronoArchiveKit
import Foundation

/// The animated test widgets this app ships.
///
/// Each case maps to one `Widget` kind in the widget extension and one `ChronoDocument`.
/// Per-case values live in ``Details`` and are forwarded through dynamic member lookup,
/// so `TestWidget.orbit.displayName` reads like a stored property.
@dynamicMemberLookup
nonisolated enum TestWidget: String, CaseIterable, Identifiable, Sendable {
    case orbit
    case pulse
    case liquid
    case glass

    // MARK: - Details

    /// Every per-case value, produced by a single `switch` in ``details``.
    nonisolated struct Details {
        /// Name shown in the widget gallery and the Home Screen widget picker.
        let displayName: String

        /// One-sentence description shown in the widget picker and gallery.
        let summary: String

        /// Short list of the archive-level effects this widget exercises.
        let effects: [String]

        /// Builds the document for this widget, given the URL it should open when tapped.
        let makeDocument: (_ deepLink: String) -> ChronoDocument
    }

    // MARK: - Identity

    var id: String { rawValue }

    /// The `WidgetKit` kind string registered by the widget extension.
    var kind: String { "com.rspoon3.TestDrive.widget.\(rawValue)" }

    /// The URL opened when the widget is tapped; routed back to this widget in the gallery.
    var deepLink: String { "\(Self.urlScheme)://widget/\(rawValue)" }

    /// The compiled-ready document for this widget.
    var document: ChronoDocument { details.makeDocument(deepLink) }

    // MARK: - Dynamic Member Lookup

    subscript<T>(dynamicMember keyPath: KeyPath<Details, T>) -> T {
        details[keyPath: keyPath]
    }

    // MARK: - Public Helpers

    /// The URL scheme registered in the app's Info.plist.
    static let urlScheme = "testdrive"

    /// Creates a widget from a deep-link URL such as `testdrive://widget/orbit`.
    /// - Parameter url: The URL to parse.
    init?(url: URL) {
        guard url.scheme == Self.urlScheme,
              url.host == "widget",
              let widget = Self(rawValue: url.lastPathComponent)
        else {
            return nil
        }
        self = widget
    }

    /// Creates a widget from a `WidgetKit` kind string.
    /// - Parameter kind: The kind reported by `chronod` for the requesting widget.
    init?(kind: String?) {
        guard let widget = Self.allCases.first(where: { $0.kind == kind }) else {
            return nil
        }
        self = widget
    }

    // MARK: - Private Helpers

    private var details: Details {
        switch self {
        case .orbit:
            Details(
                displayName: "Orbit",
                summary: "A pulsing sun with planets circling it at three speeds.",
                effects: ["Rotation loops", "Counter-rotation", "Breathing halo", "Twinkling stars"],
                makeDocument: OrbitDocument.make(deepLink:)
            )
        case .pulse:
            Details(
                displayName: "Radar Pulse",
                summary: "Staggered rings expand and fade while a sweep line rotates.",
                effects: ["Scale + opacity", "Staggered delays", "Rotation sweep", "Blinking badge"],
                makeDocument: PulseDocument.make(deepLink:)
            )
        case .liquid:
            Details(
                displayName: "Liquid Blobs",
                summary: "Blurred circles are thresholded into droplets that merge and split.",
                effects: ["Compositing group", "Blur", "Alpha threshold", "Offset + scale"],
                makeDocument: LiquidDocument.make(deepLink:)
            )
        case .glass:
            Details(
                displayName: "Glass Float",
                summary: "Frosted glass refracts drifting orbs next to a tilting 3D card.",
                effects: ["Backdrop glass", "Offset drift", "3D rotation", "Z-ordering"],
                makeDocument: GlassDocument.make(deepLink:)
            )
        }
    }
}
