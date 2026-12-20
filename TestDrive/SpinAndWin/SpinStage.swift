import SwiftUI
import QuartzCore

struct SpinStage: View {
    let points: [Int]
    let winningIndex: Int?
    let batch: PaySpinBatch?
    let onClose: (() -> Void)?
    let onWin: (Int) -> Void

    @State private var model = SpinAndWinModel()
    @State private var failed = false
    @State private var buttonPressed = false
    @State private var tick = SpinSound("ReelTick")
    @State private var chime = SpinSound("PrizeChime")
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Body

    var body: some View {
        game
            .background(Color(red: 0.102, green: 0.039, blue: 0.18).ignoresSafeArea())
            .overlay(alignment: .topLeading) {
                if model.phase == .ready, let onClose {
                    control("Close", icon: "xmark", action: onClose)
                }
            }
            .overlay(alignment: .topTrailing) {
                if model.phase == .spinning && !reduceMotion {
                    control("Skip spin", icon: "forward") { model.skip(at: CACurrentMediaTime()) }
                }
            }
            .sensoryFeedback(.impact(flexibility: .rigid, intensity: 0.45), trigger: model.tick)
            .sensoryFeedback(trigger: model.phase) { _, phase in feedback(for: phase) }
            .onChange(of: model.tick) { tick.play() }
            .onChange(of: model.result) { announceWin() }
            .onChange(of: model.phase) {
                if model.phase == .celebrating && !reduceMotion { chime.play() }
            }
    }

    private func feedback(for phase: SpinAndWinModel.Phase) -> SensoryFeedback? {
        switch phase {
        case .spinning: .impact(weight: .medium)
        case .revealing: .success
        case .celebrating: .impact(weight: .heavy)
        default: nil
        }
    }

    private var game: some View {
        GeometryReader { proxy in
            let safe = proxy.safeAreaInsets
            let size = CGSize(width: proxy.size.width + safe.leading + safe.trailing,
                              height: proxy.size.height + safe.top + safe.bottom)
            let layout = SpinLayout(size: size, insets: safe, isCombined: batch != nil)

            ZStack {
                if failed {
                    ContentUnavailableView("Metal unavailable", systemImage: "exclamationmark.triangle",
                                           description: Text("The prize wheel could not start on this device."))
                } else {
                    MetalWheelView(model: model, points: model.combinedTiles ?? points, batch: batch, layout: layout,
                                   isPlaying: model.phase != .ready, buttonPressed: buttonPressed,
                                   failed: $failed)
                        .accessibilityHidden(batch == nil || model.phase != .ready)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(batchDescription)

                    SpinButton(isPressed: $buttonPressed, action: play)
                        .frame(width: layout.buttonWidth, height: layout.buttonWidth * 0.625)
                        .position(layout.buttonCenter)
                        .disabled(model.phase != .ready)
                        .accessibilityHint(Text(batch == nil ? "Spin the prize wheel" : "Play all Pay spins together"))

                    if let spin = model.spin, let result = model.result,
                       model.phase == .counting || model.phase == .celebrating {
                        if batch != nil {
                            SpinScore(points: result, spin: spin, awardWidth: layout.awardWidth)
                                .position(layout.awardCenter)
                        } else {
                            SpinScore(points: result, spin: spin)
                                .frame(width: size.width * 0.86)
                                .position(x: size.width * 0.5, y: max(safe.top + 32, size.height * 0.127))
                        }
                    }
                }
            }
            .frame(width: size.width, height: size.height)
            .offset(x: -safe.leading, y: -safe.top)
        }
    }

    // MARK: - Private helpers

    private func announceWin() {
        guard let result = model.result else { return }
        chime.play()
        onWin(result)
        let source = batch.map { " from \($0.count) Pay spins" } ?? ""
        AccessibilityNotification.Announcement("You won \(result.formatted()) points\(source)").post()
    }

    private var batchDescription: String {
        guard let batch else { return "" }
        return "\(batch.count) Pay spins combined. \(batch.range.lowerBound.formatted()) to \(batch.range.upperBound.formatted()) points."
    }

    private func control(_ title: LocalizedStringKey, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .labelStyle(.iconOnly)
                .font(.body.weight(.medium))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(.white.opacity(0.08), in: .circle)
                .overlay { Circle().stroke(.white.opacity(0.3)) }
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .padding(6)
    }

    private func play() {
        let now = CACurrentMediaTime()
        if let batch {
            model.start(batch: batch, at: now, reduceMotion: reduceMotion)
        } else {
            model.start(points: points, winningIndex: winningIndex, at: now, reduceMotion: reduceMotion)
        }
    }
}
