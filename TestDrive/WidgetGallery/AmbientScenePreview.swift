import SwiftUI

struct AmbientScenePreview: UIViewRepresentable {
    let scene: AmbientScene
    let size: CGSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.layer.contents = UIImage(named: scene.asset + ".jpg")?.cgImage
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        let tile = scene.frameSize(for: size)
        let columns = AmbientScene.columns
        let rows = AmbientScene.rows
        let w = size.width / tile.width
        let h = size.height / tile.height
        let rects = (0..<AmbientScene.frames).map { index in
            CGRect(
                x: (Double(index % columns) + (1 - w) / 2) / Double(columns),
                y: (Double(index / columns) + (1 - h) / 2) / Double(rows),
                width: w / Double(columns), height: h / Double(rows)
            )
        }
        let layer = view.layer
        if layer.contentsRect == rects[0], (layer.animation(forKey: "scene") == nil) == reduceMotion { return }
        layer.contentsRect = rects[0]
        layer.removeAnimation(forKey: "scene")
        guard !reduceMotion else { return }
        let animation = CAKeyframeAnimation(keyPath: "contentsRect")
        animation.values = rects.map { NSValue(cgRect: $0) }
        animation.calculationMode = .discrete
        animation.duration = scene.duration
        animation.repeatCount = .infinity
        layer.add(animation, forKey: "scene")
    }
}
