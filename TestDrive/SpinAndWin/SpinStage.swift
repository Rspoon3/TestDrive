import SwiftUI
import QuartzCore

struct SpinStage: View {
    let points: [Int]
    let winningIndex: Int?
    let onClose: (() -> Void)?
    let onWin: (Int) -> Void

    @State private var model = SpinAndWinModel()
    @State private var failed = false
    @State private var tick = SpinSound("ReelTick")
    @State private var chime = SpinSound("PrizeChime")
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Body

    var body: some View {
        GeometryReader { proxy in
            let safe = proxy.safeAreaInsets
            let size = CGSize(width: proxy.size.width + safe.leading + safe.trailing,
                              height: proxy.size.height + safe.top + safe.bottom)
            let layout = SpinLayout(size: size, insets: safe)

            ZStack {
                if failed {
                    ContentUnavailableView("Metal unavailable", systemImage: "exclamationmark.triangle",
                                           description: Text("The prize wheel could not start on this device."))
                } else {
                    MetalWheelView(model: model, points: points, layout: layout,
                                   isPlaying: model.phase != .ready, failed: $failed)
                        .accessibilityHidden(true)

                    SpinButton(showHint: model.phase == .ready, action: play)
                        .frame(width: layout.buttonWidth, height: layout.buttonWidth * 0.625)
                        .position(layout.buttonCenter)
                        .disabled(model.phase != .ready)
                        .accessibilityHint("Spin the prize wheel")

                    if let spin = model.spin {
                        if !spin.reduceMotion {
                            StageGuest(startedAt: spin.startedAt, buttonCenter: layout.buttonCenter,
                                       buttonWidth: layout.buttonWidth)
                        }
                        if let result = model.result, model.phase == .counting {
                            SpinScore(points: result, spin: spin)
                                .frame(width: size.width * 0.86)
                                .position(x: size.width * 0.5, y: max(safe.top + 32, size.height * 0.127))
                        }
                        if model.phase == .closing {
                            SpinCurtain(landsAt: spin.landsAt)
                        }
                    }
                }
            }
            .frame(width: size.width, height: size.height)
            .offset(x: -safe.leading, y: -safe.top)
        }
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
        .sensoryFeedback(.impact(weight: .medium), trigger: model.phase) { _, new in new == .spinning }
        .sensoryFeedback(.success, trigger: model.phase) { _, new in new == .revealing }
        .onChange(of: model.tick) { tick.play() }
        .onChange(of: model.result) {
            if let result = model.result {
                chime.play()
                onWin(result)
                AccessibilityNotification.Announcement("You won \(result.formatted()) points").post()
            }
        }
    }

    // MARK: - Private helpers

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
        model.start(points: points, winningIndex: winningIndex, at: CACurrentMediaTime(), reduceMotion: reduceMotion)
    }
}
