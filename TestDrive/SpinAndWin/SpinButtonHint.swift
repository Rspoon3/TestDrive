import SwiftUI

struct SpinButtonHint: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 128
            Self.hand
                .stroke(Color(red: 1, green: 1, blue: 0.62), style: StrokeStyle(lineWidth: 16, lineJoin: .round))
                .fill(LinearGradient(colors: [
                    Color(red: 1, green: 0.72, blue: 0.03), Color(red: 1, green: 0.67, blue: 0)
                ], startPoint: .top, endPoint: .bottom))
                .frame(width: 144, height: 156)
                .scaleEffect(scale)
                .position(x: 82 * scale, y: -118 * scale)
                .keyframeAnimator(initialValue: CGFloat.zero, repeating: !reduceMotion) { hand, phase in
                    let ripple = max(0, (phase - 0.45) / 0.55)
                    hand
                        .offset(y: (1 - cos(phase * 2 * .pi)) * 28 * scale)
                        .background {
                            Ellipse()
                                .stroke(.white.opacity(0.35 * sin(Double(ripple) * .pi)), lineWidth: 6 * scale)
                                .frame(width: 88 * scale, height: 36 * scale)
                                .scaleEffect(0.8 + ripple * 1.6)
                                .position(x: 64 * scale, y: 19 * scale)
                        }
                } keyframes: { _ in
                    LinearKeyframe(1, duration: 1)
                }
        }
    }

    private static let hand = Path { path in
        path.move(to: CGPoint(x: 9, y: 77))
        path.addLine(to: CGPoint(x: 56, y: 23))
        path.addCurve(to: CGPoint(x: 136, y: 47), control1: CGPoint(x: 83, y: -7), control2: CGPoint(x: 136, y: 12))
        path.addLine(to: CGPoint(x: 136, y: 92))
        for (x, y) in [(113, 92), (90, 98), (67, 102), (44, 136)] {
            path.addLine(to: CGPoint(x: x + 23, y: y))
            path.addRelativeArc(center: CGPoint(x: CGFloat(x) + 11.5, y: CGFloat(y)), radius: 11.5,
                                startAngle: .zero, delta: .degrees(180))
        }
        path.addLine(to: CGPoint(x: 44, y: 68))
        path.addLine(to: CGPoint(x: 26, y: 88))
        path.addCurve(to: CGPoint(x: 9, y: 77), control1: CGPoint(x: 17, y: 97), control2: CGPoint(x: 3, y: 88))
        path.closeSubpath()
    }
}
