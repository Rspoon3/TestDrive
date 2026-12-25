import SwiftUI

struct AmbientScenePreview: UIViewRepresentable {
    let scene: AmbientScene
    let size: CGSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeUIView(context: Context) -> SceneView { SceneView() }

    func updateUIView(_ view: SceneView, context: Context) {
        view.configure(scene: scene, size: size, reduceMotion: reduceMotion)
    }

    final class SceneView: UIView {
        private let start = CACurrentMediaTime()
        private var scene: AmbientScene?
        private var size: CGSize = .zero
        private var reduceMotion = false
        private var layers: [(CALayer, CGRect)] = []

        func configure(scene: AmbientScene, size: CGSize, reduceMotion: Bool) {
            guard self.scene != scene || self.size != size || self.reduceMotion != reduceMotion else { return }
            self.scene = scene
            self.size = size
            self.reduceMotion = reduceMotion
            backgroundColor = UIColor(red: 0.078, green: 0.043, blue: 0.027, alpha: 1)
            for (layer, _) in layers { layer.removeFromSuperlayer() }
            layers.removeAll(keepingCapacity: true)
            for (index, sheet) in scene.layers(for: size).enumerated() {
                let tile = sheet.tile
                let width = tile.width * CGFloat(sheet.columns)
                let height = tile.height * CGFloat(sheet.rows)
                let rects = (0..<(sheet.columns * sheet.rows)).map { index in
                    CGRect(
                        x: (CGFloat(index % sheet.columns) * tile.width - tile.minX) / width,
                        y: (CGFloat(index / sheet.columns) * tile.height - tile.minY) / height,
                        width: sheet.viewport.width / width, height: sheet.viewport.height / height
                    )
                }
                let content = CALayer()
                content.contents = UIImage(named: sheet.filename)?.cgImage
                content.contentsRect = rects[0]
                layer.addSublayer(content)
                if rects.count > 1 && (!reduceMotion || scene == .hourglass) {
                    let animation = CAKeyframeAnimation(keyPath: "contentsRect")
                    animation.values = (rects + [rects[0]]).map { NSValue(cgRect: $0) }
                    animation.keyTimes = (0...rects.count).map { NSNumber(value: Double($0) / Double(rects.count)) }
                    animation.calculationMode = .discrete
                    animation.beginTime = start
                    animation.duration = sheet.duration
                    animation.repeatCount = .infinity
                    content.add(animation, forKey: "scene")
                    if sheet.driftDuration > 0 {
                        let drift = CABasicAnimation(keyPath: "transform.translation")
                        drift.fromValue = NSValue(cgSize: CGSize(width: -sheet.drift.width, height: -sheet.drift.height))
                        drift.toValue = NSValue(cgSize: sheet.drift)
                        drift.duration = sheet.driftDuration
                        drift.autoreverses = true
                        drift.repeatCount = .infinity
                        drift.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                        content.add(drift, forKey: "drift")
                    }
                }
                layers.append((content, sheet.viewport))
                if scene == .hourglass && index == 0 {
                    let sand = HourglassSand(tile: tile, particles: !reduceMotion)
                    let mechanism = sand.makeLayer(start: start)
                    layer.addSublayer(mechanism)
                    layers.append((mechanism, sand.viewport))
                }
            }
            setNeedsLayout()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard size.width > 0 else { return }
            let scale = CGAffineTransform(scaleX: bounds.width / size.width, y: bounds.height / size.height)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            for (layer, viewport) in layers {
                layer.bounds = CGRect(origin: .zero, size: viewport.size)
                layer.position = CGPoint(x: viewport.midX * scale.a, y: viewport.midY * scale.d)
                layer.setAffineTransform(scale)
            }
            CATransaction.commit()
        }
    }
}
