import SwiftUI

struct SplitFlapDigit: View {
    let previous: CGImage
    let current: CGImage
    let value: Int
    let metal: Bool

    var body: some View {
        KeyframeAnimator(initialValue: 1.0, trigger: value) { progress in
            if metal {
                MetalFlapView(previous: previous, current: current, progress: previous === current ? 1 : progress)
            } else if previous === current || progress >= 1 {
                Image(decorative: current, scale: 3).resizable()
            } else {
                GeometryReader { proxy in
                    let size = proxy.size
                    VStack(spacing: 0) {
                        half(current, size: size, top: true)
                            .overlay {
                                if progress < 0.5 {
                                    half(previous, size: size, top: true)
                                        .rotation3DEffect(
                                            .degrees(-180 * progress), axis: (1, 0, 0),
                                            anchor: .bottom, perspective: 0.14
                                        )
                                }
                            }
                        half(previous, size: size, top: false)
                            .overlay {
                                if progress >= 0.5 {
                                    half(current, size: size, top: false)
                                        .rotation3DEffect(
                                            .degrees(180 * (1 - progress)), axis: (1, 0, 0),
                                            anchor: .top, perspective: 0.14
                                        )
                                }
                            }
                    }
                }
            }
        } keyframes: { _ in
            MoveKeyframe(0)
            LinearKeyframe(1, duration: SplitFlapBoard.flipDuration)
        }
    }

    private func half(_ image: CGImage, size: CGSize, top: Bool) -> some View {
        Image(decorative: image, scale: 3)
            .resizable()
            .frame(width: size.width, height: size.height)
            .frame(height: size.height / 2, alignment: top ? .top : .bottom)
            .clipped()
    }
}
