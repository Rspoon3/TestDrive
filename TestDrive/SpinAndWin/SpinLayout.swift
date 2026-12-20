import SwiftUI

/// Keeps the Metal viewport and the interactive SwiftUI controls in the same coordinate space.
struct SpinLayout {
    let size: CGSize
    let buttonCenter: CGPoint
    let buttonWidth: CGFloat
    let wheel: CGRect
    let pitch: CGFloat
    let header: CGRect
    let awardCenter: CGPoint
    let awardWidth: CGFloat

    init(size: CGSize, insets: EdgeInsets, isCombined: Bool = false) {
        self.size = size
        let width = size.width
        let height = size.height
        buttonWidth = min(width * 0.24, max(72, height * 0.116))
        let buttonY = min(height * 0.9, height - insets.bottom - buttonWidth * 0.3125 - 4)
        buttonCenter = CGPoint(x: width / 2, y: buttonY)
        let bottom = buttonY - buttonWidth * 0.3125 - height * 0.009
        let headerTop = max(insets.top + 3, height * 0.04)
        let headerHeight = max(0, min(height * 0.235, width * 0.51, (bottom - headerTop) * 0.34))
        header = CGRect(x: width / 2 - headerHeight, y: headerTop, width: 2 * headerHeight, height: headerHeight)
        awardCenter = CGPoint(x: width / 2, y: height * 0.45)
        awardWidth = min(width, height * 0.78)
        let top = isCombined ? header.maxY : max(insets.top + 8, height * 0.086)
        let boardWidth = min(width * 0.69, max(width * 0.55, height * 0.36), height * 0.82)
        wheel = CGRect(x: (width - boardWidth) / 2, y: top, width: boardWidth, height: max(1, bottom - top))
        let rows: CGFloat = wheel.height > 500 && !isCombined ? 7 : wheel.height > 335 ? 5 : 3
        pitch = wheel.height / (rows + 0.3)
    }
}
