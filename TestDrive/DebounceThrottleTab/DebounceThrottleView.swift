//
//  DebounceThrottleView.swift
//  TestDrive
//

import SwiftUI

/// A visual demo of debounce, throttle and switch-to-latest.
///
/// Tap the button and watch each operator react to the same input on its own timeline.
struct DebounceThrottleView: View {
    @State private var viewModel = DebounceThrottleViewModel()

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Lanes()
                    Legend()
                    Controls()
                }
                .padding()
            }
            .navigationTitle("Debounce & Throttle")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                TapButtons()
            }
        }
    }

    // MARK: - Private Views

    private func Lanes() -> some View {
        TimelineView(.animation) { _ in
            let now = viewModel.now
            let window = DebounceThrottleViewModel.window

            VStack(alignment: .leading, spacing: 16) {
                MarkLaneView(
                    title: "Input",
                    detail: "Every tap",
                    marks: viewModel.inputs,
                    now: now,
                    window: window,
                    tint: .blue
                )

                MarkLaneView(
                    title: "Debounce",
                    detail: "Waits for \(viewModel.debounceInterval.formatted(.number.precision(.fractionLength(1))))s of quiet, then emits once. Every new tap restarts the wait.",
                    marks: viewModel.debounced,
                    now: now,
                    window: window,
                    tint: .purple
                )

                MarkLaneView(
                    title: "Throttle",
                    detail: "Emits immediately, then ignores taps for \(viewModel.throttleInterval.formatted(.number.precision(.fractionLength(1))))s.",
                    marks: viewModel.throttled,
                    now: now,
                    window: window,
                    tint: .teal
                )

                MarkLaneView(
                    title: "Debounce + max wait",
                    detail: "Doesn't fire on the first tap. Flushes the latest tap every \(viewModel.maxWaitInterval.formatted(.number.precision(.fractionLength(1))))s while taps keep coming, or after \(viewModel.debounceInterval.formatted(.number.precision(.fractionLength(1))))s of quiet.",
                    marks: viewModel.batched,
                    now: now,
                    window: window,
                    tint: .indigo
                )

                RequestLaneView(
                    title: "Switch to latest",
                    detail: "Each tap starts a \(viewModel.requestDuration.formatted(.number.precision(.fractionLength(1))))s request and cancels the previous one.",
                    requests: viewModel.requests,
                    now: now,
                    window: window
                )
            }
        }
    }

    private func Legend() -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Blue dot: tap (input)", systemImage: "circle.fill")
                .foregroundStyle(.blue)
            Label("Purple dot: debounce emitted", systemImage: "circle.fill")
                .foregroundStyle(.purple)
            Label("Teal dot: throttle emitted", systemImage: "circle.fill")
                .foregroundStyle(.teal)
            Label("Indigo dot: debounce + max wait emitted", systemImage: "circle.fill")
                .foregroundStyle(.indigo)
            Label("Hollow dot: value ignored", systemImage: "circle")
            Label("Green bar: request completed", systemImage: "square.fill")
                .foregroundStyle(.green)
            Label("Red bar: request cancelled", systemImage: "square.fill")
                .foregroundStyle(.red)
            Label("Orange bar: request running", systemImage: "square.fill")
                .foregroundStyle(.orange)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func Controls() -> some View {
        @Bindable var viewModel = viewModel

        return VStack(alignment: .leading, spacing: 12) {
            IntervalSlider(title: "Debounce interval", value: $viewModel.debounceInterval)
            IntervalSlider(title: "Throttle interval", value: $viewModel.throttleInterval)
            IntervalSlider(title: "Max wait", value: $viewModel.maxWaitInterval)
            IntervalSlider(title: "Request duration", value: $viewModel.requestDuration)
        }
    }

    private func IntervalSlider(title: String, value: Binding<TimeInterval>) -> some View {
        VStack(alignment: .leading) {
            Text("\(title): \(value.wrappedValue.formatted(.number.precision(.fractionLength(1))))s")
                .font(.subheadline)

            Slider(value: value, in: 0.25...3, step: 0.25)
        }
    }

    private func TapButtons() -> some View {
        HStack {
            Button("Reset", role: .destructive) {
                viewModel.reset()
            }
            .buttonStyle(.bordered)

            Button {
                viewModel.tap()
            } label: {
                Text("Tap")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .controlSize(.large)
        .padding()
        .background(.bar)
    }
}

#Preview {
    DebounceThrottleView()
}
