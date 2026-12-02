//
//  DebounceThrottleViewModel.swift
//  TestDrive
//

import AsyncAlgorithms
import Foundation
import Observation

/// Drives the debounce / throttle / switch demo.
///
/// Every tap is fed through independent operators so their behavior can be compared
/// on the same input:
/// - **Debounce** waits for the input to go quiet before emitting.
/// - **Throttle** emits right away, then ignores input until the interval has passed.
/// - **Debounce + max wait** waits for quiet like debounce, but flushes at least every max-wait interval.
///   This lane runs the real `debounce(for:maxWait:)` operator from swift-async-algorithms.
/// - **Switch** starts a new request per tap and cancels the previous one.
@MainActor
@Observable
final class DebounceThrottleViewModel {
    /// How many seconds of history the timeline shows.
    static let window: TimeInterval = 12

    /// Seconds of silence required before debounce emits.
    var debounceInterval: TimeInterval = 1

    /// Seconds after an emission during which throttle ignores input.
    var throttleInterval: TimeInterval = 1

    /// Seconds a fake request takes to finish if it is not cancelled.
    var requestDuration: TimeInterval = 2

    /// The longest a pending value can wait before the debounce-with-max-wait lane flushes it.
    var maxWaitInterval: TimeInterval = 2

    private(set) var inputs: [LaneMark] = []
    private(set) var debounced: [LaneMark] = []
    private(set) var throttled: [LaneMark] = []
    private(set) var batched: [LaneMark] = []
    private(set) var requests: [DemoRequest] = []

    private var pendingDebounce: (task: Task<Void, Never>, tapTime: TimeInterval)?
    private var batchPipeline: BatchPipeline?
    private var pendingBatchTapTime: TimeInterval?
    private var lastThrottleEmission: TimeInterval?
    private var requestTask: Task<Void, Never>?

    // MARK: - Public Helpers

    /// The current time on the same clock the timeline uses.
    var now: TimeInterval {
        ProcessInfo.processInfo.systemUptime
    }

    /// Feeds one input event through debounce, throttle and switch.
    func tap() {
        let tapTime = now
        prune(before: tapTime - Self.window * 2)
        inputs.append(LaneMark(time: tapTime, isEmitted: true))

        debounce(tapTime: tapTime)
        throttle(tapTime: tapTime)
        debounceWithMaxWait(tapTime: tapTime)
        switchToLatest(tapTime: tapTime)
    }

    /// Clears all lanes and cancels anything in flight.
    func reset() {
        pendingDebounce?.task.cancel()
        pendingDebounce = nil
        stopBatchPipeline()
        pendingBatchTapTime = nil
        requestTask?.cancel()
        requestTask = nil
        lastThrottleEmission = nil
        inputs = []
        debounced = []
        throttled = []
        batched = []
        requests = []
    }

    // MARK: - Private Helpers

    /// Restarts the quiet-period timer. Only the last tap in a burst is emitted.
    private func debounce(tapTime: TimeInterval) {
        if let pendingDebounce {
            pendingDebounce.task.cancel()
            debounced.append(LaneMark(time: pendingDebounce.tapTime, isEmitted: false))
        }

        let interval = debounceInterval
        let task = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(interval))
            } catch {
                return
            }
            guard let self else { return }
            debounced.append(LaneMark(time: now, isEmitted: true))
            pendingDebounce = nil
        }
        pendingDebounce = (task, tapTime)
    }

    /// Emits the tap unless the previous emission was less than `throttleInterval` ago.
    private func throttle(tapTime: TimeInterval) {
        if let lastThrottleEmission, tapTime - lastThrottleEmission < throttleInterval {
            throttled.append(LaneMark(time: tapTime, isEmitted: false))
        } else {
            throttled.append(LaneMark(time: tapTime, isEmitted: true))
            lastThrottleEmission = tapTime
        }
    }

    /// Feeds the tap into the library's `debounce(for:maxWait:)`.
    ///
    /// Nothing fires on the first tap. While taps keep arriving the latest value is flushed every
    /// `maxWaitInterval`, and once taps stop it is flushed after `debounceInterval` of quiet.
    /// Taps that were replaced by a newer one before a flush are drawn as hollow dots.
    private func debounceWithMaxWait(tapTime: TimeInterval) {
        if let pendingBatchTapTime {
            batched.append(LaneMark(time: pendingBatchTapTime, isEmitted: false))
        }
        pendingBatchTapTime = tapTime

        currentBatchPipeline().continuation.yield(tapTime)
    }

    /// Returns the running pipeline, rebuilding it if the sliders changed since it was created.
    ///
    /// The operator's intervals are fixed when the sequence is created, so changing a slider
    /// restarts the pipeline and drops anything that was still pending.
    private func currentBatchPipeline() -> BatchPipeline {
        if let batchPipeline, batchPipeline.interval == debounceInterval, batchPipeline.maxWait == maxWaitInterval {
            return batchPipeline
        }
        stopBatchPipeline()

        let interval = debounceInterval
        let maxWait = maxWaitInterval
        let (stream, continuation) = AsyncStream.makeStream(of: TimeInterval.self)
        let task = Task { [weak self] in
            for await tapTime in stream.debounce(for: .seconds(interval), maxWait: .seconds(maxWait)) {
                self?.batchEmitted(tapTime: tapTime)
            }
        }

        let pipeline = BatchPipeline(continuation: continuation, task: task, interval: interval, maxWait: maxWait)
        batchPipeline = pipeline
        return pipeline
    }

    /// Cancels the running pipeline without flushing what it was holding.
    private func stopBatchPipeline() {
        batchPipeline?.task.cancel()
        batchPipeline?.continuation.finish()
        batchPipeline = nil
    }

    /// Records a value the operator emitted. The emitted tap is drawn at the moment of emission.
    private func batchEmitted(tapTime: TimeInterval) {
        batched.removeAll { !$0.isEmitted && $0.time == tapTime }
        batched.append(LaneMark(time: now, isEmitted: true))
        if pendingBatchTapTime == tapTime {
            pendingBatchTapTime = nil
        }
    }

    /// Cancels the running request, if any, and starts a new one.
    private func switchToLatest(tapTime: TimeInterval) {
        requestTask?.cancel()
        if let index = requests.lastIndex(where: { $0.outcome == .running }) {
            requests[index].outcome = .cancelled
            requests[index].end = tapTime
        }

        let request = DemoRequest(start: tapTime)
        requests.append(request)

        let duration = requestDuration
        requestTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(duration))
            } catch {
                return
            }
            guard let self, let index = requests.firstIndex(where: { $0.id == request.id }) else { return }
            requests[index].outcome = .completed
            requests[index].end = now
        }
    }

    /// Drops history that has scrolled well off the timeline.
    private func prune(before cutoff: TimeInterval) {
        inputs.removeAll { $0.time < cutoff }
        debounced.removeAll { $0.time < cutoff }
        throttled.removeAll { $0.time < cutoff }
        batched.removeAll { $0.time < cutoff }
        requests.removeAll { ($0.end ?? .infinity) < cutoff }
    }

    /// A running `debounce(for:maxWait:)` pipeline and the settings it was built with.
    private struct BatchPipeline {
        let continuation: AsyncStream<TimeInterval>.Continuation
        let task: Task<Void, Never>
        let interval: TimeInterval
        let maxWait: TimeInterval
    }
}
