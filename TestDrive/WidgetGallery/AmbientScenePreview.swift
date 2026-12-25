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
            let sheets = scene.layers(for: size)
            for (index, sheet) in sheets.enumerated() {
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
            clipsToBounds = true
            for sprite in scene.sprites(in: sheets[0].tile, animated: !reduceMotion) {
                let container = CALayer()
                let image = CALayer()
                image.frame = CGRect(origin: .zero, size: sprite.frame.size)
                image.contents = UIImage(named: sprite.name)?.cgImage
                image.opacity = sprite.opacity
                container.addSublayer(image)
                layer.addSublayer(container)
                layers.append((container, sprite.frame))
                guard !reduceMotion else { continue }
                func animate(_ key: String, from: Any, to: Any, duration: Double, travel: Bool = false) {
                    let animation = CABasicAnimation(keyPath: key)
                    animation.fromValue = from
                    animation.toValue = to
                    animation.duration = duration
                    animation.beginTime = start
                    animation.repeatCount = .infinity
                    animation.autoreverses = !travel
                    animation.timingFunction = CAMediaTimingFunction(name: travel ? .linear : .easeInEaseOut)
                    image.add(animation, forKey: key)
                }
                if sprite.offset != .zero {
                    animate("position", from: image.position,
                            to: CGPoint(x: image.position.x + sprite.offset.width, y: image.position.y + sprite.offset.height),
                            duration: sprite.duration, travel: sprite.travels)
                }
                if sprite.scale.width != 1 {
                    animate("transform.scale.x", from: 1, to: sprite.scale.width, duration: sprite.pulse)
                }
                if sprite.scale.height != 1 {
                    animate("transform.scale.y", from: 1, to: sprite.scale.height, duration: sprite.pulse)
                }
                if sprite.opacity != sprite.fadeTo {
                    animate("opacity", from: sprite.opacity, to: sprite.fadeTo, duration: sprite.pulse)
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
