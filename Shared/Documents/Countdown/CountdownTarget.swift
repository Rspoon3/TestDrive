import Foundation

/// The moment the countdown widgets count down to, plus the arithmetic they share.
///
/// Widgets can't run a timer, so the seconds tick through archive animations and timeline entries re-sync the rest
/// (see ``CountdownTimeline``).
/// The clocks target local midnight, the next January 1st, or a 72-hour ranking window.
nonisolated enum CountdownTarget {

    // MARK: - Fields

    /// A remaining time split into the four fields the clocks display.
    struct Fields: Equatable {
        /// Whole days remaining.
        let days: Int

        /// Hours within the current day, `0...23`.
        let hours: Int

        /// Minutes within the current hour, `0...59`.
        let minutes: Int

        /// Seconds within the current minute, `0...59`.
        let seconds: Int

        /// Splits a number of seconds into days, hours, minutes and seconds.
        /// - Parameter totalSeconds: The remaining time. Negative values are treated as zero.
        init(totalSeconds: Int) {
            let total = max(0, totalSeconds)
            days = total / 86_400
            hours = total / 3_600 % 24
            minutes = total / 60 % 60
            seconds = total % 60
        }
    }

    // MARK: - Public Helpers

    /// Holds zero for the first second of each local day before counting down to the next one.
    /// The calendar supplies both boundaries so the countdown includes daylight saving changes.
    static func secondsToMidnight(at date: Date, calendar: Calendar = .current) -> Int {
        guard let day = calendar.dateInterval(of: .day, for: date),
              date.timeIntervalSince(day.start) >= 1 else {
            return 0
        }
        return remainingSeconds(until: day.end, at: date)
    }

    /// Six digits of `HH:MM:SS`, with total hours allowed to run past 24.
    static func digits(forSeconds seconds: Int) -> [Int] {
        let total = max(0, seconds)
        let values = [total / 3_600, total / 60 % 60, total % 60]
        return values.flatMap { [($0 / 10) % 10, $0 % 10] }
    }

    /// Midnight at the end of the day after tomorrow: always between 48 and 72 hours away.
    ///
    /// This matches PhotoRanker's longest ranking window (72 hours), and keeps the `HH:MM:SS` clocks,
    /// which only show two hour digits, readable and exercising hours above 24.
    /// - Parameters:
    ///   - date: The reference time.
    ///   - calendar: The calendar used to find day boundaries.
    static func rankingWindowEnd(after date: Date, calendar: Calendar = .current) -> Date {
        let startOfToday = calendar.startOfDay(for: date)
        return calendar.date(byAdding: .day, value: 3, to: startOfToday) ?? date.addingTimeInterval(72 * 3_600)
    }

    /// The next January 1st at midnight strictly after `date`.
    /// - Parameters:
    ///   - date: The reference time.
    ///   - calendar: The calendar used to find the year boundary.
    static func deadline(after date: Date, calendar: Calendar = .current) -> Date {
        let year = calendar.component(.year, from: date)
        return calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1))
            ?? date.addingTimeInterval(86_400)
    }

    /// Whole seconds left, rounded up and never negative, so an expired clock stays at zero.
    /// - Parameters:
    ///   - deadline: When the countdown ends.
    ///   - date: The time to measure from.
    static func remainingSeconds(until deadline: Date, at date: Date) -> Int {
        max(0, Int(ceil(deadline.timeIntervalSince(date))))
    }

    /// The remaining seconds for each of `count` consecutive one-second timeline entries.
    /// - Parameters:
    ///   - deadline: When the countdown ends.
    ///   - start: The time of the first entry.
    ///   - count: How many entries to produce.
    static func remainingSecondsPerEntry(until deadline: Date, from start: Date, count: Int) -> [Int] {
        (0..<max(0, count)).map { offset in
            remainingSeconds(until: deadline, at: start.addingTimeInterval(TimeInterval(offset)))
        }
    }

    /// A short date such as "Jan 1, 2027" for captions.
    /// - Parameter deadline: The date to describe.
    static func shortLabel(for deadline: Date) -> String {
        deadline.formatted(.dateTime.month(.abbreviated).day().year())
    }

    /// A long date such as "January 1, 2027" for captions.
    /// - Parameter deadline: The date to describe.
    static func longLabel(for deadline: Date) -> String {
        deadline.formatted(date: .long, time: .omitted)
    }
}
