import QuartzCore
import SwiftUI

/// The little stage guest dives onto the button, then watches the reel from the floor.
struct StageGuest: View {
    let startedAt: CFTimeInterval
    let buttonCenter: CGPoint
    let buttonWidth: CGFloat

    @Animatable
    private struct Pose: Animatable {
        var x: CGFloat
        var y: CGFloat
        var tilt: Double
        var scale: CGFloat = 1
    }

    // MARK: - Body

    var body: some View {
        let flight = flightPath
        TimelineView(.animation) { _ in
            let time = max(0, CACurrentMediaTime() - startedAt)
            let pose = flight.value(time: min(flight.duration, time))
            let bounce = time > 1.95 ? 1 + 0.036 * sin((time - 1.95) * 6) : 1
            Canvas { context, size in
                context.translateBy(x: size.width / 2, y: size.height / 2)
                context.scaleBy(x: size.width / 160, y: size.width / 160)
                // Keep both soles planted while the guest breathes.
                context.translateBy(x: 0, y: 68 * (1 - bounce))
                context.scaleBy(x: 1, y: bounce)
                drawGuest(in: &context, time: time)
            }
            .frame(width: buttonWidth * 1.25, height: buttonWidth * 1.25)
            .scaleEffect(pose.scale)
            .rotationEffect(.degrees(pose.tilt))
            .position(x: buttonCenter.x + pose.x, y: buttonCenter.y + pose.y)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - Flight

    private var flightPath: KeyframeTimeline<Pose> {
        let w = buttonWidth
        let h = buttonCenter.y
        let entry = Pose(x: -buttonCenter.x - 2 * w, y: -0.10 * h, tilt: 55, scale: 4)
        let press = Pose(x: 0, y: -0.30 * w, tilt: -242)
        return KeyframeTimeline(initialValue: entry) {
            KeyframeTrack {
                LinearKeyframe(entry, duration: 0.13)
                CubicKeyframe(Pose(x: 0.94 * w, y: -0.38 * h, tilt: 55, scale: 1.42), duration: 0.24)
                CubicKeyframe(Pose(x: 1.23 * w, y: -0.48 * h, tilt: -12), duration: 0.11)
                CubicKeyframe(Pose(x: 0.18 * w, y: -0.65 * h, tilt: -44), duration: 0.19)
                CubicKeyframe(Pose(x: 0, y: -0.66 * h, tilt: -65), duration: 0.13)
                CubicKeyframe(Pose(x: 0, y: -0.52 * h, tilt: -170), duration: 0.18)
                CubicKeyframe(press, duration: 0.23)
                LinearKeyframe(press, duration: 0.14)
                CubicKeyframe(Pose(x: -0.42 * w, y: -1.08 * w, tilt: -416), duration: 0.18)
                CubicKeyframe(Pose(x: -0.83 * w, y: -0.93 * w, tilt: -611), duration: 0.18)
                CubicKeyframe(Pose(x: -0.98 * w, y: -0.33 * w, tilt: -717, scale: 0.91), duration: 0.13)
                CubicKeyframe(Pose(x: -0.98 * w, y: -0.37 * w, tilt: -720), duration: 0.11)
            }
        }
    }

    // MARK: - Drawing

    private func drawGuest(in context: inout GraphicsContext, time: Double) {
        let pink = Color(red: 1, green: 0.32, blue: 0.58)
        let shade = Color(red: 0.72, green: 0.19, blue: 0.39)
        let cape = Color(red: 0.16, green: 0.31, blue: 0.55)
        let blue = Color(red: 0.18, green: 0.54, blue: 0.97)
        let ink = Color(red: 0.33, green: 0.18, blue: 0.06)
        let wave = (time < 1.85 ? 10 : 2) * sin(time * 12)

        for direction: CGFloat in [-1, 1] {
            var side = context
            side.scaleBy(x: direction, y: 1)
            side.fill(Path { path in
                path.move(to: .zero)
                path.addLine(to: CGPoint(x: 38, y: 4))
                path.addQuadCurve(to: CGPoint(x: 44 + direction * wave, y: 57),
                                  control: CGPoint(x: 46, y: 40))
                path.addLine(to: CGPoint(x: 35, y: 63))
                path.addLine(to: CGPoint(x: 33, y: 42))
                path.addLine(to: CGPoint(x: 0, y: 47))
            }, with: .color(cape))
            side.fill(Path(CGRect(x: 23, y: 26, width: 10, height: 30)), with: .color(blue))
            side.fill(Path(CGRect(x: 10, y: 50, width: 25, height: 18)), with: .color(pink))
            side.fill(Path { path in
                path.move(to: CGPoint(x: 10, y: 50))
                path.addLine(to: CGPoint(x: 20, y: 68))
                path.addLine(to: CGPoint(x: 10, y: 68))
            }, with: .color(shade))
        }
        let head = Path(ellipseIn: CGRect(x: -39, y: -39, width: 78, height: 78))
        context.fill(head, with: .color(shade))
        context.fill(Path(ellipseIn: CGRect(x: -37, y: -39, width: 76, height: 72)), with: .color(pink))

        let blink = (1.16...1.4).contains(time) || (1.79...1.87).contains(time)
            || time.truncatingRemainder(dividingBy: 2.65) < 0.09
        if blink {
            context.stroke(Path { path in
                path.move(to: CGPoint(x: -20, y: 2))
                path.addQuadCurve(to: CGPoint(x: 20, y: 2), control: CGPoint(x: 0, y: 13))
            }, with: .color(ink), lineWidth: 3)
            return
        }

        let gaze = sin(2.6 * time)
        context.translateBy(x: 2 * gaze, y: time < 1.15 ? -12 : -3)
        context.fill(Path(ellipseIn: CGRect(x: -23, y: -23, width: 46, height: 46)), with: .color(.white))
        context.translateBy(x: 9 * gaze, y: -5)
        context.stroke(Path { path in
            path.move(to: CGPoint(x: -10, y: 0))
            path.addLine(to: CGPoint(x: 10, y: 0))
            path.move(to: CGPoint(x: 0, y: -10))
            path.addLine(to: CGPoint(x: 0, y: 10))
        }, with: .color(ink), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
    }
}
