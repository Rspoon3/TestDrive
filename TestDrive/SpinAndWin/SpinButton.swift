import SwiftUI

struct SpinButton: View {
    let showHint: Bool
    let action: () -> Void

    var body: some View {
        Button("Spin", action: action)
            .buttonStyle(PlungerStyle())
            .accessibilityLabel("Spin")
            .overlay {
                if showHint {
                    SpinButtonHint()
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }
}

private struct PlungerStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        KeyframeAnimator(initialValue: CGFloat.zero, trigger: configuration.isPressed) { depth in
            Canvas { context, size in
                context.scaleBy(x: size.width / 128, y: size.height / 80)
                let orange = Color(red: 1, green: 0.61, blue: 0.03)
                let purple = Color(red: 0.35, green: 0.16, blue: 0.4)

                // Gold pedestal and the diagonal shadow cast by the cap.
                context.fill(Path(ellipseIn: CGRect(x: 0, y: 22, width: 128, height: 58)), with: .color(orange))
                context.fill(Path(CGRect(x: 0, y: 43, width: 128, height: 8)), with: .color(orange))
                let face = Path(ellipseIn: CGRect(x: 0, y: 14, width: 128, height: 58))
                context.fill(face, with: .color(Color(red: 1, green: 0.91, blue: 0.36)))
                var shadow = context
                shadow.clip(to: face)
                shadow.translateBy(x: 0, y: 43)
                shadow.rotate(by: .degrees(-17))
                shadow.fill(Path(CGRect(x: -20, y: 0, width: 112, height: 41)), with: .color(orange))

                // The stem shortens as the switch travels into the pedestal.
                context.fill(Path(ellipseIn: CGRect(x: 18, y: 21, width: 92, height: 40)), with: .color(purple))
                context.fill(Path(CGRect(x: 18, y: 20 + depth, width: 92, height: 21 - depth)), with: .color(purple))
                context.translateBy(x: 0, y: depth)
                let rim = Path(ellipseIn: CGRect(x: 18, y: 1, width: 92, height: 38))
                context.fill(rim, with: .color(Color(red: 0.76, green: 0.37, blue: 0.86)))
                let cap = Path(ellipseIn: CGRect(x: 21, y: 0, width: 86, height: 33))
                context.fill(cap, with: .color(Color(red: 0.6, green: 0.04, blue: 0.76)))
            }
        } keyframes: { _ in
            LinearKeyframe(configuration.isPressed ? 20 : 0, duration: reduceMotion ? 0 : 0.08)
        }
        .contentShape(.rect.inset(by: -12))
    }
}
