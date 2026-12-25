import Foundation

/// Plans the timeline entries for a continuously ticking countdown.
///
/// The seconds digits tick on their own through archive animations (see ``DigitWheel``), so entries are not
/// frames. They are re-syncs: each one rebuilds the clock from the true time and its animations run until the
/// next entry takes over. Slower digits (minutes, hours, days) are static inside an entry, so entries must start
/// where those digits can't change before the next one:
///
/// - A **minute** entry starts when the seconds field reads `59`. Minutes and up stay correct for 60 seconds, and
///   the tens-of-seconds digit can animate because its ten-second steps line up with the entry start.
/// - A **tens-static** entry starts at a ten-second boundary (seconds ending in `9`). Only the ones digit animates.
///   These fill the gap between the first entry (an arbitrary moment) and the first minute entry.
/// - A **frozen** entry starts when the countdown reaches zero and shows `00` without animating.
nonisolated enum CountdownTimeline {

    // MARK: - Mode

    /// Which parts of the seconds field animate inside an entry.
    enum Mode: Equatable {
        /// Both seconds digits animate. The entry is valid for 60 seconds.
        case minute

        /// Only the ones digit animates. The entry is valid until the next ten-second boundary.
        case tensStatic

        /// Nothing animates. The countdown has finished.
        case frozen
    }

    // MARK: - Step

    /// One timeline entry.
    struct Step: Equatable {
        /// Seconds after the timeline's base date at which this entry takes over.
        let offset: Int

        /// The remaining whole seconds shown when the entry starts.
        let remaining: Int

        /// Which digits animate.
        let mode: Mode

        /// How many seconds the entry stays correct on its own. Zero for a frozen entry.
        var lifetime: Int {
            switch mode {
            case .minute: 60
            case .tensStatic: remaining % 10 + 1
            case .frozen: 0
            }
        }
    }

    // MARK: - Public Helpers

    /// A date rounded down to a whole second, so animations step exactly on the deadline's second boundaries.
    /// - Parameter date: The date to round.
    static func alignedBase(_ date: Date) -> Date {
        Date(timeIntervalSince1970: floor(date.timeIntervalSince1970))
    }

    /// Plans the entries for a countdown.
    /// - Parameters:
    ///   - remainingAtBase: Whole seconds left at the base date. Both are whole-second aligned.
    ///   - minutes: How many minute entries to include after the opening ten-second entries.
    /// - Returns: Entries in order, starting at offset zero. Ends with a frozen entry if the countdown finishes inside the timeline.
    static func steps(remainingAtBase: Int, minutes: Int) -> [Step] {
        let start = max(0, remainingAtBase)
        guard start > 0 else { return [Step(offset: 0, remaining: 0, mode: .frozen)] }

        // The smallest offset at which the seconds field reads 59.
        let minuteStart = ((start - 59) % 60 + 60) % 60
        var steps = [Step(offset: 0, remaining: start, mode: minuteStart == 0 ? .minute : .tensStatic)]

        // Opening entries: one at each ten-second boundary before the first minute entry.
        var offset = 1
        while offset < minuteStart && offset <= start {
            let value = start - offset
            if value % 10 == 9 {
                steps.append(Step(offset: offset, remaining: value, mode: .tensStatic))
            }
            offset += 1
        }

        // Minute entries. When the first entry is already on a minute boundary it counts as the first one.
        var index = minuteStart == 0 ? 1 : 0
        while index < max(0, minutes) {
            let at = minuteStart + 60 * index
            let value = start - at
            guard value >= 59 else { break }
            steps.append(Step(offset: at, remaining: value, mode: .minute))
            index += 1
        }

        // Finish on a frozen entry if zero arrives while the last entry is still on screen.
        if let last = steps.last, start <= last.offset + last.lifetime {
            steps.append(Step(offset: start, remaining: 0, mode: .frozen))
        }
        return steps
    }

    /// How long the planned timeline lasts, which is also when WidgetKit should ask for a fresh one.
    /// - Parameter steps: The planned entries.
    static func duration(of steps: [Step]) -> Int {
        guard let last = steps.last else { return 60 }
        return last.offset + (last.mode == .frozen ? 60 : last.lifetime)
    }
}
