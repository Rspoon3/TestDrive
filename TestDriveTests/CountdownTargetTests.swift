import Foundation
import Testing
@testable import TestDrive

struct CountdownTargetTests {

    // MARK: - Fields

    @Test("Seconds split into days, hours, minutes and seconds")
    func fields() {
        let fields = CountdownTarget.Fields(totalSeconds: 86_400 + 3_600 + 60 + 1)

        #expect(fields == CountdownTarget.Fields(totalSeconds: 90_061))
        #expect(fields.days == 1)
        #expect(fields.hours == 1)
        #expect(fields.minutes == 1)
        #expect(fields.seconds == 1)
    }

    @Test("Hours and minutes wrap at 24 and 60 while days keep growing")
    func fieldsWrap() {
        let fields = CountdownTarget.Fields(totalSeconds: 100 * 86_400 + 23 * 3_600 + 59 * 60 + 59)

        #expect(fields.days == 100)
        #expect(fields.hours == 23)
        #expect(fields.minutes == 59)
        #expect(fields.seconds == 59)
    }

    @Test
    func negativeSecondsAreTreatedAsZero() {
        #expect(CountdownTarget.Fields(totalSeconds: -5) == CountdownTarget.Fields(totalSeconds: 0))
    }

    // MARK: - Remaining

    @Test("An expired clock stays at zero and partial seconds round up")
    func remaining() {
        let now = Date.now

        #expect(CountdownTarget.remainingSeconds(until: now.addingTimeInterval(72 * 3_600), at: now) == 259_200)
        #expect(CountdownTarget.remainingSeconds(until: now.addingTimeInterval(0.1), at: now) == 1)
        #expect(CountdownTarget.remainingSeconds(until: now, at: now) == 0)
        #expect(CountdownTarget.remainingSeconds(until: now.addingTimeInterval(-1), at: now) == 0)
    }

    @Test("Each entry is one second closer to the deadline, never below zero")
    func perEntry() {
        let start = Date.now
        let deadline = start.addingTimeInterval(3)

        let values = CountdownTarget.remainingSecondsPerEntry(until: deadline, from: start, count: 6)

        #expect(values == [3, 2, 1, 0, 0, 0])
    }

    @Test
    func zeroEntriesProducesNothing() {
        #expect(CountdownTarget.remainingSecondsPerEntry(until: .now, from: .now, count: 0).isEmpty)
    }

    // MARK: - Deadline

    @Test("The midnight countdown holds zero for one tick before starting the new day")
    func midnightRollover() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Asia/Kathmandu"))
        let midnight = try #require(calendar.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        let seconds = [-1.25, -0.25, 0, 0.75, 1, 1.75].map { offset in
            CountdownTarget.secondsToMidnight(at: midnight.addingTimeInterval(offset), calendar: calendar)
        }

        #expect(seconds == [2, 1, 0, 0, 86_399, 86_399])
        #expect(CountdownTarget.digits(forSeconds: seconds[4]) == [2, 3, 5, 9, 5, 9])
    }

    @Test("The midnight countdown accounts for 23- and 25-hour days")
    func daylightSavingChanges() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        let spring = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 8, second: 1)))
        let fall = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 1, second: 1)))

        #expect(CountdownTarget.secondsToMidnight(at: spring, calendar: calendar) == 23 * 3_600 - 1)
        #expect(CountdownTarget.secondsToMidnight(at: fall, calendar: calendar) == 25 * 3_600 - 1)
    }

    @Test("The deadline is the start of the next January 1st")
    func nextNewYear() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let christmas = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 9)))
        let expected = try #require(calendar.date(from: DateComponents(year: 2027, month: 1, day: 1)))

        #expect(CountdownTarget.deadline(after: christmas, calendar: calendar) == expected)
    }

    @Test("Exactly at New Year, the next deadline is a year away")
    func newYearBoundary() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let newYear = try #require(calendar.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        let expected = try #require(calendar.date(from: DateComponents(year: 2028, month: 1, day: 1)))

        #expect(CountdownTarget.deadline(after: newYear, calendar: calendar) == expected)
    }

    @Test("The ranking window always ends 48 to 72 hours from now, at midnight")
    func rankingWindow() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))

        for hour in [0, 1, 12, 23] {
            let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: hour, minute: 30)))
            let end = CountdownTarget.rankingWindowEnd(after: date, calendar: calendar)
            let hours = end.timeIntervalSince(date) / 3_600

            #expect(hours > 48 && hours <= 72)
            #expect(calendar.startOfDay(for: end) == end)
        }
    }

    // MARK: - Seven-segment digits

    @Test("Six digits of HH:MM:SS, most significant first")
    func sevenSegmentDigits() {
        #expect(SevenSegmentDigits.digits(forSeconds: 3_661) == [0, 1, 0, 1, 0, 1])
        #expect(SevenSegmentDigits.digits(forSeconds: 0) == [0, 0, 0, 0, 0, 0])
        #expect(SevenSegmentDigits.digits(forSeconds: 23 * 3_600 + 59 * 60 + 59) == [2, 3, 5, 9, 5, 9])
    }

    @Test("Hours run past 24 and only the last two digits show past 99")
    func sevenSegmentHours() {
        #expect(SevenSegmentDigits.digits(forSeconds: 48 * 3_600) == [4, 8, 0, 0, 0, 0])
        #expect(SevenSegmentDigits.digits(forSeconds: 100 * 3_600) == [0, 0, 0, 0, 0, 0])
    }

    @Test
    func negativeSecondsShowZeros() {
        #expect(SevenSegmentDigits.digits(forSeconds: -10) == [0, 0, 0, 0, 0, 0])
    }
}
