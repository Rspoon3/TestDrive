import SwiftUI

/// A single prize reel or one combined play across independent Pay prize tables.
struct SpinAndWinView: View {
    private let points: [Int]
    private let winningIndex: Int?
    private let batch: PaySpinBatch?
    private let onClose: (() -> Void)?
    private let onWin: (Int) -> Void

    /// Entries follow the initial center tile. Omit winningIndex for a uniform draw.
    init(points: [Int], winningIndex: Int? = nil, onClose: (() -> Void)? = nil,
         onWin: @escaping (Int) -> Void = { _ in }) {
        self.points = points
        self.winningIndex = winningIndex
        self.batch = nil
        self.onClose = onClose
        self.onWin = onWin
    }

    /// Provide one list per spin, optionally with one zero-based winning index per list.
    /// The callback receives the sum once, even if the animation is skipped.
    init(paySpins: [[Int]], winningIndices: [Int]? = nil, onClose: (() -> Void)? = nil,
         onWin: @escaping (Int) -> Void = { _ in }) {
        batch = PaySpinBatch(spins: paySpins, winningIndices: winningIndices)
        points = batch?.tiles ?? []
        winningIndex = nil
        self.onClose = onClose
        self.onWin = onWin
    }

    var body: some View {
        if points.isEmpty || winningIndex.map({ !points.indices.contains($0) }) == true {
            ContentUnavailableView("Check the prize list", systemImage: "exclamationmark.triangle",
                                   description: Text("Check each spin’s point values and winning tile."))
        } else {
            SpinStage(points: points, winningIndex: winningIndex, batch: batch, onClose: onClose, onWin: onWin)
                .id(points)
                .id(batch)
                .preferredColorScheme(.dark)
        }
    }
}

#Preview("Combined prizes") {
    SpinAndWinView(paySpins: [[10, 30], [5, 10, 50], [50, 100, 200]])
}

#Preview("Custom prizes") {
    SpinAndWinView(points: [25, 5_000, 25, 75, 300], winningIndex: 1)
}
