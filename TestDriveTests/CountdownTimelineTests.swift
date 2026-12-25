import Foundation
import Testing
@testable import TestDrive

struct CountdownTimelineTests {

    // MARK: - Alignment

    @Test("A date is rounded down to a whole second")
    func alignedBase() {
        let date = Date(timeIntervalSince1970: 1_800_000_000.75)

        #expect(CountdownTimeline.alignedBase(date) == Date(timeIntervalSince1970: 1_800_000_000))
        #expect(CountdownTimeline.alignedBase(CountdownTimeline.alignedBase(date)) == CountdownTimeline.alignedBase(date))
    }

    // MARK: - Planning

    @Test("Starting on a minute boundary gives minute entries 60 seconds apart")
    func alignedStart() {
        let steps = CountdownTimeline.steps(remainingAtBase: 659, minutes: 3)

        #expect(steps.map(\.offset) == [0, 60, 120])
        #expect(steps.map(\.remaining) == [659, 599, 539])
        #expect(steps.allSatisfy { $0.mode == .minute })
    }

    @Test("An arbitrary start is bridged to the first minute boundary with ten-second entries")
    func openingEntries() {
        let steps = CountdownTimeline.steps(remainingAtBase: 1_000, minutes: 2)

        #expect(steps.map(\.offset) == [0, 1, 11, 21, 31, 41, 101])
        #expect(steps.map(\.mode) == [.tensStatic, .tensStatic, .tensStatic, .tensStatic, .tensStatic, .minute, .minute])
    }

    @Test("Minute entries start when the seconds field reads 59, and ten-second ones when it ends in 9",
          arguments: [1_000, 224_333, 3_601, 125, 86_399, 61])
    func boundaries(start: Int) {
        let steps = CountdownTimeline.steps(remainingAtBase: start, minutes: 5)

        for step in steps {
            #expect(step.remaining == max(0, start - step.offset))
            switch step.mode {
            case .minute: #expect(step.remaining % 60 == 59)
            case .tensStatic: #expect(step.offset == 0 || step.remaining % 10 == 9)
            case .frozen: #expect(step.remaining == 0)
            }
        }
    }

    @Test("Each entry takes over exactly when the previous one stops being correct, with no gap or overlap",
          arguments: [1_000, 224_333, 3_601, 125, 86_399, 61, 659])
    func continuousCoverage(start: Int) {
        let steps = CountdownTimeline.steps(remainingAtBase: start, minutes: 5)

        for (current, next) in zip(steps, steps.dropFirst()) where next.mode != .frozen {
            #expect(next.offset == current.offset + current.lifetime)
        }
    }

    @Test("A timeline never has more minute entries than requested")
    func minuteCount() {
        let steps = CountdownTimeline.steps(remainingAtBase: 1_000_000, minutes: 4)

        #expect(steps.filter { $0.mode == .minute }.count == 4)
    }

    // MARK: - Finishing

    @Test("Reaching zero inside the timeline ends on a frozen entry at the moment of zero")
    func freezesAtZero() {
        let steps = CountdownTimeline.steps(remainingAtBase: 5, minutes: 30)

        #expect(steps == [
            CountdownTimeline.Step(offset: 0, remaining: 5, mode: .tensStatic),
            CountdownTimeline.Step(offset: 5, remaining: 0, mode: .frozen),
        ])
    }

    @Test("Zero arriving during the final minute entry still freezes")
    func freezesInsideLastMinute() {
        let steps = CountdownTimeline.steps(remainingAtBase: 659, minutes: 11)

        #expect(steps.last == CountdownTimeline.Step(offset: 659, remaining: 0, mode: .frozen))
        #expect(steps.dropLast().last?.mode == .minute)
    }

    @Test("An expired countdown is a single frozen entry")
    func expired() {
        #expect(CountdownTimeline.steps(remainingAtBase: 0, minutes: 30) == [
            CountdownTimeline.Step(offset: 0, remaining: 0, mode: .frozen),
        ])
        #expect(CountdownTimeline.steps(remainingAtBase: -10, minutes: 30).count == 1)
    }

    @Test("A countdown that outlasts the timeline never freezes")
    func neverFreezesEarly() {
        let steps = CountdownTimeline.steps(remainingAtBase: 10_000_000, minutes: 30)

        #expect(steps.allSatisfy { $0.mode != .frozen })
    }

    // MARK: - Duration

    @Test("The timeline lasts until the final entry stops being correct")
    func duration() {
        let steps = CountdownTimeline.steps(remainingAtBase: 659, minutes: 3)

        #expect(CountdownTimeline.duration(of: steps) == 180)
        #expect(CountdownTimeline.duration(of: []) == 60)
    }

    @Test("A finished countdown asks WidgetKit for a fresh timeline a minute later")
    func durationAfterFreeze() {
        let steps = CountdownTimeline.steps(remainingAtBase: 5, minutes: 30)

        #expect(CountdownTimeline.duration(of: steps) == 65)
    }

    // MARK: - Lifetime

    @Test("A ten-second entry is valid until its ones digit has counted down to zero")
    func lifetime() {
        #expect(CountdownTimeline.Step(offset: 0, remaining: 39, mode: .tensStatic).lifetime == 10)
        #expect(CountdownTimeline.Step(offset: 0, remaining: 32, mode: .tensStatic).lifetime == 3)
        #expect(CountdownTimeline.Step(offset: 0, remaining: 59, mode: .minute).lifetime == 60)
        #expect(CountdownTimeline.Step(offset: 0, remaining: 0, mode: .frozen).lifetime == 0)
    }
}
