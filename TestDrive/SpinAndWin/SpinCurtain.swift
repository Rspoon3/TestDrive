import QuartzCore
import SwiftUI

/// Resets the reel behind the closed curtains, ready for another play.
struct SpinCurtain: View {
    let landsAt: TimeInterval

    var body: some View {
        TimelineView(.animation) { _ in
            let elapsed = CACurrentMediaTime() - landsAt
            let progress = min(1, max(0, (0.5 - abs(elapsed - 5.05)) / 0.4))
            let closed = progress * progress * (3 - 2 * progress)
            Canvas { context, size in
                let purple = Color(red: 0.38, green: 0.1, blue: 0.78)
                let dark = Color(red: 0.29, green: 0.06, blue: 0.65)
                let width = size.width
                let height = size.height
                for sign: CGFloat in [-1, 1] {
                    var curtain = context
                    curtain.translateBy(x: width / 2, y: 0)
                    curtain.scaleBy(x: sign, y: 1)
                    curtain.translateBy(x: width * 0.52 * (1 - closed), y: 0)
                    for i in 0..<6 {
                        let x = CGFloat(i) * width * 0.10
                        curtain.fill(Path(CGRect(x: x - 1, y: 0, width: width * 0.101, height: height)),
                                     with: .linearGradient(Gradient(colors: [dark, purple, dark]),
                                                           startPoint: CGPoint(x: x, y: 0),
                                                           endPoint: CGPoint(x: x + width * 0.10, y: 0)))
                    }
                }
                context.translateBy(x: width / 2, y: -width * 0.27 * (1 - closed))
                context.scaleBy(x: 1, y: min(1, height / width))
                for x in [-0.6, 0, 0.6] {
                    for i in 0..<6 {
                        let r = width * (0.42 - CGFloat(i) * 0.04)
                        let frame = CGRect(x: x * width - r, y: -0.62*r, width: 2*r, height: 1.24*r)
                        context.fill(Path(ellipseIn: frame), with: .color(i.isMultiple(of: 2) ? dark : purple))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
