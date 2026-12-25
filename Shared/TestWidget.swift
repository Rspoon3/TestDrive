import ChronoArchiveKit
import Foundation

/// The animated test widgets this app ships.
///
/// Each case maps to one `Widget` kind in the widget extension and one archive renderer.
/// Per-case values live in ``Details`` and are forwarded through dynamic member lookup,
/// so `TestWidget.orbit.displayName` reads like a stored property.
@dynamicMemberLookup
nonisolated enum TestWidget: String, CaseIterable, Identifiable, Sendable {
    case fireworks
    case aquarium
    case halloweenMoon
    case flock
    case hourglass
    case snowyCabin
    case japaneseGarden
    case fireplace
    case livingWeather
    case lavaLamp
    case splitFlap
    case splitFlapMetal
    case orbit
    case pulse
    case liquid
    case glass
    case greenDigits
    case aperture
    case tickingDial
    case analogClock
    case ringsClock
    case barsClock
    case edgeBallsClock

    // MARK: - Details

    /// Every per-case value, produced by a single `switch` in ``details``.
    nonisolated struct Details {
        /// Name shown in the widget gallery and the Home Screen widget picker.
        let displayName: String

        /// One-sentence description shown in the widget picker and gallery.
        let summary: String

        /// Short list of the archive-level effects this widget exercises.
        let effects: [String]

        /// Whether this widget counts down to a deadline or tells the time. Both are rebuilt for the current moment.
        let isCountdown: Bool

        /// Seconds between timeline reloads requested from WidgetKit.
        let reloadInterval: TimeInterval

        let renderer: Renderer
    }

    enum Renderer {
        case document((_ deepLink: String, _ now: Date, _ entryCount: Int) -> ChronoDocument)
        case splitFlap(metal: Bool)
        case scene(AmbientScene)
        case fireworks
    }

    // MARK: - Identity

    var id: String { rawValue }

    /// The `WidgetKit` kind string registered by the widget extension.
    var kind: String { "com.rspoon3.TestDrive.widget.\(rawValue)" }

    /// The URL opened when the widget is tapped; routed back to this widget in the gallery.
    var deepLink: String { "\(Self.urlScheme)://widget/\(rawValue)" }

    /// How many one-minute re-sync entries a document-based countdown carries before WidgetKit must reload it.
    ///
    /// Their seconds tick through archive animations (see ``DigitWheel``), so entries aren't frames: each one
    /// rebuilds the clock from the true time and the animations carry it until the next entry takes over.
    static let timelineLength = 30

    /// One entry per second for 15 minutes, sharing the same textures across the timeline.
    static let flapTimelineLength = 900

    /// The gallery measures the same compilation path the extension uses.
    func compile(
        request: ChronoArchiveCompiler.CompileRequest, entryCount: Int? = nil, animate: Bool = true
    ) throws -> (data: Data, hotspots: Int) {
        switch details.renderer {
        case .fireworks:
            guard let url = URL(string: deepLink) else { throw URLError(.badURL) }
            return (try CityFireworksArchive().compile(request: request, url: url, animate: animate), 0)
        case .scene(let scene):
            guard let url = URL(string: deepLink) else { throw URLError(.badURL) }
            return (try scene.compile(request: request, url: url, animate: animate, entryCount: entryCount), 0)
        case .document(let makeDocument):
            // Countdown animations step on whole seconds, so the timeline must start on one.
            var request = request
            request.baseDate = CountdownTimeline.alignedBase(request.baseDate)
            let document = makeDocument(deepLink, request.baseDate, entryCount ?? Self.timelineLength)
            let report = try ChronoArchiveCompiler.compile(document: document, request: request)
            return (report.archiveData, report.interactiveHotspotCount)
        case .splitFlap(let metal):
            guard let url = URL(string: deepLink) else { throw URLError(.badURL) }
            let data = try SplitFlapArchive().compile(
                request: request, url: url, entryCount: entryCount ?? Self.flapTimelineLength,
                metal: metal, animate: animate
            )
            return (data, 0)
        }
    }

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
        case .aquarium:
            Details(
                displayName: "Aquarium",
                summary: "Angelfish glide among neon tetras in a sunlit planted aquarium.",
                effects: ["Swimming fish", "Rising bubbles", "Underwater light"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .scene(.aquarium)
            )
        case .halloweenMoon:
            Details(
                displayName: "Halloween Moon",
                summary: "A silver moon peeks through banks of drifting gray clouds.",
                effects: ["Moonlight", "Layered clouds"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .scene(.halloweenMoon)
            )
        case .flock:
            Details(
                displayName: "Above the Clouds",
                summary: "A flock of birds banks through the clouds at sunset.",
                effects: ["Boids flocking", "Wingbeats", "Cloud shadows"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .scene(.flock)
            )
        case .fireworks:
            Details(
                displayName: "City Fireworks",
                summary: "Fireworks light up the night sky over a waterfront skyline.",
                effects: ["Metal particles", "Six bursts", "Water reflections"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .fireworks
            )
        case .snowyCabin:
            Details(
                displayName: "Snowy Cabin",
                summary: "Snow falls through the pines outside a warmly lit mountain cabin.",
                effects: ["Drifting snow", "Chimney smoke", "Window light"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .scene(.cabin)
            )
        case .hourglass:
            Details(
                displayName: "Hourglass",
                summary: "Golden sand measures a repeating five-minute countdown.",
                effects: ["Falling grains", "Changing sand levels", "Live countdown"],
                isCountdown: true,
                reloadInterval: 1800,
                renderer: .scene(.hourglass)
            )
        case .japaneseGarden:
            Details(
                displayName: "Miniature Japanese Garden",
                summary: "A light breeze stirs the bonsai and ripples the pond.",
                effects: ["Swaying foliage", "Water reflections"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .scene(.garden)
            )
        case .fireplace:
            Details(
                displayName: "Ambient Fireplace",
                summary: "Flames curl around charred logs in a glowing brick hearth.",
                effects: ["Metal flames", "Glowing embers", "Flickering light"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .scene(.hearth)
            )
        case .livingWeather:
            Details(
                displayName: "Living Weather",
                summary: "Rain gives way to drifting snow over a moonlit lake.",
                effects: ["Moving clouds", "Rain and snow", "Particle depth"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .document({ deepLink, _, _ in LivingWeatherDocument.make(deepLink: deepLink) })
            )
        case .lavaLamp:
            Details(
                displayName: "Lava Lamp",
                summary: "Glowing wax rises, merges and sinks in a retro glass lamp.",
                effects: ["Floating wax", "Liquid fusion", "Colored glass"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .document({ deepLink, _, _ in LavaLampDocument.make(deepLink: deepLink) })
            )
        case .splitFlap, .splitFlapMetal:
            Details(
                displayName: self == .splitFlap ? "Midnight Flaps" : "Midnight Flaps · Metal",
                summary: "A split-flap board counts down to local midnight.",
                effects: self == .splitFlap
                    ? ["Hinged tiles", "ChronoArchiveKit"]
                    : ["Metal lighting", "Baked highlights on Home Screen"],
                isCountdown: true,
                reloadInterval: TimeInterval(Self.flapTimelineLength),
                renderer: .splitFlap(metal: self == .splitFlapMetal)
            )
        case .orbit:
            Details(
                displayName: "Orbit",
                summary: "A pulsing sun with planets circling it at three speeds.",
                effects: ["Rotation loops", "Counter-rotation", "Breathing halo", "Twinkling stars"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .document({ deepLink, _, _ in OrbitDocument.make(deepLink: deepLink) })
            )
        case .pulse:
            Details(
                displayName: "Radar Pulse",
                summary: "Staggered rings expand and fade while a sweep line rotates.",
                effects: ["Scale + opacity", "Staggered delays", "Rotation sweep", "Blinking badge"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .document({ deepLink, _, _ in PulseDocument.make(deepLink: deepLink) })
            )
        case .liquid:
            Details(
                displayName: "Liquid Blobs",
                summary: "Blurred circles are thresholded into droplets that merge and split.",
                effects: ["Compositing group", "Blur", "Alpha threshold", "Offset + scale"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .document({ deepLink, _, _ in LiquidDocument.make(deepLink: deepLink) })
            )
        case .glass:
            Details(
                displayName: "Glass Float",
                summary: "Frosted glass refracts drifting orbs next to a tilting 3D card.",
                effects: ["Backdrop glass", "Offset drift", "3D rotation", "Z-ordering"],
                isCountdown: false,
                reloadInterval: 900,
                renderer: .document({ deepLink, _, _ in GlassDocument.make(deepLink: deepLink) })
            )
        case .greenDigits:
            Details(
                displayName: "Green Digits",
                summary: "Glowing seven-segment hours, minutes and seconds in a 72-hour ranking window.",
                effects: ["Seven-segment digits", "Live digit wheels", "Glowing segments"],
                isCountdown: true,
                reloadInterval: TimeInterval(Self.timelineLength * 60),
                renderer: .document(GreenDigitsDocument.make(deepLink:now:entryCount:))
            )
        case .aperture:
            Details(
                displayName: "Aperture Countdown",
                summary: "Days, hours, minutes and seconds to New Year over an emerald metallic aperture.",
                effects: ["Days / hours / minutes / seconds", "Live digit wheels", "Fixed digit slots"],
                isCountdown: true,
                reloadInterval: TimeInterval(Self.timelineLength * 60),
                renderer: .document(ApertureDocument.make(deepLink:now:entryCount:))
            )
        case .tickingDial:
            Details(
                displayName: "Ticking Dial",
                summary: "The original clock: green digits inside a rim whose current second lights up.",
                effects: ["Seven-segment digits", "Live digit wheels", "Rotating second mark"],
                isCountdown: true,
                reloadInterval: TimeInterval(Self.timelineLength * 60),
                renderer: .document(TickingDialDocument.make(deepLink:now:entryCount:))
            )
        case .analogClock:
            Details(
                displayName: "Classic Clock",
                summary: "A white dial with numerals 1 to 12, two black hands and a sweeping second hand.",
                effects: ["Rotating hands", "Sweeping second hand", "Real time"],
                isCountdown: true,
                reloadInterval: TimeInterval(Self.timelineLength * 60),
                renderer: .document(AnalogClockDocument.make(deepLink:now:entryCount:))
            )
        case .ringsClock:
            Details(
                displayName: "Circular Rings Clock",
                summary: "Concentric rings for hours, minutes and seconds fill like Apple Watch activity rings.",
                effects: ["Half-ring covers", "Live digit wheels", "Real time"],
                isCountdown: true,
                reloadInterval: TimeInterval(Self.timelineLength * 60),
                renderer: .document(CircularRingsClockDocument.make(deepLink:now:entryCount:))
            )
        case .barsClock:
            Details(
                displayName: "Progress Bar Clock",
                summary: "Horizontal bars show how far through the hour cycle, the hour and the minute you are.",
                effects: ["Sliding fills", "Live digit wheels", "Real time"],
                isCountdown: true,
                reloadInterval: TimeInterval(Self.timelineLength * 60),
                renderer: .document(ProgressBarsClockDocument.make(deepLink:now:entryCount:))
            )
        case .edgeBallsClock:
            Details(
                displayName: "Rectangular Path Clock",
                summary: "Hour, minute and second balls ride a rounded rectangle numbered 1 to 12.",
                effects: ["Path-following ball", "Chained corner turns", "Live digit wheels"],
                isCountdown: true,
                reloadInterval: TimeInterval(Self.timelineLength * 60),
                renderer: .document(EdgeBallsClockDocument.make(deepLink:now:entryCount:))
            )
        }
    }
}
