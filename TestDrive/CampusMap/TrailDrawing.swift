import SwiftUI

/// Only this drawing interpolates between stops. The scroll view, text and
/// button hit areas stay in the same coordinate space throughout a move.
@Animatable
struct TrailDrawing: View {
    @AnimatableIgnored let guide: MapGuide
    var progress: CGFloat

    var body: some View {
        Canvas { context, _ in
            let traveled = Trail.path(to: progress)
            context.stroke(
                Trail.fullPath,
                with: .color(guide.trail.opacity(0.74)),
                style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [8, 9])
            )
            context.stroke(traveled, with: .color(guide.trail), lineWidth: 4)
            for stop in MapProgress.stops {
                draw(stop, in: &context)
            }
            if let feet = traveled.currentPoint {
                drawGuide(at: feet, in: &context)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ stop: MapProgress, in context: inout GraphicsContext) {
        let point = Trail.points[stop.id]
        let filled = CGFloat(stop.id) <= progress
        let radius: CGFloat = stop.isMilestone ? 13 : 7.5
        let circle = Path(ellipseIn: CGRect(
            x: point.x - radius, y: point.y - radius,
            width: radius * 2, height: radius * 2
        ))
        let color = stop.isMilestone ? guide.trail : guide.stone
        context.fill(circle, with: .color(filled ? color : guide.paper))
        context.stroke(circle, with: .color(guide.trail), lineWidth: 3)

        if stop.isMilestone && filled {
            var check = Path()
            check.move(to: CGPoint(x: point.x - 5, y: point.y))
            check.addLine(to: CGPoint(x: point.x - 1.5, y: point.y + 3.5))
            check.addLine(to: CGPoint(x: point.x + 5.5, y: point.y - 4))
            context.stroke(check, with: .color(.white), style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))
        }
    }

    private func drawGuide(at point: CGPoint, in context: inout GraphicsContext) {
        let hop = abs(sin(progress * .pi))
        let landing = Path(ellipseIn: CGRect(x: point.x - 20, y: point.y - 20, width: 40, height: 40))
        context.fill(landing, with: .color(guide.accent.opacity(0.28)))
        context.stroke(landing, with: .color(guide.accent), lineWidth: 3)

        let height: CGFloat = 66
        let width = height * (guide == .yumi ? 312 / 320 : 245 / 359)
        context.translateBy(x: point.x, y: point.y - 9 - 10 * hop)
        if guide == .yumi && point.x > Trail.size.width / 2 {
            context.scaleBy(x: -1, y: 1)
        }
        context.draw(Image(guide.character), in: CGRect(x: -width / 2, y: -height, width: width, height: height))
    }
}
