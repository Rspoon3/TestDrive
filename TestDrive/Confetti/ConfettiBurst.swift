//
//  ConfettiBurst.swift
//  PhotoRanker
//

import EmitterBehaviors
import UIKit

/// Builds the emitter layers for the burst, using the EmitterBehaviors package for the private emitter behaviors.
///
/// Approximates the iMessage confetti effect, following Bryce Bostwick's write-up.
enum ConfettiBurst {
    enum Shape: CaseIterable {
        case rectangle
        case circle
    }

    static let colors: [CGColor] = [
        CGColor(red: 0.95, green: 0.26, blue: 0.33, alpha: 1),
        CGColor(red: 0.98, green: 0.55, blue: 0.20, alpha: 1),
        CGColor(red: 0.99, green: 0.80, blue: 0.20, alpha: 1),
        CGColor(red: 0.45, green: 0.80, blue: 0.35, alpha: 1),
        CGColor(red: 0.20, green: 0.75, blue: 0.70, alpha: 1),
        CGColor(red: 0.25, green: 0.55, blue: 0.95, alpha: 1),
        CGColor(red: 0.45, green: 0.35, blue: 0.90, alpha: 1),
        CGColor(red: 0.85, green: 0.35, blue: 0.80, alpha: 1),
        CGColor(red: 0.95, green: 0.45, blue: 0.60, alpha: 1),
    ]

    /// A background layer that fakes depth, then the foreground layer.
    static func makeLayers(bounds: CGRect) -> [CAEmitterLayer] {
        [makeLayer(bounds: bounds, isBackground: true), makeLayer(bounds: bounds, isBackground: false)]
    }

    // MARK: - Private Helpers

    /// Draws one piece at runtime so there are no image assets to ship.
    private static func image(color: CGColor, shape: Shape) -> CGImage? {
        let size = shape == .rectangle ? CGSize(width: 20, height: 13) : CGSize(width: 10, height: 10)
        guard let context = CGContext(
            data: nil,
            width: Int(size.width),
            height: Int(size.height),
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        context.setFillColor(color)
        let rect = CGRect(origin: .zero, size: size)
        switch shape {
        case .rectangle: context.fill(rect)
        case .circle: context.fillEllipse(in: rect)
        }
        return context.makeImage()
    }

    private static func makeLayer(bounds: CGRect, isBackground: Bool) -> CAEmitterLayer {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)

        let layer = CAEmitterLayer()
        layer.frame = bounds
        layer.emitterShape = .sphere
        layer.emitterPosition = center
        layer.emitterSize = CGSize(width: 100, height: 100)
        layer.beginTime = CACurrentMediaTime()
        if isBackground {
            layer.opacity = 0.5
            layer.speed = 0.95
        }

        // One cell per color and shape. Cells need names so gravity can be animated per cell.
        layer.emitterCells = colors.flatMap { color in
            Shape.allCases.compactMap { shape -> CAEmitterCell? in
                guard let image = image(color: color, shape: shape) else { return nil }
                let cell = CAEmitterCell()
                cell.name = UUID().uuidString
                cell.contents = image
                cell.beginTime = 0.1
                cell.birthRate = 100
                cell.lifetime = 10
                cell.emissionRange = .pi
                cell.spin = 4
                cell.spinRange = 8
                cell.velocityRange = 0 // the attractor launches the pieces
                cell.yAcceleration = 0 // gravity is animated below
                cell.scale = isBackground ? 0.5 : 1

                // Flat 3D planes that tumble instead of camera-facing sprites.
                cell.particleType = .plane
                cell.orientationRange = .pi
                cell.orientationLongitude = .pi / 2
                cell.orientationLatitude = .pi / 2
                return cell
            }
        }

        // A slow sideways sway and a fast vertical shimmer.
        let sway = WaveBehavior()
        sway.force = [100, 0, 0]
        sway.frequency = 0.5

        let shimmer = WaveBehavior()
        shimmer.force = [0, 500, 0]
        shimmer.frequency = 3

        // A repelling attractor makes the burst.
        let attractor = AttractorBehavior()
        attractor.stiffness = 5
        attractor.radius = 300
        attractor.position = CGPoint(x: center.x, y: center.y + 20)
        attractor.zPosition = -70
        attractor.falloff = -290 // negative falloff repels

        // Drag slows the burst down.
        let drag = DragBehavior()
        drag.drag = 2

        layer.emitterBehaviors = [sway, shimmer, attractor, drag]

        // Each animation sets the model value to where it ends up, then animates from where it starts,
        // so the property settles on the end value once the animation is removed.

        // Blast outward hard, then relax.
        let blast = CAKeyframeAnimation(keyPath: attractor.keyPath(for: \.stiffness))
        blast.values = [80, 5, 5]
        blast.keyTimes = [0, 0.4, 1]
        blast.duration = 3
        blast.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(blast, forKey: "blast")

        // Emit for one second only.
        layer.birthRate = 0
        let burst = CABasicAnimation(keyPath: "birthRate")
        burst.fromValue = 1
        burst.toValue = 0
        burst.duration = 1
        layer.add(burst, forKey: "burst")

        // Ramp drag up quickly so pieces slow after the initial launch.
        let slow = CABasicAnimation(keyPath: drag.keyPath(for: \.drag))
        slow.fromValue = 0
        slow.toValue = 2
        slow.duration = 0.35
        layer.add(slow, forKey: "slow")

        // Let gravity take over. CAEmitterLayer has no layer-wide gravity, so animate each cell.
        for name in layer.emitterCells?.compactMap(\.name) ?? [] {
            let gravity = CAKeyframeAnimation(keyPath: "emitterCells.\(name).yAcceleration")
            gravity.values = [0, 0, 100, 2000, 4000]
            gravity.keyTimes = [0, 0.05, 0.1, 0.5, 1]
            gravity.duration = 6
            gravity.fillMode = .forwards
            gravity.isRemovedOnCompletion = false
            layer.add(gravity, forKey: "gravity-\(name)")
        }

        return layer
    }
}
