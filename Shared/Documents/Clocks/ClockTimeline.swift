import ChronoArchiveKit
import Foundation

/// Plans the timeline entries for a clock that shows the real time.
///
/// Like ``CountdownTimeline``, entries are not frames. Hands, bars and balls move through archive animations
/// that start when their entry starts, so each entry rebuilds the clock from the true time and its animations
/// carry it until the next entry takes over. Entries start where the slower parts can't change before the next
/// one:
///
/// - A **minute** entry starts when the seconds field reads `00`. Its seconds digits and hands animate for 60 s.
/// - A **tens-static** entry starts at any other ten-second boundary or at the opening moment. Only the ones
///   digit of the seconds animates, and the entry lasts until the next ten-second boundary.
nonisolated enum ClockTimeline {

    // MARK: - Mode

    /// Which parts of the seconds field animate inside an entry.
    enum Mode: Equatable {
        /// Both seconds digits animate. The entry lasts 60 seconds.
        case minute

        /// Only the ones digit animates. The entry lasts until the next ten-second boundary.
        case tensStatic
    }

    // MARK: - Step

    /// One timeline entry.
    struct Step: Equatable {
        /// Seconds after the timeline's base date at which this entry takes over.
        let offset: Int

        /// Hour of the day, `0...23`, when the entry starts.
        let hour: Int

        /// Minute, `0...59`, when the entry starts.
        let minute: Int

        /// Second, `0...59`, when the entry starts.
        let second: Int

        /// Which parts of the seconds field animate.
        let mode: Mode

        /// How many seconds the entry stays on screen before the next one takes over.
        let lifetime: Int

        /// The hour on a twelve-hour dial, `1...12`.
        var hour12: Int { hour % 12 == 0 ? 12 : hour % 12 }

        /// How far around its 12-hour cycle the hour hand is, `0..<1`.
        var hourProgress: Double { (Double(hour % 12) + Double(minute) / 60 + Double(second) / 3600) / 12 }

        /// How far around its 60-minute cycle the minute hand is, `0..<1`.
        var minuteProgress: Double { (Double(minute) + Double(second) / 60) / 60 }

        /// How far around its 60-second cycle the second hand is, `0..<1`.
        var secondProgress: Double { Double(second) / 60 }
    }

    /// Progress per second of the hour hand's 12-hour cycle.
    static let hourRate = 1.0 / 43_200

    /// Progress per second of the minute hand's 60-minute cycle.
    static let minuteRate = 1.0 / 3_600

    /// Progress per second of the second hand's 60-second cycle.
    static let secondRate = 1.0 / 60

    // MARK: - Public Helpers

    /// Plans the entries for a clock.
    /// - Parameters:
    ///   - base: The moment the timeline starts, rounded down to a whole second.
    ///   - minuteEntries: How many minute entries to include. A few opening ten-second entries come first.
    ///   - calendar: The calendar used to read the local time.
    /// - Returns: Entries in order, starting at offset zero.
    static func steps(startingAt base: Date, minuteEntries: Int, calendar: Calendar = .current) -> [Step] {
        var steps: [Step] = []
        var minutesPlanned = 0
        var offset = 0
        while minutesPlanned < max(1, minuteEntries) {
            let date = base.addingTimeInterval(Double(offset))
            let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
            let second = parts.second ?? 0
            let isMinute = second == 0
            let lifetime = isMinute ? 60 : 10 - second % 10
            steps.append(Step(
                offset: offset, hour: parts.hour ?? 0, minute: parts.minute ?? 0, second: second,
                mode: isMinute ? .minute : .tensStatic, lifetime: lifetime
            ))
            if isMinute { minutesPlanned += 1 }
            offset += lifetime
        }
        return steps
    }

    /// How long the planned timeline lasts, which is also when WidgetKit should ask for a fresh one.
    /// - Parameter steps: The planned entries.
    static func duration(of steps: [Step]) -> Int {
        guard let last = steps.last else { return 60 }
        return last.offset + last.lifetime
    }

    /// Builds a document with one entry per planned step.
    /// - Parameters:
    ///   - id: The document identifier.
    ///   - title: The document title.
    ///   - subtitle: The document subtitle.
    ///   - deepLink: The URL opened when the widget is tapped.
    ///   - now: The moment the timeline starts. It is rounded down to a whole second.
    ///   - entryCount: How many minute entries to plan.
    ///   - background: The widget background.
    ///   - medium: Draws the medium layout for a step.
    ///   - small: Draws the small layout for a step.
    static func document(
        id: String,
        title: String,
        subtitle: String,
        deepLink: String,
        now: Date,
        entryCount: Int,
        background: ChronoGradient,
        medium: (Step) -> [ChronoNode],
        small: (Step) -> [ChronoNode]
    ) -> ChronoDocument {
        let steps = steps(startingAt: CountdownTimeline.alignedBase(now), minuteEntries: entryCount)
        let entries = steps.map { step in
            ChronoTimelineEntry(
                id: "s\(step.offset)",
                offsetSeconds: step.offset,
                nodes: medium(step),
                smallNodes: small(step)
            )
        }
        return ChronoDocument(
            id: id,
            title: title,
            subtitle: subtitle,
            defaultURL: deepLink,
            reloadIntervalSeconds: duration(of: steps),
            background: background,
            entries: entries
        )
    }
}
