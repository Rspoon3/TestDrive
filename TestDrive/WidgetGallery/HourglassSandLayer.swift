import SwiftUI
import ChronoArchiveKit

extension HourglassSand {
    @MainActor
    func makeLayer(start: CFTimeInterval) -> CALayer {
        let bounds = CGRect(origin: .zero, size: viewport.size)
        func render(_ node: Node) -> CALayer {
            let layer = CALayer()
            layer.frame = bounds
            switch node {
            case let .image(name, frame):
                layer.frame = frame
                layer.contents = UIImage(named: name)?.cgImage
            case let .grain(color, frame):
                layer.frame = frame
                layer.cornerRadius = min(frame.width, frame.height) / 2
                layer.backgroundColor = CGColor(srgbRed: color.r, green: color.g, blue: color.b, alpha: color.a)
            case let .clip(mask, children):
                layer.mask = render(mask)
                for child in children { layer.addSublayer(render(child)) }
            case let .move(motion, children):
                for child in children { layer.addSublayer(render(child)) }
                let fall = CABasicAnimation(keyPath: "position")
                fall.fromValue = layer.position
                fall.toValue = CGPoint(x: layer.position.x + motion.x, y: layer.position.y + motion.y)
                if let points = motion.curve.controlPoints {
                    fall.timingFunction = CAMediaTimingFunction(
                        controlPoints: Float(points.c1x), Float(points.c1y), Float(points.c2x), Float(points.c2y)
                    )
                } else {
                    fall.timingFunction = CAMediaTimingFunction(name: .linear)
                }
                fall.duration = motion.duration
                fall.beginTime = start + motion.delay
                fall.repeatCount = .infinity
                layer.add(fall, forKey: "motion")
            }
            return layer
        }
        let container = CALayer()
        container.bounds = bounds
        for node in nodes { container.addSublayer(render(node)) }
        return container
    }
}
