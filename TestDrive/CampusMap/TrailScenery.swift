import SwiftUI

struct TrailScenery: View {
    let guide: MapGuide

    var body: some View {
        ZStack {
            Canvas { context, _ in
                for (index, center) in Self.landmarks.enumerated() {
                    var detail = context
                    detail.translateBy(x: center.x, y: center.y)
                    if guide == .yumi {
                        drawContours(in: &detail)
                        if index.isMultiple(of: 2) {
                            drawPeaks(in: &detail)
                        } else {
                            drawPines(in: &detail)
                        }
                    } else {
                        drawSpace(in: &detail, planet: index.isMultiple(of: 2))
                    }
                }
            }

            ForEach(Self.rewards.indices, id: \.self) { index in
                let reward = Self.rewards[index]
                HStack(spacing: 3) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(Color(red: 0.97, green: 0.65, blue: 0.15))
                    Text("\(reward.xp) XP")
                        .foregroundStyle(guide.background.opacity(0.78))
                }
                .font(.caption.weight(.bold))
                .position(x: reward.x, y: reward.y)
            }

            Image(guide.camp)
                .resizable()
                .scaledToFit()
                .frame(width: 31, height: 38)
                .rotationEffect(.degrees(-6))
                .position(x: 33, y: 2535)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // The XP annotations are the example rewards shown on the reference map.
    private static let rewards: [(x: CGFloat, y: CGFloat, xp: Int)] = [
        (265, 2546, 200), (125, 2343, 200), (157, 2065, 200),
        (138, 1845, 414), (266, 1583, 414), (142, 1369, 414),
        (217, 1137, 1235), (139, 926, 1235), (243, 653, 1235),
        (95, 444, 2250), (191, 182, 2250)
    ]

    private static let landmarks: [CGPoint] = [
        (266, 2156), (63, 2393), (258, 1670), (63, 1462),
        (282, 853), (45, 1009), (75, 257), (265, 722)
    ].map { CGPoint(x: $0, y: $1) }

    private func drawContours(in context: inout GraphicsContext) {
        // A few faint contour lines around each grove and peak.
        var lines = context
        lines.rotate(by: .degrees(-24))
        for radius in stride(from: 57, through: 111, by: 14) {
            let r = CGFloat(radius)
            let rect = CGRect(x: -r, y: -0.6 * r, width: 2 * r, height: 1.2 * r)
            lines.stroke(Path(ellipseIn: rect), with: .color(guide.trail.opacity(0.10)), lineWidth: 1)
            lines.translateBy(x: 4, y: -1)
        }
    }

    private func drawPeaks(in context: inout GraphicsContext) {
        for (x, y, height) in [(-21.0, 16.0, 32.0), (12.0, 16.0, 52.0)] {
            var peak = context
            peak.translateBy(x: x, y: y)
            peak.scaleBy(x: height, y: height)
            let outline = Path { path in
                path.move(to: CGPoint(x: -0.73, y: 0))
                path.addLine(to: CGPoint(x: 0, y: -1))
                path.addLine(to: CGPoint(x: 0.73, y: 0))
                path.closeSubpath()
            }
            peak.fill(outline, with: .color(guide.paper))
            peak.fill(outline, with: .color(guide.trail.opacity(0.26)))
            let face = Path { path in
                path.move(to: CGPoint(x: 0, y: -1))
                path.addLine(to: CGPoint(x: -0.13, y: 0))
                path.addLine(to: CGPoint(x: 0.73, y: 0))
            }
            peak.fill(face, with: .color(guide.trail.opacity(0.22)))
            let snow = Path { path in
                path.move(to: CGPoint(x: 0, y: -0.94))
                path.addLine(to: CGPoint(x: -0.26, y: -0.56))
                path.addLine(to: CGPoint(x: -0.1, y: -0.64))
                path.addLine(to: CGPoint(x: 0.02, y: -0.53))
                path.addLine(to: CGPoint(x: 0.12, y: -0.66))
                path.addLine(to: CGPoint(x: 0.26, y: -0.56))
            }
            peak.fill(snow, with: .color(guide.paper))
        }
    }

    private func drawPines(in context: inout GraphicsContext) {
        for (x, y, scale) in [(-20.0, -1.0, 0.76), (0.0, 4.0, 1.0), (22.0, 10.0, 0.56)] {
            var tree = context
            tree.translateBy(x: x, y: y)
            tree.scaleBy(x: scale, y: scale)
            tree.fill(Path(CGRect(x: -2, y: 10, width: 4, height: 12)), with: .color(guide.background.opacity(0.45)))
            for tier in 0...2 {
                let side = 9 + CGFloat(tier) * 2
                let base = -5 + CGFloat(tier) * 10
                let foliage = Path { path in
                    path.move(to: CGPoint(x: -side, y: base))
                    path.addLine(to: CGPoint(x: 0, y: base - 23))
                    path.addLine(to: CGPoint(x: side, y: base))
                }
                tree.fill(foliage, with: .color(guide.trail.opacity(0.42)))
            }
        }
    }

    private func drawSpace(in context: inout GraphicsContext, planet: Bool) {
        let stars = context.resolve(Image(systemName: "sparkles"))
        context.opacity = 0.42
        context.draw(stars, in: CGRect(x: -45, y: -32, width: 20, height: 21))
        context.draw(stars, in: CGRect(x: 28, y: 16, width: 13, height: 14))
        if planet {
            context.rotate(by: .degrees(-23))
            context.fill(Path(ellipseIn: CGRect(x: -23, y: -23, width: 46, height: 46)), with: .color(guide.trail.opacity(0.6)))
            context.stroke(Path(ellipseIn: CGRect(x: -39, y: -6, width: 78, height: 12)), with: .color(guide.trail), lineWidth: 3)
        }
    }
}
